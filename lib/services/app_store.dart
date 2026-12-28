import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_models.dart';
import '../models/faculty_theme.dart';

class AppStore extends ChangeNotifier {
  SharedPreferences? _prefs;
  FirebaseFirestore? _db;
  bool fbReady = false;
  bool syncing = false;
  bool darkMode = false;

  FacultyThemeData get activeTheme => FacultyThemeData.forFaculty(selectedFaculty, dark: darkMode);

  // بيانات الطالب المحلية
  String studentName = 'طالب مكتبتي';
  String selectedFaculty = 'كلية التمريض';
  int selectedYear = 1;
  String activationCode = '';
  bool isActivated = false;
  String deviceId = '';
  int xp = 120;
  int streakDays = 1;

  // بيانات المنصة من Firebase (nurs-study)
  String announcement = 'أهلاً بكم في منصة مكتبتي — تصفّح المواد والمحاضرات والاختبارات المؤقتة بسهولة.';
  String latestVersion = AppConst.appVersion;
  String updateUrl = AppConst.telegramUrl;
  List<String> faculties = ['كلية التمريض', 'كلية الطب البشري', 'كلية الصيدلة', 'كلية طب الأسنان'];
  List<SubjectItem> subjects = [];
  List<Map<String, dynamic>> notifications = [];
  List<Map<String, dynamic>> communities = [];
  List<Map<String, dynamic>> leaderboard = [];

  // المخطط الذكي وتقرير نقاط الضعف
  List<StudyTask> tasks = [];
  Map<String, int> weaknessErrors = {}; // topic -> wrong count
  int completedExams = 0;
  int totalCorrectAnswers = 0;
  int totalAnswered = 0;

  // كاش محتوى المواد للعمل بدون إنترنت
  final Map<String, Map<String, dynamic>> _subjectCache = {};

  FirebaseFirestore? get firestore => _db;

  Future<void> initLocal() async {
    _prefs = await SharedPreferences.getInstance();
    studentName = _prefs?.getString('mk_name') ?? 'طالب مكتبتي';
    selectedFaculty = _prefs?.getString('mk_faculty') ?? 'كلية التمريض';
    selectedYear = _prefs?.getInt('mk_year') ?? 1;
    activationCode = _prefs?.getString('mk_code') ?? '';
    isActivated = _prefs?.getBool('mk_activated') ?? false;
    darkMode = _prefs?.getBool('mk_dark') ?? false;
    xp = _prefs?.getInt('mk_xp') ?? 120;
    streakDays = _prefs?.getInt('mk_streak') ?? 1;
    completedExams = _prefs?.getInt('mk_exams') ?? 0;
    totalCorrectAnswers = _prefs?.getInt('mk_correct') ?? 0;
    totalAnswered = _prefs?.getInt('mk_answered') ?? 0;

    deviceId = _prefs?.getString('mk_device_id') ?? '';
    if (deviceId.isEmpty) {
      deviceId = 'MK-${DateTime.now().millisecondsSinceEpoch}';
      await _prefs?.setString('mk_device_id', deviceId);
    }

    // استعادة المهام المحلية
    final rawTasks = _prefs?.getString('mk_tasks');
    if (rawTasks != null && rawTasks.isNotEmpty) {
      try {
        final list = jsonDecode(rawTasks) as List;
        tasks = list.map((e) => StudyTask.fromMap(Map<String, dynamic>.from(e as Map))).toList();
      } catch (_) {}
    }
    if (tasks.isEmpty) {
      tasks = [
        StudyTask(id: 't1', title: 'مراجعة ملخص الفصل الأول', dueDate: _today()),
        StudyTask(id: 't2', title: 'حل اختبار مؤقت (10 أسئلة)', dueDate: _today()),
      ];
    }

    // استعادة تقرير نقاط الضعف
    final rawWeak = _prefs?.getString('mk_weak');
    if (rawWeak != null && rawWeak.isNotEmpty) {
      try {
        final m = jsonDecode(rawWeak) as Map;
        weaknessErrors = m.map((k, v) => MapEntry(k.toString(), int.tryParse(v.toString()) ?? 0));
      } catch (_) {}
    }

    // استعادة كاش المواد
    final rawSubs = _prefs?.getString('mk_subjects_cache');
    if (rawSubs != null && rawSubs.isNotEmpty) {
      try {
        final list = jsonDecode(rawSubs) as List;
        subjects = list.map((e) => SubjectItem.fromMap(Map<String, dynamic>.from(e as Map))).toList();
      } catch (_) {}
    }
    if (subjects.isEmpty) {
      subjects = _defaultStarterSubjects();
    }

    final rawFacs = _prefs?.getStringList('mk_faculties_cache');
    if (rawFacs != null && rawFacs.isNotEmpty) faculties = rawFacs;

    announcement = _prefs?.getString('mk_announcement') ?? announcement;
    notifyListeners();
  }

  void attachFirebase(FirebaseFirestore db) {
    _db = db;
    fbReady = true;
    unawaited(syncFromCloud());
  }

  Future<void> syncFromCloud() async {
    final db = _db;
    if (db == null || syncing) return;
    syncing = true;
    notifyListeners();
    try {
      // 1) الحالة الرئيسية من nursing_app/v2_state
      final stateSnap = await db.collection('nursing_app').doc('v2_state').get();
      if (stateSnap.exists && stateSnap.data() != null) {
        final d = stateSnap.data()!;
        final ann = (d['announcement'] ?? d['banner'] ?? d['notice'] ?? '').toString().trim();
        if (ann.isNotEmpty) {
          announcement = ann;
          await _prefs?.setString('mk_announcement', ann);
        }
        final lVer = (d['latestVersion'] ?? d['version'] ?? '').toString().trim();
        if (lVer.isNotEmpty) latestVersion = lVer;
        final uUrl = (d['downloadUrl'] ?? d['updateUrl'] ?? '').toString().trim();
        if (uUrl.startsWith('https://')) updateUrl = uUrl;

        // استخراج الكليات/الفروع
        final facs = <String>{...faculties};
        final rawFacs = d['faculties'] ?? d['branches'];
        if (rawFacs is List) {
          for (final x in rawFacs) {
            if (x is Map && (x['name'] ?? x['title'] ?? '').toString().trim().isNotEmpty) {
              facs.add((x['name'] ?? x['title']).toString().trim());
            } else if (x is String && x.trim().isNotEmpty) {
              facs.add(x.trim());
            }
          }
        }

        // استخراج المواد
        final rawSubs = d['subjects'];
        if (rawSubs is List && rawSubs.isNotEmpty) {
          final parsed = <SubjectItem>[];
          final toCache = <Map<String, dynamic>>[];
          for (final x in rawSubs) {
            if (x is Map) {
              final mm = Map<String, dynamic>.from(x);
              final item = SubjectItem.fromMap(mm);
              parsed.add(item);
              facs.add(item.faculty);
              toCache.add({
                'id': item.id,
                'name': item.name,
                'faculty': item.faculty,
                'year': item.year,
                'semester': item.semester,
                'description': item.description,
                'icon': item.icon,
                'lectureCount': item.lectureCount,
                'quizCount': item.quizCount,
              });
            }
          }
          if (parsed.isNotEmpty) {
            subjects = parsed;
            await _prefs?.setString('mk_subjects_cache', jsonEncode(toCache));
          }
        }
        faculties = facs.toList();
        await _prefs?.setStringList('mk_faculties_cache', faculties);
      }

      // 2) الإشعارات الحديثة
      try {
        final nSnap = await db.collection('app_notifications').limit(15).get();
        notifications = nSnap.docs.map((e) => {'id': e.id, ...e.data()}).toList();
      } catch (_) {}

      // 3) المجتمعات الطلابية
      try {
        final cSnap = await db.collection('communities').limit(20).get();
        communities = cSnap.docs.map((e) => {'id': e.id, ...e.data()}).toList();
      } catch (_) {}

      // 4) لوحة المتصدرين الأسبوعية
      try {
        final lSnap = await db.collection('weekly_leaderboard').limit(20).get();
        leaderboard = lSnap.docs.map((e) => {'id': e.id, ...e.data()}).toList()
          ..sort((a, b) => ((b['xp'] ?? b['score'] ?? 0) as num).compareTo((a['xp'] ?? a['score'] ?? 0) as num));
      } catch (_) {}
    } catch (_) {
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  /// تحميل محتوى مادة واحدة من subjects_data/{subjectId} مع كاش محلي للعمل أوفلاين
  Future<Map<String, dynamic>> loadSubjectContent(SubjectItem subject) async {
    if (_subjectCache.containsKey(subject.id)) return _subjectCache[subject.id]!;
    final cacheKey = 'mk_sub_${subject.id}';
    final localRaw = _prefs?.getString(cacheKey);
    if (localRaw != null && localRaw.isNotEmpty) {
      try {
        final m = Map<String, dynamic>.from(jsonDecode(localRaw) as Map);
        _subjectCache[subject.id] = m;
      } catch (_) {}
    }
    if (_db != null && subject.id.isNotEmpty && !subject.id.startsWith('demo_')) {
      try {
        final snap = await _db!.collection('subjects_data').doc(subject.id).get();
        if (snap.exists && snap.data() != null) {
          final data = Map<String, dynamic>.from(snap.data()!);
          _subjectCache[subject.id] = data;
          await _prefs?.setString(cacheKey, jsonEncode(data));
          return data;
        }
      } catch (_) {}
    }
    return _subjectCache[subject.id] ?? _fallbackSubjectContent(subject);
  }

  /// تفعيل كود الطالب مع ربطه بالجهاز
  Future<String?> activateWithCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.length < 4) return 'يرجى إدخال كود تفعيل صحيح.';
    final db = _db;
    if (db == null) return 'لا يوجد اتصال بالإنترنت حالياً، حاول مرة أخرى.';
    try {
      final ref = db.collection('activation_codes').doc(code);
      final snap = await ref.get();
      if (!snap.exists || snap.data() == null) {
        return 'كود التفعيل غير موجود، تحقق منه أو تواصل عبر @librarynurs.';
      }
      final d = snap.data()!;
      if (d['disabled'] == true) {
        return 'تم إيقاف هذا الكود من الإدارة.';
      }
      final boundDevice = (d['deviceId'] ?? '').toString();
      if (boundDevice.isNotEmpty && boundDevice != deviceId) {
        return 'هذا الكود مستخدم مسبقاً على جهاز آخر.';
      }
      await ref.update({
        'deviceId': deviceId,
        'activatedAt': DateTime.now().toIso8601String(),
      });
      activationCode = code;
      isActivated = true;
      await _prefs?.setString('mk_code', code);
      await _prefs?.setBool('mk_activated', true);
      notifyListeners();
      return null;
    } catch (_) {
      return 'تعذّر التحقق من الكود حالياً، تأكد من الاتصال بالإنترنت.';
    }
  }

  Future<void> toggleDarkMode() async {
    darkMode = !darkMode;
    await _prefs?.setBool('mk_dark', darkMode);
    notifyListeners();
  }

  Future<void> updateProfile({String? name, String? faculty, int? year}) async {
    if (name != null && name.trim().isNotEmpty) {
      studentName = name.trim();
      await _prefs?.setString('mk_name', studentName);
    }
    if (faculty != null && faculty.trim().isNotEmpty) {
      selectedFaculty = faculty.trim();
      await _prefs?.setString('mk_faculty', selectedFaculty);
    }
    if (year != null) {
      selectedYear = year.clamp(1, 6);
      await _prefs?.setInt('mk_year', selectedYear);
    }
    notifyListeners();
  }

  Future<void> addTask(String title) async {
    final t = title.trim();
    if (t.isEmpty) return;
    tasks.insert(
      0,
      StudyTask(
        id: 't_${DateTime.now().millisecondsSinceEpoch}',
        title: t,
        dueDate: _today(),
      ),
    );
    await _saveTasks();
    notifyListeners();
  }

  Future<void> toggleTask(String id) async {
    final idx = tasks.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    final nextDone = !tasks[idx].done;
    tasks[idx] = tasks[idx].copyWith(done: nextDone);
    if (nextDone) {
      xp += 10;
      await _prefs?.setInt('mk_xp', xp);
    }
    await _saveTasks();
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    tasks.removeWhere((e) => e.id == id);
    await _saveTasks();
    notifyListeners();
  }

  Future<void> _saveTasks() async {
    await _prefs?.setString('mk_tasks', jsonEncode(tasks.map((e) => e.toMap()).toList()));
  }

  Future<void> recordExamResult({
    required int correct,
    required int total,
    required Map<String, int> wrongByTopic,
  }) async {
    completedExams += 1;
    totalCorrectAnswers += correct;
    totalAnswered += total;
    xp += correct * 15 + 20;
    wrongByTopic.forEach((k, v) {
      weaknessErrors[k] = (weaknessErrors[k] ?? 0) + v;
    });
    await _prefs?.setInt('mk_exams', completedExams);
    await _prefs?.setInt('mk_correct', totalCorrectAnswers);
    await _prefs?.setInt('mk_answered', totalAnswered);
    await _prefs?.setInt('mk_xp', xp);
    await _prefs?.setString('mk_weak', jsonEncode(weaknessErrors));
    notifyListeners();
  }

  Future<bool> submitStudentRequest({
    required String collection, // student_reports أو material_requests
    required String title,
    required String details,
  }) async {
    final db = _db;
    if (db == null) return false;
    try {
      await db.collection(collection).add({
        'studentName': studentName,
        'faculty': selectedFaculty,
        'year': selectedYear,
        'title': title.trim(),
        'details': details.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'date': _today(),
        'status': 'new',
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> sendCommunityMessage(String communityId, String text) async {
    final db = _db;
    final body = text.trim();
    if (db == null || body.isEmpty) return;
    await db.collection('communities').doc(communityId).collection('messages').add({
      'sender': studentName,
      'faculty': selectedFaculty,
      'text': body,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  List<SubjectItem> subjectsFor(String faculty, int year, int semester) => subjects
      .where((s) => s.faculty == faculty && s.year == year && s.semester == semester)
      .toList();

  List<int> yearsForFaculty(String faculty) {
    final ys = subjects.where((s) => s.faculty == faculty).map((s) => s.year).toSet().toList()..sort();
    return ys.isEmpty ? [1, 2, 3, 4] : ys;
  }

  Map<FacultyCategory, List<String>> get categorizedFaculties {
    final map = <FacultyCategory, List<String>>{};
    for (final f in faculties) {
      final c = FacultyCategoryExt.detect(f);
      map.putIfAbsent(c, () => []).add(f);
    }
    return map;
  }

  String _today() => DateTime.now().toIso8601String().substring(0, 10);

  List<SubjectItem> _defaultStarterSubjects() => const [
        SubjectItem(
          id: 'demo_anatomy',
          name: 'التشريح العام',
          faculty: 'كلية التمريض',
          year: 1,
          semester: 1,
          description: 'أساسيات تشريح أجهزة الجسم البشري والمصطلحات الطبية.',
          icon: '🫀',
          lectureCount: 3,
          quizCount: 3,
        ),
        SubjectItem(
          id: 'demo_fundamentals',
          name: 'أساسيات التمريض',
          faculty: 'كلية التمريض',
          year: 1,
          semester: 1,
          description: 'العلامات الحيوية، مكافحة العدوى، والعناية التمريضية السريرية.',
          icon: '🩺',
          lectureCount: 2,
          quizCount: 3,
        ),
        SubjectItem(
          id: 'demo_nanda',
          name: 'التشخيص التمريضي NANDA-I',
          faculty: 'كلية التمريض',
          year: 2,
          semester: 1,
          description: 'بناء خطط الرعاية التمريضية وفق التصنيف السريري المعتمد.',
          icon: '📋',
          lectureCount: 2,
          quizCount: 2,
        ),
      ];

  Map<String, dynamic> _fallbackSubjectContent(SubjectItem s) => {
        'lectures': [
          {'title': 'محاضرة تمهيدية — ${s.name}', 'url': AppConst.telegramUrl, 'type': 'pdf', 'note': 'ملخص شامل للمراجعة السريعة'},
          {'title': 'بنك النقاط الذهبية للامتحان', 'url': AppConst.telegramUrl, 'type': 'pdf', 'note': 'أهم الأسئلة المتكررة'},
        ],
        'questions': [
          {
            'question': 'أي مما يلي يُعدّ من العلامات الحيوية الأساسية الأربع عند تقييم المريض؟',
            'options': ['درجة الحرارة والنبض والتنفس وضغط الدم', 'الطول والوزن فقط', 'فحص الرؤية', 'لون الجلد فقط'],
            'correctIndex': 0,
            'explanation': 'العلامات الحيوية الأساسية هي الحرارة، النبض، معدل التنفس، وضغط الدم.',
            'topic': 'التقييم السريري',
          },
          {
            'question': 'ما الخطوة الأولى قبل أي إجراء تمريضي أو سريري مباشر مع المريض؟',
            'options': ['تعقيم اليدين وتحديد هوية المريض', 'إعطاء الدواء فوراً', 'كتابة التقرير النهائي', 'إطفاء الإضاءة'],
            'correctIndex': 0,
            'explanation': 'نظافة اليدين والتحقق من هوية المريض أساس سلامة المرضى ومكافحة العدوى.',
            'topic': 'مكافحة العدوى',
          },
          {
            'question': 'المعدل الطبيعي لنبض البالغ في حالة الراحة يتراوح تقريباً بين:',
            'options': ['30 - 50 نبضة/دقيقة', '60 - 100 نبضة/دقيقة', '120 - 160 نبضة/دقيقة', '150 - 190 نبضة/دقيقة'],
            'correctIndex': 1,
            'explanation': 'المدى الطبيعي للنبض عند البالغ السليم أثناء الراحة هو 60 إلى 100 نبضة في الدقيقة.',
            'topic': 'العلامات الحيوية',
          },
        ],
        'flashcards': [
          {'front': 'ما هو المعدل الطبيعي للتنفس عند البالغ؟', 'back': 'من 12 إلى 20 نفساً في الدقيقة.'},
          {'front': 'ما الغرض من خطة الرعاية NANDA-I؟', 'back': 'تحديد التشخيص التمريضي بدقة لتوجيه التدخلات وقياس النتائج.'},
        ],
      };
}
