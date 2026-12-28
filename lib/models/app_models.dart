import 'package:flutter/material.dart';

/// الهوية البصرية الزمردية الذهبية لتطبيق مكتبتي
class AppColors {
  static const emeraldDark = Color(0xFF062C26);
  static const emerald = Color(0xFF0B4A3E);
  static const emeraldSoft = Color(0xFFE6F2EE);
  static const ivory = Color(0xFFF6F3EC);
  static const card = Color(0xFFFFFDF9);
  static const gold = Color(0xFFC6A15B);
  static const goldLight = Color(0xFFE7CE98);
  static const goldSoft = Color(0xFFF5ECD8);
  static const goldText = Color(0xFF7D5F24);
  static const ink = Color(0xFF0F2420);
  static const muted = Color(0xFF5D6F6B);
  static const border = Color(0xFFDDD5C4);
  static const danger = Color(0xFFDC2626);
  static const info = Color(0xFF0284C7);
}

class AppConst {
  static const String footerCredit = 'تصميم وتطوير التطبيق من قبل فريق مختص';
  static const appName = 'مكتبتي';
  static const appVersion = '8.0.0';
  static const brandName = 'فريق من المختصين';
  static const footerText = 'تصميم وتطوير التطبيق من قبل فريق مختص';
  static const telegramUrl = 'https://t.me/librarynurs';
  static const telegramHandle = '@librarynurs';
  static const pushWorkerUrl = 'https://maktabati-push.y01588442.workers.dev';
  static const notifChannelId = 'maktabati_alerts';

  // إعدادات مشروع Firebase الرسمي (nurs-study)
  static const firebaseApiKey = 'AIzaSyBIixgiK8cTSI1ltI6VrrM5nLcJIdno-nM';
  static const firebaseAuthDomain = 'nurs-study.firebaseapp.com';
  static const firebaseProjectId = 'nurs-study';
  static const firebaseStorageBucket = 'nurs-study.firebasestorage.app';
  static const firebaseSenderId = '644479134108';
  static const firebaseAppId = '1:644479134108:web:af1359e12126b617fd8059';
}

/// الواجهات الخمس المصنفة تلقائياً حسب نوع الفرع
enum FacultyCategory { medical, engineering, science, business, humanities }

extension FacultyCategoryExt on FacultyCategory {
  String get title {
    switch (this) {
      case FacultyCategory.medical:
        return 'الكليات الطبية والصحية';
      case FacultyCategory.engineering:
        return 'الكليات الهندسية والتقنية';
      case FacultyCategory.science:
        return 'الكليات العلمية';
      case FacultyCategory.business:
        return 'العلوم الإدارية والاقتصادية';
      case FacultyCategory.humanities:
        return 'العلوم الإنسانية والتربوية';
    }
  }

  IconData get icon {
    switch (this) {
      case FacultyCategory.medical:
        return Icons.medical_services_rounded;
      case FacultyCategory.engineering:
        return Icons.architecture_rounded;
      case FacultyCategory.science:
        return Icons.science_rounded;
      case FacultyCategory.business:
        return Icons.business_center_rounded;
      case FacultyCategory.humanities:
        return Icons.menu_book_rounded;
    }
  }

  Color get accent {
    switch (this) {
      case FacultyCategory.medical:
        return const Color(0xFF0B6E5C);
      case FacultyCategory.engineering:
        return const Color(0xFF1E40AF);
      case FacultyCategory.science:
        return const Color(0xFF6D28D9);
      case FacultyCategory.business:
        return const Color(0xFFB45309);
      case FacultyCategory.humanities:
        return const Color(0xFF9F1239);
    }
  }

  static FacultyCategory detect(String name) {
    final s = name.toLowerCase();
    if (s.contains('طب') || s.contains('تمريض') || s.contains('صيدل') || s.contains('أسنان') || s.contains('اسنان') || s.contains('صح') || s.contains('مخبر')) {
      return FacultyCategory.medical;
    }
    if (s.contains('هندس') || s.contains('معلومات') || s.contains('حاسوب') || s.contains('تقان') || s.contains('برمج') || s.contains('معمار')) {
      return FacultyCategory.engineering;
    }
    if (s.contains('علوم') || s.contains('فيزياء') || s.contains('كيمياء') || s.contains('رياضيات') || s.contains('بيولوجيا')) {
      return FacultyCategory.science;
    }
    if (s.contains('اقتصاد') || s.contains('إدار') || s.contains('ادار') || s.contains('محاسب') || s.contains('تجار') || s.contains('أعمال') || s.contains('تمويل')) {
      return FacultyCategory.business;
    }
    return FacultyCategory.humanities;
  }
}

class SubjectItem {
  final String id;
  final String name;
  final String faculty;
  final int year;
  final int semester;
  final String description;
  final String icon;
  final int lectureCount;
  final int quizCount;

  const SubjectItem({
    required this.id,
    required this.name,
    required this.faculty,
    required this.year,
    required this.semester,
    this.description = '',
    this.icon = '📘',
    this.lectureCount = 0,
    this.quizCount = 0,
  });

  factory SubjectItem.fromMap(Map<String, dynamic> m) {
    final y = int.tryParse((m['year'] ?? '1').toString()) ?? 1;
    final semRaw = (m['semester'] ?? m['term'] ?? '1').toString();
    final sem = semRaw.contains('2') || semRaw.contains('ثاني') ? 2 : 1;
    final lectures = m['lectures'] is List ? (m['lectures'] as List).length : int.tryParse((m['lectureCount'] ?? '0').toString()) ?? 0;
    final quizzes = m['questions'] is List
        ? (m['questions'] as List).length
        : (m['mcqs'] is List ? (m['mcqs'] as List).length : int.tryParse((m['quizCount'] ?? '0').toString()) ?? 0);
    return SubjectItem(
      id: (m['id'] ?? '').toString(),
      name: (m['name'] ?? m['title'] ?? 'مادة دراسية').toString(),
      faculty: (m['faculty'] ?? m['branch'] ?? 'كلية التمريض').toString(),
      year: y.clamp(1, 6),
      semester: sem,
      description: (m['description'] ?? m['desc'] ?? '').toString(),
      icon: (m['icon'] ?? '📘').toString(),
      lectureCount: lectures,
      quizCount: quizzes,
    );
  }
}

class LectureItem {
  final String title;
  final String url;
  final String type; // pdf / video / audio / link
  final String note;

  const LectureItem({
    required this.title,
    required this.url,
    this.type = 'pdf',
    this.note = '',
  });

  factory LectureItem.fromMap(Map<String, dynamic> m) {
    return LectureItem(
      title: (m['title'] ?? m['name'] ?? 'محاضرة').toString(),
      url: (m['url'] ?? m['link'] ?? '').toString(),
      type: (m['type'] ?? 'pdf').toString().toLowerCase(),
      note: (m['note'] ?? m['summary'] ?? '').toString(),
    );
  }
}

class McqItem {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String topic;

  const McqItem({
    required this.question,
    required this.options,
    required this.correctIndex,
    this.explanation = '',
    this.topic = 'عام',
  });

  factory McqItem.fromMap(Map<String, dynamic> m) {
    final opts = <String>[];
    final rawOpts = m['options'] ?? m['choices'];
    if (rawOpts is List) {
      for (final x in rawOpts) {
        opts.add(x.toString());
      }
    }
    int ans = 0;
    final rawAns = m['correctIndex'] ?? m['answer'] ?? m['correct'] ?? 0;
    if (rawAns is int) {
      ans = rawAns;
    } else {
      ans = int.tryParse(rawAns.toString()) ?? 0;
    }
    if (opts.isNotEmpty) ans = ans.clamp(0, opts.length - 1);
    return McqItem(
      question: (m['question'] ?? m['q'] ?? m['text'] ?? '').toString(),
      options: opts,
      correctIndex: ans,
      explanation: (m['explanation'] ?? m['exp'] ?? m['note'] ?? '').toString(),
      topic: (m['topic'] ?? m['unit'] ?? m['subject'] ?? 'عام').toString(),
    );
  }
}

class FlashcardItem {
  final String front;
  final String back;

  const FlashcardItem({required this.front, required this.back});

  factory FlashcardItem.fromMap(Map<String, dynamic> m) => FlashcardItem(
        front: (m['front'] ?? m['q'] ?? m['question'] ?? '').toString(),
        back: (m['back'] ?? m['a'] ?? m['answer'] ?? '').toString(),
      );
}

class StudyTask {
  final String id;
  final String title;
  final String dueDate;
  final bool done;
  final String faculty;

  const StudyTask({
    required this.id,
    required this.title,
    this.dueDate = '',
    this.done = false,
    this.faculty = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'dueDate': dueDate,
        'done': done,
        'faculty': faculty,
      };

  factory StudyTask.fromMap(Map<String, dynamic> m) => StudyTask(
        id: (m['id'] ?? '').toString(),
        title: (m['title'] ?? '').toString(),
        dueDate: (m['dueDate'] ?? '').toString(),
        done: m['done'] == true,
        faculty: (m['faculty'] ?? '').toString(),
      );

  StudyTask copyWith({bool? done, String? title}) => StudyTask(
        id: id,
        title: title ?? this.title,
        dueDate: dueDate,
        done: done ?? this.done,
      );
}

class TrueFalseItem {
  final String statement;
  final bool isTrue;
  final String explanation;
  final String topic;

  const TrueFalseItem({
    required this.statement,
    required this.isTrue,
    required this.explanation,
    this.topic = 'عام',
  });

  factory TrueFalseItem.fromMap(Map<String, dynamic> m) {
    final raw = m['isTrue'] ?? m['answer'] ?? m['correct'] ?? true;
    final val = raw is bool
        ? raw
        : (raw.toString().toLowerCase() == 'true' ||
            raw.toString() == '1' ||
            raw.toString().contains('صح'));
    return TrueFalseItem(
      statement: (m['statement'] ?? m['question'] ?? m['q'] ?? m['text'] ?? '').toString(),
      isTrue: val,
      explanation: (m['explanation'] ?? m['reason'] ?? m['exp'] ?? m['note'] ?? '').toString(),
      topic: (m['topic'] ?? m['unit'] ?? 'عام').toString(),
    );
  }
}

class QaItem {
  final String question;
  final String answer;
  final String explanation;

  const QaItem({
    required this.question,
    required this.answer,
    this.explanation = '',
  });

  factory QaItem.fromMap(Map<String, dynamic> m) => QaItem(
        question: (m['question'] ?? m['q'] ?? m['front'] ?? '').toString(),
        answer: (m['answer'] ?? m['a'] ?? m['back'] ?? '').toString(),
        explanation: (m['explanation'] ?? m['reason'] ?? m['note'] ?? '').toString(),
      );
}

class SummaryItem {
  final String title;
  final String content;
  final String tag;

  const SummaryItem({
    required this.title,
    required this.content,
    this.tag = 'ملخص',
  });

  factory SummaryItem.fromMap(Map<String, dynamic> m) => SummaryItem(
        title: (m['title'] ?? m['name'] ?? 'ملخص').toString(),
        content: (m['content'] ?? m['body'] ?? m['note'] ?? m['summary'] ?? m['text'] ?? '').toString(),
        tag: (m['tag'] ?? m['type'] ?? 'ملخص').toString(),
      );
}
