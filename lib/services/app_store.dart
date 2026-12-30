import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  String studentId = '';
  String studentPhone = '';
  String studentEmail = '';
  bool isLoggedIn = false;
  String selectedFaculty = 'كلية التمريض';
  int selectedYear = 1;
  String activationCode = '';
  bool isActivated = false;
  String codeFaculty = '';
  int codeYear = 0;
  int codeSemester = 0;
  List<String> codeSubjectIds = [];
  String codeScopeLabel = '';
  String deviceId = '';
  int xp = 120;
  int streakDays = 1;

  // بيانات المنصة من Firebase (nurs-study)
  String announcement = 'أهلاً بكم في منصة مكتبتي — تصفّح المواد والمحاضرات والاختبارات المؤقتة بسهولة.';
  String latestVersion = AppConst.appVersion;
  String updateUrl = AppConst.telegramUrl;
  List<String> faculties = [
    'كلية التمريض',
    'كلية الصيدلة',
    'كلية طب الأسنان',
    'كلية الهندسة',
    'الهندسة الكهربائية',
    'معهد التمريض',
    'المعهد الطبي',
    'المعهد التقاني الزراعي',
    'معهد التعويضات السنية',
    'مدرسة القبالة',
    'مدرسة التمريض',
    'قسم الرياضيات',
    'قسم الكيمياء',
    'قسم الفيزياء',
    'قسم علم الأحياء',
    'قسم التربية',
    'قسم الإرشاد النفسي',
    'قسم الفلسفة',
    'قسم الشريعة',
    'قسم اللغة الإنجليزية',
    'قسم اللغة الفرنسية',
  ];
  Map<String, int> facultyYears = {
    'كلية التمريض': 4,
    'كلية الصيدلة': 5,
    'كلية طب الأسنان': 5,
    'كلية الهندسة': 5,
    'الهندسة الكهربائية': 5,
    'معهد التمريض': 2,
    'المعهد الطبي': 3,
    'المعهد التقاني الزراعي': 3,
    'معهد التعويضات السنية': 3,
    'مدرسة القبالة': 3,
    'مدرسة التمريض': 3,
    'قسم الرياضيات': 4,
    'قسم الكيمياء': 4,
    'قسم الفيزياء': 4,
    'قسم علم الأحياء': 4,
    'قسم التربية': 4,
    'قسم الإرشاد النفسي': 4,
    'قسم الفلسفة': 4,
    'قسم الشريعة': 4,
    'قسم اللغة الإنجليزية': 4,
    'قسم اللغة الفرنسية': 4,
  };
  Map<String, String> facultyGroups = {
    'كلية التمريض': 'الكليات الطبية والصحية',
    'كلية الصيدلة': 'الكليات الطبية والصحية',
    'كلية طب الأسنان': 'الكليات الطبية والصحية',
    'كلية الهندسة': 'الكليات الهندسية',
    'الهندسة الكهربائية': 'الكليات الهندسية',
    'معهد التمريض': 'المعاهد',
    'المعهد الطبي': 'المعاهد',
    'المعهد التقاني الزراعي': 'المعاهد',
    'معهد التعويضات السنية': 'المعاهد',
    'مدرسة القبالة': 'المدارس',
    'مدرسة التمريض': 'المدارس',
    'قسم الرياضيات': 'الأقسام العلمية',
    'قسم الكيمياء': 'الأقسام العلمية',
    'قسم الفيزياء': 'الأقسام العلمية',
    'قسم علم الأحياء': 'الأقسام العلمية',
    'قسم التربية': 'الأقسام التربوية والإنسانية',
    'قسم الإرشاد النفسي': 'الأقسام التربوية والإنسانية',
    'قسم الفلسفة': 'الأقسام التربوية والإنسانية',
    'قسم الشريعة': 'الأقسام التربوية والإنسانية',
    'قسم اللغة الإنجليزية': 'الأقسام التربوية والإنسانية',
    'قسم اللغة الفرنسية': 'الأقسام التربوية والإنسانية',
  };
  List<SubjectItem> subjects = [];
  List<Map<String, dynamic>> notifications = [];
  List<Map<String, dynamic>> communities = [];
  List<Map<String, dynamic>> privateCommunities = [];
  Map<String, List<Map<String, dynamic>>> plannerByFaculty = {};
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
    studentPhone = _prefs?.getString('mk_phone') ?? '';
    isLoggedIn = _prefs?.getBool('mk_logged_in') ?? false;
    if (!isLoggedIn && studentName != 'طالب مكتبتي' && studentName.trim().isNotEmpty) {
      isLoggedIn = true;
    }
    selectedFaculty = _prefs?.getString('mk_faculty') ?? 'كلية التمريض';
    selectedYear = _prefs?.getInt('mk_year') ?? 1;
    activationCode = _prefs?.getString('mk_code') ?? '';
    isActivated = _prefs?.getBool('mk_activated') ?? false;
    codeFaculty = _prefs?.getString('mk_code_faculty') ?? '';
    codeYear = _prefs?.getInt('mk_code_year') ?? 0;
    codeSemester = _prefs?.getInt('mk_code_semester') ?? 0;
    codeSubjectIds = _prefs?.getStringList('mk_code_subjects') ?? [];
    codeScopeLabel = _prefs?.getString('mk_code_scope_label') ?? '';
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
    studentId = _prefs?.getString('mk_student_id') ?? '';
    if (studentId.isEmpty) {
      final pfx = _facultyPrefix(selectedFaculty);
      studentId = '$pfx-${1000 + Random().nextInt(9000)}';
      await _prefs?.setString('mk_student_id', studentId);
    }

    // استعادة المجتمعات الخاصة والمخطط الدراسي لكل فرع
    try {
      final rawPriv = _prefs?.getString('mk_private_communities');
      if (rawPriv != null && rawPriv.isNotEmpty) {
        final decoded = jsonDecode(rawPriv);
        if (decoded is List) {
          privateCommunities = decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        }
      }
      final rawPlan = _prefs?.getString('mk_planner_by_faculty');
      if (rawPlan != null && rawPlan.isNotEmpty) {
        final decoded = jsonDecode(rawPlan);
        if (decoded is Map) {
          plannerByFaculty = decoded.map(
            (k, v) => MapEntry(
              k.toString(),
              v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : <Map<String, dynamic>>[],
            ),
          );
        }
      }
    } catch (_) {}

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

  /// تفعيل كود الطالب مع ربطه بالجهاز (مع تهيئة احتياطية وإظهار السبب الحقيقي للخطأ)
  Future<String?> activateWithCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.length < 4) return 'يرجى إدخال كود تفعيل صحيح.';
    FirebaseFirestore? db = _db;
    if (db == null) {
      try {
        db = FirebaseFirestore.instance;
        _db = db;
      } catch (_) {}
    }
    if (db == null) {
      return 'تعذّرت تهيئة الاتصال بقاعدة البيانات، أعد تشغيل التطبيق وحاول مجدداً.';
    }
    try {
      final ref = db.collection('activation_codes').doc(code);
      final snap = await ref.get().timeout(const Duration(seconds: 12));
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
      final rawFac = (d['faculty'] ?? '').toString().trim();
      final cleanFac = (rawFac == 'عام' || rawFac == 'عام (كل الفروع)') ? '' : rawFac;
      final cYear = int.tryParse((d['year'] ?? 0).toString()) ?? 0;
      final cSem = int.tryParse((d['semester'] ?? 0).toString()) ?? 0;
      final cSubs = (d['subjectIds'] is List)
          ? (d['subjectIds'] as List).map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
          : <String>[];
      final cScope = (d['scopeLabel'] ?? '').toString().trim();

      activationCode = code;
      isActivated = true;
      codeFaculty = cleanFac;
      codeYear = cYear;
      codeSemester = cSem;
      codeSubjectIds = cSubs;
      codeScopeLabel = cScope;
      await _prefs?.setString('mk_code', code);
      await _prefs?.setBool('mk_activated', true);
      await _prefs?.setString('mk_code_faculty', cleanFac);
      await _prefs?.setInt('mk_code_year', cYear);
      await _prefs?.setInt('mk_code_semester', cSem);
      await _prefs?.setStringList('mk_code_subjects', cSubs);
      await _prefs?.setString('mk_code_scope_label', cScope);
      notifyListeners();
      return null;
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('permission-denied')) {
        return 'رفضت قاعدة البيانات الصلاحية (permission-denied) — تحقق من Firestore Rules.';
      }
      if (msg.contains('TimeoutException') || msg.contains('unavailable')) {
        return 'تعذّر الوصول للسيرفر حالياً، تحقق من الاتصال أو جرّب VPN.';
      }
      return 'خطأ أثناء التفعيل: $msg';
    }
  }

  /// التحقق مما إذا كانت المادة مفتوحة ضمن نطاق كود التفعيل (الفرع / السنة / الفصل / المادة المحددة)
  bool isSubjectUnlocked(SubjectItem s) {
    if (!isActivated) return false;
    if (codeSubjectIds.isNotEmpty) {
      return codeSubjectIds.contains(s.id);
    }
    if (codeFaculty.isNotEmpty && s.faculty != codeFaculty) return false;
    if (codeYear > 0 && s.year != codeYear) return false;
    if (codeSemester > 0 && s.semester != codeSemester) return false;
    return true;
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

  Future<void> addTask(String title, {String faculty = ''}) async {
    final t = title.trim();
    if (t.isEmpty) return;
    tasks.insert(
      0,
      StudyTask(
        id: 't_${DateTime.now().millisecondsSinceEpoch}',
        title: t,
        dueDate: _today(),
        faculty: faculty,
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

  /// بصمة آمنة لكلمة المرور (بدون تخزين كلمة المرور كنص صريح)
  String _hashPassword(String password, String salt) {
    final input = utf8.encode('mk_v8:$salt:${password.trim()}');
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b9;
    for (final b in input) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xffffffff;
      h2 = ((h2 << 5) + h2 + b) & 0xffffffff;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
  }

  String _authErrorAr(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'صيغة البريد الإلكتروني غير صحيحة.';
      case 'email-already-in-use':
        return 'هذا البريد مسجّل مسبقاً — اختر تسجيل الدخول.';
      case 'weak-password':
        return 'كلمة المرور ضعيفة (استخدم 6 أحرف أو أرقام على الأقل).';
      case 'user-not-found':
        return 'لم يُعثر على حساب بهذا البريد الإلكتروني.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
      case 'network-request-failed':
        return 'تحقق من اتصال الإنترنت ثم أعد المحاولة.';
      default:
        return e.message ?? 'تعذّرت المصادقة حالياً.';
    }
  }

  Future<String?> registerStudent({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String faculty,
    required int year,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPhone = phone.trim();
    if (cleanName.split(RegExp(r'\s+')).length < 2) {
      return 'يرجى كتابة الاسم الثلاثي أو الثنائي النظامي.';
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return 'يرجى إدخال بريد إلكتروني صحيح.';
    }
    if (cleanPhone.length < 7) {
      return 'يرجى إدخال رقم هاتف صحيح.';
    }
    if (password.trim().length < 6) {
      return 'كلمة المرور يجب أن تكون 6 أحرف أو أرقام على الأقل.';
    }
    String authUid = deviceId;
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password.trim(),
      );
      authUid = cred.user?.uid ?? deviceId;
    } on FirebaseAuthException catch (e) {
      return _authErrorAr(e);
    } catch (_) {
      return 'تعذّر إنشاء الحساب حالياً — تحقق من اتصال الإنترنت.';
    }

    final pwdHash = _hashPassword(password, cleanPhone);
    studentName = cleanName;
    studentEmail = cleanEmail;
    studentPhone = cleanPhone;
    selectedFaculty = faculty;
    selectedYear = year;
    final pfx = _facultyPrefix(faculty);
    if (studentId.isEmpty || !studentId.startsWith(pfx)) {
      studentId = '$pfx-${1000 + Random().nextInt(9000)}';
    }
    isLoggedIn = true;
    await _prefs?.setString('mk_name', studentName);
    await _prefs?.setString('mk_email', studentEmail);
    await _prefs?.setString('mk_phone', studentPhone);
    await _prefs?.setString('mk_faculty', selectedFaculty);
    await _prefs?.setInt('mk_year', selectedYear);
    await _prefs?.setString('mk_student_id', studentId);
    await _prefs?.setString('mk_pwd_hash', pwdHash);
    await _prefs?.setBool('mk_logged_in', true);

    final db = _db;
    if (db != null) {
      try {
        await db.collection('student_profiles').doc(authUid).set({
          'uid': authUid,
          'studentId': studentId,
          'name': studentName,
          'email': studentEmail,
          'phone': studentPhone,
          'faculty': selectedFaculty,
          'year': selectedYear,
          'passwordHash': pwdHash,
          'deviceId': deviceId,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}
      await syncPublicProfile();
    }
    notifyListeners();
    return null;
  }

  Future<String?> sendPasswordResetEmailLink(String email) async {
    final clean = email.trim().toLowerCase();
    if (!clean.contains('@')) return 'يرجى إدخال بريد إلكتروني صحيح.';
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: clean);
      return 'تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني.';
    } on FirebaseAuthException catch (e) {
      return _authErrorAr(e);
    } catch (_) {
      return 'تعذّر إرسال الرابط حالياً.';
    }
  }

  Future<String?> loginStudent(String input, String password) async {
    final q = input.trim();
    if (q.isEmpty) return 'يرجى إدخال البريد الإلكتروني أو رقم الهاتف أو المعرّف.';
    if (password.trim().length < 6) return 'يرجى إدخال كلمة المرور (6 أحرف على الأقل).';
    // 1) دخول رسمي عبر Firebase Auth إذا كان الإدخال بريداً إلكترونياً
    if (q.contains('@')) {
      try {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: q.toLowerCase(),
          password: password.trim(),
        );
        final uid = cred.user?.uid ?? '';
        studentEmail = q.toLowerCase();
        await _prefs?.setString('mk_email', studentEmail);
        final db = _db;
        if (db != null && uid.isNotEmpty) {
          final doc = await db.collection('student_profiles').doc(uid).get();
          final found = doc.data();
          if (found != null) {
            studentName = (found['name'] ?? studentName).toString();
            studentPhone = (found['phone'] ?? studentPhone).toString();
            selectedFaculty = (found['faculty'] ?? selectedFaculty).toString();
            selectedYear = int.tryParse((found['year'] ?? selectedYear).toString()) ?? selectedYear;
            studentId = (found['studentId'] ?? studentId).toString();
          }
        }
        isLoggedIn = true;
        await _prefs?.setString('mk_name', studentName);
        await _prefs?.setString('mk_phone', studentPhone);
        await _prefs?.setString('mk_faculty', selectedFaculty);
        await _prefs?.setInt('mk_year', selectedYear);
        await _prefs?.setString('mk_student_id', studentId);
        await _prefs?.setBool('mk_logged_in', true);
        notifyListeners();
        return null;
      } on FirebaseAuthException catch (e) {
        return _authErrorAr(e);
      } catch (_) {
        return 'تعذّر تسجيل الدخول حالياً. تأكد من اتصالك بالإنترنت.';
      }
    }
    final db = _db;
    if (db == null) {
      return 'يلزم الاتصال بالإنترنت لاسترجاع حسابك السابق.';
    }
    try {
      Map<String, dynamic>? found;
      // 1) البحث بالمعرّف الجامعي في public_profiles
      final byId = await db.collection('public_profiles').doc(q.toUpperCase()).get();
      if (byId.exists && byId.data() != null) {
        found = Map<String, dynamic>.from(byId.data()!);
      } else {
        // 2) البحث برقم الهاتف في student_profiles
        final byPhone = await db.collection('student_profiles').where('phone', isEqualTo: q).limit(1).get();
        if (byPhone.docs.isNotEmpty) {
          found = Map<String, dynamic>.from(byPhone.docs.first.data());
        }
      }
      if (found == null) {
        return 'لم يُعثر على حساب مطابق. يمكنك إنشاء حساب جديد.';
      }
      final storedHash = (found['passwordHash'] ?? '').toString();
      final phoneForSalt = (found['phone'] ?? q).toString();
      if (storedHash.isNotEmpty) {
        final enteredHash = _hashPassword(password, phoneForSalt);
        if (enteredHash != storedHash) {
          return 'كلمة المرور غير صحيحة. حاول مرة أخرى.';
        }
      }
      studentName = (found['name'] ?? studentName).toString();
      studentPhone = (found['phone'] ?? studentPhone).toString();
      selectedFaculty = (found['faculty'] ?? selectedFaculty).toString();
      selectedYear = int.tryParse((found['year'] ?? selectedYear).toString()) ?? selectedYear;
      studentId = (found['studentId'] ?? studentId).toString();
      isLoggedIn = true;

      await _prefs?.setString('mk_name', studentName);
      await _prefs?.setString('mk_phone', studentPhone);
      await _prefs?.setString('mk_faculty', selectedFaculty);
      await _prefs?.setInt('mk_year', selectedYear);
      await _prefs?.setString('mk_student_id', studentId);
      await _prefs?.setBool('mk_logged_in', true);
      notifyListeners();
      return null;
    } catch (_) {
      return 'تعذّر تسجيل الدخول حالياً. تأكد من اتصالك بالإنترنت.';
    }
  }

  /// إرسال طلب إعادة تعيين كلمة المرور إلى لوحة الإدارة (مكتبة الطلبة)
  Future<String> requestPasswordReset(String phoneOrId, {String note = ''}) async {
    final q = phoneOrId.trim();
    if (q.isEmpty) return 'يرجى إدخال رقم الهاتف أو المعرّف الجامعي أولاً.';
    final db = _db;
    if (db == null) return 'يلزم الاتصال بالإنترنت لإرسال طلب الاستعادة.';
    try {
      await db.collection('password_reset_requests').add({
        'identifier': q,
        'note': note.trim(),
        'deviceId': deviceId,
        'status': 'pending',
        'date': _today(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return 'تم إرسال طلب إعادة التعيين بنجاح! للتحقق السريع راسل الفريق عبر ${AppConst.telegramHandle}.';
    } catch (_) {
      return 'تعذّر إرسال الطلب حالياً. حاول مرة أخرى لاحقاً.';
    }
  }

  Future<void> logoutStudent() async {
    isLoggedIn = false;
    await _prefs?.setBool('mk_logged_in', false);
    notifyListeners();
  }

  String _facultyPrefix(String fac) {
    if (fac.contains('تمريض')) return 'NUR';
    if (fac.contains('بشري') || fac.contains('طب')) return 'MED';
    if (fac.contains('صيدل')) return 'PHR';
    if (fac.contains('أسنان')) return 'DEN';
    if (fac.contains('علوم')) return 'SCI';
    return 'STU';
  }

  /// تسجيل/تحديث البطاقة العامة للطالب (بدون رقم هاتف أو إيميل) للبحث عن الأصدقاء عبر جميع الفروع
  Future<void> syncPublicProfile() async {
    final db = _db;
    if (db == null || studentId.isEmpty) return;
    try {
      await db.collection('public_profiles').doc(studentId).set({
        'studentId': studentId,
        'name': studentName,
        'faculty': selectedFaculty,
        'year': selectedYear,
        'xp': xp,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// البحث عن صديق بالاسم أو الرقم الجامعي عبر جميع الفروع
  Future<List<Map<String, dynamic>>> searchStudents(String query) async {
    final db = _db;
    final q = query.trim();
    if (db == null || q.isEmpty) return [];
    try {
      final snap = await db.collection('public_profiles').limit(100).get();
      final ql = q.toLowerCase();
      return snap.docs
          .map((d) => Map<String, dynamic>.from(d.data()))
          .where((m) {
            final id = (m['studentId'] ?? '').toString();
            if (id.isEmpty || id == studentId) return false;
            final name = (m['name'] ?? '').toString().toLowerCase();
            return name.contains(ql) || id.toLowerCase().contains(ql);
          })
          .toList();
    } catch (_) {
      return [];
    }
  }

  String _pairDocId(String idA, String idB) {
    final list = [idA, idB]..sort();
    return '${list[0]}_${list[1]}';
  }

  /// إرسال طلب صداقة (لا تُفتح الدردشة إلا بعد قبول الطرف الآخر)
  Future<String> sendFriendRequest(Map<String, dynamic> target) async {
    final db = _db;
    final toId = (target['studentId'] ?? '').toString();
    if (db == null) return 'يلزم الاتصال بالإنترنت لإرسال طلب الصداقة.';
    if (toId.isEmpty || toId == studentId) return 'لا يمكنك مراسلة نفسك.';
    await syncPublicProfile();
    final pairId = _pairDocId(studentId, toId);
    try {
      final doc = await db.collection('friend_requests').doc(pairId).get();
      if (doc.exists) {
        final status = (doc.data()?['status'] ?? '').toString();
        if (status == 'accepted') return 'أنتما أصدقاء بالفعل! يمكنك مراسلته مباشرة.';
        if (status == 'pending') return 'هناك طلب صداقة معلّق بينكما بالفعل.';
      }
      await db.collection('friend_requests').doc(pairId).set({
        'pairId': pairId,
        'fromId': studentId,
        'fromName': studentName,
        'fromFaculty': selectedFaculty,
        'fromYear': selectedYear,
        'toId': toId,
        'toName': (target['name'] ?? 'طالب').toString(),
        'toFaculty': (target['faculty'] ?? '').toString(),
        'toYear': target['year'] ?? 1,
        'participants': [studentId, toId],
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return 'تم إرسال طلب الصداقة! عند قبوله ستُفتح الدردشة بينكما.';
    } catch (_) {
      return 'تعذّر إرسال الطلب حالياً.';
    }
  }

  Future<void> respondToFriendRequest(String pairId, {required bool accept}) async {
    final db = _db;
    if (db == null) return;
    try {
      if (accept) {
        await db.collection('friend_requests').doc(pairId).update({
          'status': 'accepted',
          'acceptedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await db.collection('friend_requests').doc(pairId).delete();
      }
    } catch (_) {}
  }

  Future<void> sendDirectMessage(String pairId, String text) async {
    final db = _db;
    final body = text.trim();
    if (db == null || body.isEmpty) return;
    await db.collection('private_chats').doc(pairId).collection('messages').add({
      'senderId': studentId,
      'sender': studentName,
      'faculty': selectedFaculty,
      'text': body,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // === المجتمعات الخاصة (بديلاً عن مجتمع الفرع والمجتمع العام) ===
  Future<String> createPrivateCommunity(String name, String desc) async {
    final rnd = Random();
    final code = 'MK-${1000 + rnd.nextInt(9000)}';
    final id = 'priv_${DateTime.now().millisecondsSinceEpoch}';
    final data = <String, dynamic>{
      'id': id,
      'name': name.trim(),
      'desc': desc.trim().isEmpty ? 'مجموعة دراسة خاصة بالأصدقاء' : desc.trim(),
      'inviteCode': code,
      'ownerName': studentName,
      'members': [studentName],
      'createdAt': _today(),
    };
    privateCommunities.insert(0, data);
    await _savePrivateCommunities();
    final db = _db;
    if (db != null) {
      try {
        await db.collection('private_communities').doc(id).set({
          ...data,
          'serverCreatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }
    notifyListeners();
    return code;
  }

  Future<String> joinPrivateCommunityByCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return 'يرجى إدخال كود الدعوة.';
    if (privateCommunities.any((g) => (g['inviteCode'] ?? '').toString().toUpperCase() == code)) {
      return 'أنت منضم بالفعل إلى هذا المجتمع الخاص.';
    }
    final db = _db;
    if (db != null) {
      try {
        final q = await db.collection('private_communities').where('inviteCode', isEqualTo: code).limit(1).get();
        if (q.docs.isNotEmpty) {
          final doc = q.docs.first;
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = doc.id;
          final members = (data['members'] is List) ? List<dynamic>.from(data['members'] as List) : <dynamic>[];
          if (!members.contains(studentName)) {
            members.add(studentName);
            data['members'] = members;
            await doc.reference.update({'members': members});
          }
          privateCommunities.insert(0, data);
          await _savePrivateCommunities();
          notifyListeners();
          return 'تم الانضمام إلى "${data['name']}" بنجاح!';
        }
      } catch (_) {}
    }
    return 'لم يُعثر على مجتمع خاص بهذا الكود. تأكد من الكود أو اتصالك بالإنترنت.';
  }

  Future<void> leaveOrDeletePrivateCommunity(String id) async {
    final idx = privateCommunities.indexWhere((g) => g['id'].toString() == id);
    if (idx == -1) return;
    final isOwner = privateCommunities[idx]['ownerName'] == studentName;
    privateCommunities.removeAt(idx);
    await _savePrivateCommunities();
    final db = _db;
    if (db != null) {
      try {
        if (isOwner) {
          await db.collection('private_communities').doc(id).delete();
        } else {
          await db.collection('private_communities').doc(id).update({
            'members': FieldValue.arrayRemove([studentName]),
          });
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> sendPrivateMessage(String communityId, String text) async {
    final db = _db;
    final body = text.trim();
    if (db == null || body.isEmpty) return;
    await db.collection('private_communities').doc(communityId).collection('messages').add({
      'sender': studentName,
      'faculty': selectedFaculty,
      'text': body,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _savePrivateCommunities() async {
    await _prefs?.setString('mk_private_communities', jsonEncode(privateCommunities));
  }

  // === المخطط الدراسي الذكي لكل فرع ===
  List<Map<String, dynamic>> plannerFor(String faculty) => plannerByFaculty[faculty] ?? [];

  Future<void> addPlannerItem(String faculty, String day, String title) async {
    final list = List<Map<String, dynamic>>.from(plannerByFaculty[faculty] ?? []);
    list.insert(0, {
      'id': 'p_${DateTime.now().millisecondsSinceEpoch}',
      'day': day,
      'title': title.trim(),
      'done': false,
    });
    plannerByFaculty[faculty] = list;
    await _savePlanner();
    notifyListeners();
  }

  Future<void> togglePlannerItem(String faculty, String id) async {
    final list = List<Map<String, dynamic>>.from(plannerByFaculty[faculty] ?? []);
    final idx = list.indexWhere((e) => e['id'].toString() == id);
    if (idx == -1) return;
    list[idx] = {...list[idx], 'done': list[idx]['done'] != true};
    plannerByFaculty[faculty] = list;
    await _savePlanner();
    notifyListeners();
  }

  Future<void> deletePlannerItem(String faculty, String id) async {
    final list = List<Map<String, dynamic>>.from(plannerByFaculty[faculty] ?? []);
    list.removeWhere((e) => e['id'].toString() == id);
    plannerByFaculty[faculty] = list;
    await _savePlanner();
    notifyListeners();
  }

  Future<void> _savePlanner() async {
    await _prefs?.setString('mk_planner_by_faculty', jsonEncode(plannerByFaculty));
  }

  List<SubjectItem> subjectsFor(String faculty, int year, int semester) => subjects
      .where((s) => s.faculty == faculty && s.year == year && s.semester == semester)
      .toList();

  List<int> yearsForFaculty(String faculty) {
    final count = facultyYears[faculty] ?? 4;
    return List<int>.generate(count, (i) => i + 1);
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
        'summaries': [
          {
            'title': 'الملخص المركّز — ${s.name}',
            'tag': 'ملخص شامل',
            'content':
                'يغطي هذا الملخص المفاهيم الأساسية في مادة ${s.name} بطريقة منظمة وسهلة الحفظ داخل التطبيق:\n\n'
                '• التعريفات والمصطلحات المحورية المطلوبة في الامتحان.\n'
                '• القيم والمعدلات المرجعية الأساسية والتقييم المبدئي.\n'
                '• أهم الفروقات السريرية والعلمية المتكررة في الدورات.',
          },
          {
            'title': 'النقاط الذهبية للمراجعة السريعة',
            'tag': 'مراجعة ليلة الامتحان',
            'content':
                '• ابدأ دائماً بالتحقق من المبادئ الأساسية قبل الانتقال إلى التفاصيل الفرعية.\n'
                '• اربط كل مصطلح بتطبيقه العملي لتثبيته في الذاكرة طويلة الأمد.\n'
                '• راجع أسئلة الصح والخطأ مع سبب كل جواب لتجنب الخدع الامتحانية.',
          },
        ],
        'scientificSummary': [
          {
            'title': 'الملخص العلمي المنهجي — ${s.name}',
            'tag': 'ملخص علمي',
            'content':
                'ملخص علمي دقيق مرتّب وفق المراجع المعتمدة:\n\n'
                '1. الأساس العلمي والمفاهيمي: يشرح الآلية الطبيعية وترابط الأجهزة والأنظمة ضمن ${s.name}.\n'
                '2. المعايير التشخيصية والتقييم: خطوات الفحص المنهجي وجمع المعطيات الموضوعية والشخصية.\n'
                '3. التدخلات والممارسة الآمنة: الأولويات التطبيقية ومعايير الجودة وسلامة المتلقي.',
          },
        ],
        'qa': [
          {
            'question': 'ما الفرق بين المعطيات الشخصية (Subjective) والموضوعية (Objective)؟',
            'answer': 'الشخصية هي ما يذكره المريض بنفسه (مثل الألم أو الغثيان)، أما الموضوعية فهي ما يقيسه الفاحص أو يلاحظه مباشرة (مثل الحرارة والنبض وضغط الدم).',
            'explanation': 'يساعد التمييز بين النوعين في بناء تقييم دقيق ووضع أولويات صحيحة.',
          },
          {
            'question': 'لماذا يُعدّ غسل اليدين الخطوة الأهم في مكافحة العدوى؟',
            'answer': 'لأنه يقطع سلسلة انتقال الجراثيم المباشرة بين المرضى والعاملين الصحيين بشكل فعّال وسريع.',
            'explanation': 'معظم حالات العدوى المكتسبة داخل المؤسسات الصحية تنتقل عبر الأيدي الملوثة.',
          },
        ],
        'questions': [
          {
            'question': 'أي مما يلي يُعدّ من العلامات الحيوية الأساسية الأربع عند تقييم المريض؟',
            'options': ['درجة الحرارة والنبض والتنفس وضغط الدم', 'الطول والوزن فقط', 'فحص الرؤية', 'لون الجلد فقط'],
            'correctIndex': 0,
            'explanation': 'العلامات الحيوية الأساسية تعكس الوظائف الحيوية الفورية للجسم وهي: الحرارة، النبض، التنفس، وضغط الدم.',
            'topic': 'التقييم السريري',
          },
          {
            'question': 'ما الخطوة الأولى قبل أي إجراء سريري أو تمريضي مباشر مع المريض؟',
            'options': ['تعقيم اليدين وتحديد هوية المريض', 'إعطاء الدواء فوراً', 'كتابة التقرير النهائي', 'إطفاء الإضاءة'],
            'correctIndex': 0,
            'explanation': 'نظافة اليدين تمنع انتقال العدوى، وتحديد هوية المريض يضمن تقديم الإجراء للشخص الصحيح.',
            'topic': 'مكافحة العدوى',
          },
          {
            'question': 'المعدل الطبيعي لنبض البالغ في حالة الراحة يتراوح تقريباً بين:',
            'options': ['30 - 50 نبضة/دقيقة', '60 - 100 نبضة/دقيقة', '120 - 160 نبضة/دقيقة', '150 - 190 نبضة/دقيقة'],
            'correctIndex': 1,
            'explanation': 'المدى المرجعي الطبيعي لنبض البالغ السليم أثناء الراحة هو 60 إلى 100 نبضة في الدقيقة.',
            'topic': 'العلامات الحيوية',
          },
        ],
        'trueFalse': [
          {
            'statement': 'يُقاس معدل التنفس عند المريض دون إبلاغه مسبقاً حتى لا تتغيّر وتيرة تنفسه لا إرادياً.',
            'isTrue': true,
            'explanation': 'عندما يعلم المريض بأن تنفسه يُعدّ، يميل إلى تغيير سرعته وعمقه بشكل لا إرادي مما يعطي قراءة غير دقيقة.',
            'topic': 'العلامات الحيوية',
          },
          {
            'statement': 'ارتداء القفازات الطبية يغني تماماً عن غسل اليدين أو تعقيمهما قبل الإجراء وبعده.',
            'isTrue': false,
            'explanation': 'القفازات لا توفّر حماية كاملة 100%؛ فقد تتعرّض لثقوب دقيقة أو تلوث اليدين أثناء خلعها، لذلك يبقى غسل اليدين إلزامياً.',
            'topic': 'مكافحة العدوى',
          },
          {
            'statement': 'المعدل الطبيعي لضغط الدم عند البالغ السليم يكون قريباً من 120/80 ملم زئبق.',
            'isTrue': true,
            'explanation': 'القراءة المثالية لضغط الدم الانقباضي والانبساطي لدى البالغ السليم أثناء الراحة هي نحو 120/80 ملم زئبق.',
            'topic': 'العلامات الحيوية',
          },
        ],
      };
}
