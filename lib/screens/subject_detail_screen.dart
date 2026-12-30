import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/app_models.dart';
import '../models/faculty_theme.dart';
import '../services/app_store.dart';

/// شاشة تصفّح المادة كاملة داخل التطبيق (بدون تحويل لتلغرام عند النقر)
/// مع قفل الملخصات والملخص العلمي والأسئلة والأجوبة والمؤتمتة والصح والخطأ بكود تفعيل
class SubjectDetailScreen extends StatefulWidget {
  final AppStore store;
  final SubjectItem subject;
  const SubjectDetailScreen({super.key, required this.store, required this.subject});

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  bool loading = true;
  bool activating = false;
  final codeCtrl = TextEditingController();

  List<SummaryItem> summaries = [];
  List<SummaryItem> scientificSummaries = [];
  List<QaItem> qaList = [];
  List<McqItem> mcqs = [];
  List<TrueFalseItem> tfList = [];

  final Map<int, int> mcqAnswers = {};
  final Map<int, bool> tfAnswers = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final raw = await widget.store.loadSubjectContent(widget.subject);

    final sList = <SummaryItem>[];
    if (raw['summaries'] is List) {
      for (final x in raw['summaries'] as List) {
        if (x is Map) sList.add(SummaryItem.fromMap(Map<String, dynamic>.from(x)));
      }
    }
    if (sList.isEmpty && raw['lectures'] is List) {
      for (final x in raw['lectures'] as List) {
        if (x is Map) {
          final m = Map<String, dynamic>.from(x);
          sList.add(SummaryItem(
            title: (m['title'] ?? m['name'] ?? 'ملخص').toString(),
            content: (m['content'] ?? m['note'] ?? m['summary'] ?? 'محتوى هذه المحاضرة متوفر للقراءة داخل التطبيق.').toString(),
            tag: (m['type'] ?? 'ملخص').toString(),
          ));
        }
      }
    }

    final sciList = <SummaryItem>[];
    final rawSci = raw['scientificSummary'] ?? raw['scientific_summary'];
    if (rawSci is List) {
      for (final x in rawSci) {
        if (x is Map) sciList.add(SummaryItem.fromMap(Map<String, dynamic>.from(x)));
      }
    } else if (rawSci is String && rawSci.trim().isNotEmpty) {
      sciList.add(SummaryItem(title: 'الملخص العلمي — ${widget.subject.name}', content: rawSci.trim(), tag: 'ملخص علمي'));
    }

    final qas = <QaItem>[];
    final rawQa = raw['qa'] ?? raw['qna'] ?? raw['flashcards'];
    if (rawQa is List) {
      for (final x in rawQa) {
        if (x is Map) qas.add(QaItem.fromMap(Map<String, dynamic>.from(x)));
      }
    }

    final qList = <McqItem>[];
    final rq = raw['questions'] ?? raw['mcqs'];
    if (rq is List) {
      for (final x in rq) {
        if (x is Map) {
          final q = McqItem.fromMap(Map<String, dynamic>.from(x));
          if (q.question.isNotEmpty && q.options.isNotEmpty) qList.add(q);
        }
      }
    }

    final tfs = <TrueFalseItem>[];
    final rtf = raw['trueFalse'] ?? raw['tf'] ?? raw['true_false'];
    if (rtf is List) {
      for (final x in rtf) {
        if (x is Map) {
          final tf = TrueFalseItem.fromMap(Map<String, dynamic>.from(x));
          if (tf.statement.isNotEmpty) tfs.add(tf);
        }
      }
    }

    if (!mounted) return;
    setState(() {
      summaries = sList;
      scientificSummaries = sciList;
      qaList = qas;
      mcqs = qList;
      tfList = tfs;
      loading = false;
    });
  }

  void _openInAppReader(SummaryItem item, FacultyThemeData t) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.45,
        maxChildSize: 0.94,
        builder: (_, ctrl) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: ListView(
            controller: ctrl,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(color: t.border, borderRadius: BorderRadius.circular(99)),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(99)),
                    child: Text(item.tag, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: t.dark ? t.accentLight : t.primary)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(item.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: t.ink)),
              const SizedBox(height: 12),
              Divider(color: t.border),
              const SizedBox(height: 12),
              SelectableText(
                item.content,
                style: TextStyle(fontSize: 14.5, height: 1.75, fontWeight: FontWeight.w600, color: t.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLockedGate(FacultyThemeData t, String sectionTitle) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: t.accent.withOpacity(0.55), width: 1.3),
            boxShadow: [BoxShadow(color: t.primaryDark.withOpacity(0.08), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(color: t.primaryDark, shape: BoxShape.circle),
                child: Icon(Icons.lock_rounded, color: t.accentLight, size: 28),
              ),
              const SizedBox(height: 14),
              Text('قسم «$sectionTitle» مخصّص للمشتركين', textAlign: TextAlign.center, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: t.ink)),
              const SizedBox(height: 6),
              Text(
                'يمكنك تصفّح المادة بحرية داخل التطبيق، ولتفعيل الملخصات والملخص العلمي والأسئلة والأجوبة والمؤتمتة والصح والخطأ أدخل كود التفعيل:',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, height: 1.5, color: t.muted, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: codeCtrl,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: 'أدخل كود التفعيل هنا...',
                  filled: true,
                  fillColor: t.canvas,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: t.border)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: t.primaryDark,
                    foregroundColor: t.accentLight,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: activating
                      ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: t.accentLight))
                      : const Icon(Icons.vpn_key_rounded, size: 18),
                  label: const Text('تفعيل الكود وفتح المحتوى', style: TextStyle(fontWeight: FontWeight.w900)),
                  onPressed: activating
                      ? null
                      : () async {
                          setState(() => activating = true);
                          final err = await widget.store.activateWithCode(codeCtrl.text);
                          if (!mounted) return;
                          setState(() => activating = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(err ?? 'تم تفعيل الكود بنجاح! تم فتح جميع أقسام المادة.')),
                          );
                        },
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => launchUrl(Uri.parse(AppConst.telegramUrl), mode: LaunchMode.externalApplication),
                icon: Icon(Icons.send_rounded, size: 15, color: t.primary),
                label: Text('ليس لديك كود؟ تواصل عبر ${AppConst.telegramHandle}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: t.primary)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummariesList(FacultyThemeData t, List<SummaryItem> items, String emptyText) {
    if (items.isEmpty) {
      return Center(child: Text(emptyText, style: TextStyle(color: t.muted, fontWeight: FontWeight.w700)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final item = items[i];
        return Material(
          color: t.card,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _openInAppReader(item, t),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: t.border)),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(14)),
                    child: Icon(Icons.menu_book_rounded, color: t.dark ? t.accentLight : t.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink)),
                        const SizedBox(height: 3),
                        Text(item.content, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: t.muted)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_left_rounded, color: t.accent),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildQaTab(FacultyThemeData t) {
    if (qaList.isEmpty) {
      return Center(child: Text('لا توجد أسئلة وأجوبة مضافة لهذه المادة بعد.', style: TextStyle(color: t.muted, fontWeight: FontWeight.w700)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: qaList.length,
      itemBuilder: (_, i) {
        final qa = qaList[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: t.border)),
          child: ExpansionTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text('س${i + 1}. ${qa.question}', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink)),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الجواب: ${qa.answer}', style: TextStyle(fontSize: 13, height: 1.55, fontWeight: FontWeight.w700, color: t.primary)),
              if (qa.explanation.isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(12)),
                  child: Text('💡 سبب الإجابة: ${qa.explanation}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: t.ink)),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildMcqTab(FacultyThemeData t) {
    if (mcqs.isEmpty) {
      return Center(child: Text('لا توجد أسئلة مؤتمتة مضافة لهذه المادة بعد.', style: TextStyle(color: t.muted, fontWeight: FontWeight.w700)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: mcqs.length,
      itemBuilder: (_, i) {
        final q = mcqs[i];
        final picked = mcqAnswers[i];
        final answered = picked != null;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: t.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('س${i + 1}. ${q.question}', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink)),
              const SizedBox(height: 10),
              ...List.generate(q.options.length, (j) {
                final isSel = picked == j;
                final isRight = j == q.correctIndex;
                Color bg = t.canvas;
                Color bd = t.border;
                if (answered && isRight) {
                  bg = const Color(0xFFE6F6EE);
                  bd = const Color(0xFF059669);
                } else if (answered && isSel && !isRight) {
                  bg = const Color(0xFFFEF2F2);
                  bd = const Color(0xFFDC2626);
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => mcqAnswers[i] = j),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: bd, width: (answered && (isRight || isSel)) ? 1.6 : 1),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: Text(q.options[j], style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: t.ink))),
                          if (answered && isRight) const Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 18),
                          if (answered && isSel && !isRight) const Icon(Icons.cancel_rounded, color: Color(0xFFDC2626), size: 18),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              if (answered && q.explanation.isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: t.soft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: t.accent.withOpacity(0.4)),
                  ),
                  child: Text('💡 سبب صحة الجواب: ${q.explanation}', style: TextStyle(fontSize: 12, height: 1.45, fontWeight: FontWeight.w700, color: t.ink)),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildTrueFalseTab(FacultyThemeData t) {
    if (tfList.isEmpty) {
      return Center(child: Text('لا توجد أسئلة صح وخطأ مضافة لهذه المادة بعد.', style: TextStyle(color: t.muted, fontWeight: FontWeight.w700)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: tfList.length,
      itemBuilder: (_, i) {
        final tf = tfList[i];
        final picked = tfAnswers[i];
        final answered = picked != null;
        final isCorrect = answered && picked == tf.isTrue;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: t.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(99)),
                    child: Text(tf.topic, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: t.dark ? t.accentLight : t.primary)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('${i + 1}. ${tf.statement}', style: TextStyle(fontSize: 13.8, height: 1.5, fontWeight: FontWeight.w900, color: t.ink)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: answered && tf.isTrue
                            ? const Color(0xFFE6F6EE)
                            : (answered && picked == true && !tf.isTrue ? const Color(0xFFFEF2F2) : t.canvas),
                        side: BorderSide(
                          color: answered && tf.isTrue
                              ? const Color(0xFF059669)
                              : (answered && picked == true && !tf.isTrue ? const Color(0xFFDC2626) : t.border),
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      icon: const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF059669), size: 19),
                      label: Text('صح', style: TextStyle(fontWeight: FontWeight.w900, color: t.ink)),
                      onPressed: () => setState(() => tfAnswers[i] = true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: answered && !tf.isTrue
                            ? const Color(0xFFE6F6EE)
                            : (answered && picked == false && tf.isTrue ? const Color(0xFFFEF2F2) : t.canvas),
                        side: BorderSide(
                          color: answered && !tf.isTrue
                              ? const Color(0xFF059669)
                              : (answered && picked == false && tf.isTrue ? const Color(0xFFDC2626) : t.border),
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      icon: const Icon(Icons.highlight_off_rounded, color: Color(0xFFDC2626), size: 19),
                      label: Text('خطأ', style: TextStyle(fontWeight: FontWeight.w900, color: t.ink)),
                      onPressed: () => setState(() => tfAnswers[i] = false),
                    ),
                  ),
                ],
              ),
              if (answered) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: isCorrect ? const Color(0xFFE6F6EE) : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isCorrect ? const Color(0xFF059669) : const Color(0xFFDC2626)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isCorrect
                            ? '✅ إجابتك صحيحة! (الجواب: ${tf.isTrue ? 'صح' : 'خطأ'})'
                            : '❌ إجابة خاطئة — الصحيح هو: ${tf.isTrue ? 'صح' : 'خطأ'}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: isCorrect ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                        ),
                      ),
                      if (tf.explanation.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          '💡 التفسير: ${tf.explanation}',
                          style: TextStyle(fontSize: 12, height: 1.45, fontWeight: FontWeight.w700, color: t.ink),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (_, __) {
        final t = widget.store.activeTheme;
        final unlocked = widget.store.isSubjectUnlocked(widget.subject);
        return DefaultTabController(
          length: 5,
          child: Scaffold(
            backgroundColor: t.canvas,
            appBar: AppBar(
              backgroundColor: t.primaryDark,
              foregroundColor: t.accentLight,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.subject.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                  Text(
                    '${widget.subject.faculty} • السنة ${widget.subject.year} • الفصل ${widget.subject.semester == 1 ? 'الأول' : 'الثاني'}',
                    style: const TextStyle(fontSize: 10, color: Colors.white70),
                  ),
                ],
              ),
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: t.accent,
                labelColor: t.accentLight,
                unselectedLabelColor: Colors.white60,
                labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
                tabs: [
                  Tab(icon: Icon(unlocked ? Icons.menu_book_rounded : Icons.lock_outline_rounded, size: 17), text: 'الملخصات'),
                  Tab(icon: Icon(unlocked ? Icons.science_rounded : Icons.lock_outline_rounded, size: 17), text: 'الملخص العلمي'),
                  Tab(icon: Icon(unlocked ? Icons.question_answer_rounded : Icons.lock_outline_rounded, size: 17), text: 'أسئلة وأجوبة'),
                  Tab(icon: Icon(unlocked ? Icons.quiz_rounded : Icons.lock_outline_rounded, size: 17), text: 'المؤتمتة'),
                  Tab(icon: Icon(unlocked ? Icons.rule_rounded : Icons.lock_outline_rounded, size: 17), text: 'صح وخطأ'),
                ],
              ),
            ),
            body: loading
                ? Center(child: CircularProgressIndicator(color: t.primary))
                : TabBarView(
                    children: [
                      unlocked ? _buildSummariesList(t, summaries, 'لا توجد ملخصات مضافة لهذه المادة بعد.') : _buildLockedGate(t, 'الملخصات'),
                      unlocked ? _buildSummariesList(t, scientificSummaries, 'لا يوجد ملخص علمي مضاف لهذه المادة بعد.') : _buildLockedGate(t, 'الملخص العلمي'),
                      unlocked ? _buildQaTab(t) : _buildLockedGate(t, 'الأسئلة والأجوبة'),
                      unlocked ? _buildMcqTab(t) : _buildLockedGate(t, 'الأسئلة المؤتمتة'),
                      unlocked ? _buildTrueFalseTab(t) : _buildLockedGate(t, 'أسئلة الصح والخطأ'),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
