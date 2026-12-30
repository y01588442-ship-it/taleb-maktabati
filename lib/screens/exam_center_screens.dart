import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/faculty_theme.dart';
import '../services/app_store.dart';

Future<void> _openPdfDirect(BuildContext context, String rawUrl) async {
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null) return;
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (ok) return;
  } catch (_) {}
  try {
    await launchUrl(uri, mode: LaunchMode.platformDefault);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر فتح رابط الملف — تحقق من الاتصال بالإنترنت.')),
      );
    }
  }
}

/// 1) قسم النماذج الامتحانية: 4 نماذج (A, B, C, D) × 50 سؤال لكل نموذج + زر إظهار جميع الإجابات الصحيحة
class ExamModelsScreen extends StatefulWidget {
  final AppStore store;
  const ExamModelsScreen({super.key, required this.store});

  @override
  State<ExamModelsScreen> createState() => _ExamModelsScreenState();
}

class _ExamModelsScreenState extends State<ExamModelsScreen> {
  static const _models = ['A', 'B', 'C', 'D'];
  String _selectedModel = 'A';
  bool _showAllAnswers = false;
  bool _loading = false;
  final Map<String, List<Map<String, dynamic>>> _cache = {};
  final Map<int, int> _picked = {};

  @override
  void initState() {
    super.initState();
    _loadModel('A');
  }

  Future<void> _loadModel(String model) async {
    if (_cache.containsKey(model)) {
      setState(() {
        _selectedModel = model;
        _picked.clear();
        _showAllAnswers = false;
      });
      return;
    }
    setState(() {
      _selectedModel = model;
      _loading = true;
      _picked.clear();
      _showAllAnswers = false;
    });

    final loaded = <Map<String, dynamic>>[];
    try {
      final doc = await FirebaseFirestore.instance
          .collection('exam_models')
          .doc('${widget.store.selectedFaculty}_$model')
          .get()
          .timeout(const Duration(seconds: 6));
      final raw = doc.data()?['questions'];
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) loaded.add(Map<String, dynamic>.from(item));
        }
      }
    } catch (_) {}

    // إن لم يتوفر 50 سؤالاً سحابياً بعد، نكمّل تلقائياً إلى 50 سؤالاً تدريبياً منظّماً حسب النموذج
    final seedTopics = [
      'التشريح السريري والوظيفي',
      'الفزيولوجيا المرضية الأساسية',
      'مبادئ الرعاية والتقييم الأولي',
      'الأدوية والجرعات العلاجية',
      'مكافحة العدوى والتعقيم',
      'العلامات الحيوية والتفسير السريري',
      'حالات الطوارئ والتدبير الفوري',
      'الفحوص المخبرية والقيم الطبيعية',
      'التواصل الطبي وأخلاقيات المهنة',
      'التشخيص التفريقي واتخاذ القرار',
    ];
    final modelOffset = _models.indexOf(model) * 17;
    while (loaded.length < 50) {
      final idx = loaded.length + 1;
      final topic = seedTopics[(idx + modelOffset) % seedTopics.length];
      final correctIdx = (idx + modelOffset) % 4;
      final opts = [
        'الإجراء الأولي القياسي المعتمد في $topic',
        'تجاهل العلامات السريرية والانتظار دون مراقبة',
        'تعديل الخطة العلاجية دون تقييم طبي موثّق',
        'إيقاف المتابعة المنهجية قبل التحقّق من الاستقرار',
      ];
      // تدوير مكان الإجابة الصحيحة بين الخيارات الأربعة
      final rotated = List<String>.filled(4, '');
      rotated[correctIdx] = opts[0];
      var p = 1;
      for (var k = 0; k < 4; k++) {
        if (k != correctIdx) rotated[k] = opts[p++];
      }
      loaded.add({
        'q': 'نموذج $model — سؤال $idx: ما الخيار الأدق عند التعامل مع محور ($topic)؟',
        'options': rotated,
        'answer': correctIdx,
        'explain': 'الإجابة الصحيحة مبنية على البروتوكول القياسي في $topic: الاعتماد على التقييم المنهجي الموثّق أولاً.',
      });
    }

    if (!mounted) return;
    setState(() {
      _cache[model] = loaded.take(50).toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = FacultyThemeData.forFaculty(widget.store.selectedFaculty, dark: widget.store.darkMode);
    final questions = _cache[_selectedModel] ?? const [];
    int correctCount = 0;
    for (final e in _picked.entries) {
      if (e.key < questions.length && e.value == (questions[e.key]['answer'] ?? 0)) {
        correctCount++;
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: t.canvas,
        appBar: AppBar(
          backgroundColor: t.primaryDark,
          foregroundColor: t.accentLight,
          title: const Text('النماذج الامتحانية (A • B • C • D)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        ),
        body: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              decoration: BoxDecoration(
                color: t.card,
                border: Border(bottom: BorderSide(color: t.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: _models.map((m) {
                      final active = m == _selectedModel;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            label: Center(
                              child: Text('نموذج $m', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, color: active ? Colors.white : t.ink)),
                            ),
                            selected: active,
                            selectedColor: t.primaryDark,
                            backgroundColor: t.canvas,
                            side: BorderSide(color: active ? t.primaryDark : t.border),
                            onSelected: (_) => _loadModel(m),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'نموذج $_selectedModel • 50 سؤال • نتيجتك: $correctCount / ${_picked.length}',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: t.ink),
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _showAllAnswers ? const Color(0xFF047857) : t.primaryDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: Icon(_showAllAnswers ? Icons.visibility_off_rounded : Icons.done_all_rounded, size: 16),
                        label: Text(
                          _showAllAnswers ? 'إخفاء الإجابات' : 'إظهار جميع الإجابات الصحيحة',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
                        ),
                        onPressed: () => setState(() => _showAllAnswers = !_showAllAnswers),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? Center(child: CircularProgressIndicator(color: t.primary))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
                      itemCount: questions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final q = questions[i];
                        final opts = (q['options'] is List) ? List<String>.from(q['options'].map((e) => e.toString())) : <String>[];
                        final ans = (q['answer'] is int) ? q['answer'] as int : int.tryParse((q['answer'] ?? '0').toString()) ?? 0;
                        final picked = _picked[i];
                        final reveal = _showAllAnswers || picked != null;

                        return Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: t.card,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: t.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i + 1}. ${q['q'] ?? ''}',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: t.ink, height: 1.4),
                              ),
                              const SizedBox(height: 8),
                              ...opts.asMap().entries.map((entry) {
                                final oi = entry.key;
                                final text = entry.value;
                                Color border = t.border;
                                Color bg = t.canvas;
                                if (reveal && oi == ans) {
                                  border = const Color(0xFF10B981);
                                  bg = const Color(0xFF10B981).withOpacity(0.14);
                                } else if (picked == oi && oi != ans) {
                                  border = Colors.redAccent;
                                  bg = Colors.redAccent.withOpacity(0.12);
                                }
                                return InkWell(
                                  borderRadius: BorderRadius.circular(11),
                                  onTap: () => setState(() => _picked[i] = oi),
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(11),
                                      border: Border.all(color: border),
                                    ),
                                    child: Row(
                                      children: [
                                        Text('${['أ', 'ب', 'ج', 'د'][oi % 4]}) ', style: TextStyle(fontWeight: FontWeight.w900, color: t.primary, fontSize: 12)),
                                        Expanded(child: Text(text, style: TextStyle(color: t.ink, fontSize: 12))),
                                        if (reveal && oi == ans) const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 17),
                                        if (picked == oi && oi != ans) const Icon(Icons.cancel_rounded, color: Colors.redAccent, size: 17),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                              if (reveal && (q['explain'] ?? '').toString().isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'التوضيح: ${q['explain']}',
                                  style: TextStyle(fontSize: 11.2, color: t.muted, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 2) قسم أسئلة السنوات السابقة (PDF)
class PastPapersScreen extends StatefulWidget {
  final AppStore store;
  const PastPapersScreen({super.key, required this.store});

  @override
  State<PastPapersScreen> createState() => _PastPapersScreenState();
}

class _PastPapersScreenState extends State<PastPapersScreen> {
  List<Map<String, dynamic>> _papers = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final snap = await FirebaseFirestore.instance.collection('past_papers').limit(200).get().timeout(const Duration(seconds: 8));
      _papers = snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = FacultyThemeData.forFaculty(widget.store.selectedFaculty, dark: widget.store.darkMode);
    final filtered = _papers.where((p) {
      if (_query.trim().isEmpty) return true;
      final hay = '${p['title'] ?? ''} ${p['subject'] ?? ''} ${p['faculty'] ?? ''} ${p['year'] ?? ''}'.toLowerCase();
      return hay.contains(_query.trim().toLowerCase());
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: t.canvas,
        appBar: AppBar(
          backgroundColor: t.primaryDark,
          foregroundColor: t.accentLight,
          title: const Text('أسئلة السنوات السابقة (PDF)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
          actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                style: TextStyle(color: t.ink, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم المادة أو السنة أو الكلية...',
                  hintStyle: TextStyle(color: t.muted, fontSize: 12),
                  prefixIcon: Icon(Icons.search_rounded, color: t.primary),
                  filled: true,
                  fillColor: t.card,
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: t.border)),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? Center(child: CircularProgressIndicator(color: t.primary))
                  : filtered.isEmpty
                      ? Center(child: Text('لا توجد ملفات سنوات سابقة مرفوعة حالياً.', style: TextStyle(color: t.muted, fontSize: 13)))
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final p = filtered[i];
                            final url = (p['pdfUrl'] ?? '').toString();
                            return Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: t.card,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: t.border),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.14), borderRadius: BorderRadius.circular(12)),
                                    child: const Icon(Icons.picture_as_pdf_rounded, color: Colors.redAccent, size: 24),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text((p['title'] ?? p['subject'] ?? 'دورة امتحانية').toString(), style: TextStyle(color: t.ink, fontWeight: FontWeight.w900, fontSize: 13.5)),
                                        Text('${p['faculty'] ?? ''} • ${p['year'] ?? ''}', style: TextStyle(color: t.muted, fontSize: 11.2)),
                                      ],
                                    ),
                                  ),
                                  if (url.isNotEmpty)
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(backgroundColor: t.primaryDark, foregroundColor: t.accentLight, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                      label: const Text('فتح PDF', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
                                      onPressed: () => _openPdfDirect(context, url),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3) قسم العلامات الامتحانية: كل فرع ← 4 سنوات ← واجهة علامات مقسمة (نظري + عملي)
class ExamGradesScreen extends StatefulWidget {
  final AppStore store;
  const ExamGradesScreen({super.key, required this.store});

  @override
  State<ExamGradesScreen> createState() => _ExamGradesScreenState();
}

class _ExamGradesScreenState extends State<ExamGradesScreen> {
  static const _yearLabels = {
    1: 'السنة الأولى',
    2: 'السنة الثانية',
    3: 'السنة الثالثة',
    4: 'السنة الرابعة',
    5: 'السنة الخامسة',
    6: 'السنة السادسة',
  };
  List<String> _yearsFor(String faculty) =>
      widget.store.yearsForFaculty(faculty).map((n) => _yearLabels[n] ?? 'السنة $n').toList();
  List<Map<String, dynamic>> _grades = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final snap = await FirebaseFirestore.instance.collection('exam_grades').limit(400).get().timeout(const Duration(seconds: 8));
      _grades = snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  List<Map<String, dynamic>> _forYear(String faculty, String year) {
    return _grades.where((g) {
      final gf = (g['faculty'] ?? '').toString().trim();
      final gy = (g['year'] ?? '').toString().trim();
      final facMatch = gf.isEmpty || gf == faculty;
      final yearMatch = gy == year;
      return facMatch && yearMatch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final faculty = widget.store.selectedFaculty;
    final _years = _yearsFor(faculty);
    final t = FacultyThemeData.forFaculty(faculty, dark: widget.store.darkMode);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: t.canvas,
        appBar: AppBar(
          backgroundColor: t.primaryDark,
          foregroundColor: t.accentLight,
          title: const Text('العلامات الامتحانية', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
          actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)],
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: t.primary))
            : ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: t.primaryDark,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('الفرع الحالي: $faculty',
                            style: TextStyle(color: t.accentLight, fontWeight: FontWeight.w900, fontSize: 14)),
                        const SizedBox(height: 4),
                        const Text('اختر السنة الدراسية لفتح واجهة العلامات المقسّمة (نظري وعملي).',
                            style: TextStyle(color: Colors.white70, fontSize: 11.8)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...List.generate(_years.length, (i) {
                    final year = _years[i];
                    final yearItems = _forYear(faculty, year);
                    final theoryCount = yearItems.where((g) => (g['type'] ?? 'theory').toString() == 'theory').length;
                    final pracCount = yearItems.where((g) => (g['type'] ?? 'theory').toString() == 'practical').length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => YearGradesScreen(
                              store: widget.store,
                              faculty: faculty,
                              year: year,
                              allGrades: yearItems,
                            ),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: t.card,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: t.border),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: t.primary.withOpacity(0.14),
                                child: Text('${i + 1}',
                                    style: TextStyle(color: t.primaryDark, fontWeight: FontWeight.w900, fontSize: 15)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(year,
                                        style: TextStyle(color: t.ink, fontWeight: FontWeight.w900, fontSize: 15)),
                                    const SizedBox(height: 3),
                                    Text('نظري: $theoryCount  •  عملي: $pracCount',
                                        style: TextStyle(color: t.muted, fontSize: 12, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                              Icon(Icons.arrow_back_ios_new_rounded, color: t.primary, size: 17),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }
}

/// واجهة علامات سنة محددة مقسّمة إلى تبويبين: (نظري + عملي)
class YearGradesScreen extends StatefulWidget {
  final AppStore store;
  final String faculty;
  final String year;
  final List<Map<String, dynamic>> allGrades;
  final bool autoFetch;
  const YearGradesScreen({
    super.key,
    required this.store,
    required this.faculty,
    required this.year,
    required this.allGrades,
    this.autoFetch = false,
  });

  @override
  State<YearGradesScreen> createState() => _YearGradesScreenState();
}

class _YearGradesScreenState extends State<YearGradesScreen> {
  late List<Map<String, dynamic>> _grades;
  bool _loading = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _grades = List<Map<String, dynamic>>.from(widget.allGrades);
    if (widget.autoFetch) _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final snap = await FirebaseFirestore.instance.collection('exam_grades').limit(400).get().timeout(const Duration(seconds: 8));
      _grades = snap.docs
          .map((d) => {'id': d.id, ...d.data()})
          .where((g) {
            final gf = (g['faculty'] ?? '').toString().trim();
            final gy = (g['year'] ?? '').toString().trim();
            return (gf.isEmpty || gf == widget.faculty) && gy == widget.year;
          })
          .toList();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Widget _buildTab(FacultyThemeData t, String type) {
    final items = _grades.where((g) {
      if ((g['type'] ?? 'theory').toString() != type) return false;
      if (_query.trim().isEmpty) return true;
      final hay = '${g['studentName'] ?? ''} ${g['studentId'] ?? ''} ${g['subject'] ?? ''}'.toLowerCase();
      return hay.contains(_query.trim().toLowerCase());
    }).toList();

    if (items.isEmpty) {
      return Center(
        child: Text(
          type == 'theory'
              ? 'لا توجد علامات نظرية مرفوعة لـ ${widget.year} حالياً.'
              : 'لا توجد علامات عملية مرفوعة لـ ${widget.year} حالياً.',
          style: TextStyle(color: t.muted, fontSize: 13),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final g = items[i];
        final pdf = (g['pdfUrl'] ?? '').toString();
        return Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: t.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: t.primary.withOpacity(0.14),
                child: Text(
                  (g['score'] ?? '—').toString(),
                  style: TextStyle(color: t.primaryDark, fontWeight: FontWeight.w900, fontSize: 12),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text((g['subject'] ?? 'مادة').toString(),
                        style: TextStyle(color: t.ink, fontWeight: FontWeight.w900, fontSize: 13.5)),
                    Text(
                      '${g['studentName'] ?? ''} ${g['studentId'] ?? ''} • ${widget.year}',
                      style: TextStyle(color: t.muted, fontSize: 11.2),
                    ),
                  ],
                ),
              ),
              if (pdf.isNotEmpty)
                IconButton(
                  tooltip: 'فتح ملف العلامات PDF',
                  icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.redAccent),
                  onPressed: () => _openPdfDirect(context, pdf),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = FacultyThemeData.forFaculty(widget.faculty, dark: widget.store.darkMode);
    return DefaultTabController(
      length: 2,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: t.canvas,
          appBar: AppBar(
            backgroundColor: t.primaryDark,
            foregroundColor: t.accentLight,
            title: Text('علامات ${widget.year}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _refresh)],
            bottom: TabBar(
              indicatorColor: t.accentLight,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
              tabs: const [
                Tab(text: 'نظري'),
                Tab(text: 'عملي'),
              ],
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: TextStyle(color: t.ink, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسمك أو رقمك الجامعي أو المادة...',
                    hintStyle: TextStyle(color: t.muted, fontSize: 12),
                    prefixIcon: Icon(Icons.search_rounded, color: t.primary),
                    filled: true,
                    fillColor: t.card,
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: t.border)),
                  ),
                ),
              ),
              Expanded(
                child: _loading
                    ? Center(child: CircularProgressIndicator(color: t.primary))
                    : TabBarView(
                        children: [
                          _buildTab(t, 'theory'),
                          _buildTab(t, 'practical'),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
