import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/app_models.dart';
import '../services/app_store.dart';

class SubjectDetailScreen extends StatefulWidget {
  final AppStore store;
  final SubjectItem subject;
  const SubjectDetailScreen({super.key, required this.store, required this.subject});

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  bool loading = true;
  List<LectureItem> lectures = [];
  List<McqItem> questions = [];
  List<FlashcardItem> flashcards = [];

  // حالة الاختبار السريع داخل المادة
  final Map<int, int> answers = {};
  bool showResult = false;
  int cardIdx = 0;
  bool showBack = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final raw = await widget.store.loadSubjectContent(widget.subject);
    final lecList = <LectureItem>[];
    if (raw['lectures'] is List) {
      for (final x in raw['lectures'] as List) {
        if (x is Map) lecList.add(LectureItem.fromMap(Map<String, dynamic>.from(x)));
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
    final fList = <FlashcardItem>[];
    if (raw['flashcards'] is List) {
      for (final x in raw['flashcards'] as List) {
        if (x is Map) fList.add(FlashcardItem.fromMap(Map<String, dynamic>.from(x)));
      }
    }
    if (!mounted) return;
    setState(() {
      lectures = lecList;
      questions = qList;
      flashcards = fList;
      loading = false;
    });
  }

  Future<void> _openUrl(String url) async {
    final target = url.trim().isEmpty ? AppConst.telegramUrl : url.trim();
    final uri = Uri.tryParse(target);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.ivory,
        appBar: AppBar(
          backgroundColor: AppColors.emeraldDark,
          foregroundColor: AppColors.goldLight,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.subject.name, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
              Text(
                '${widget.subject.faculty} • السنة ${widget.subject.year} • الفصل ${widget.subject.semester == 1 ? 'الأول' : 'الثاني'}',
                style: const TextStyle(fontSize: 10.5, color: Color(0xFFD5C9AE)),
              ),
            ],
          ),
          bottom: const TabBar(
            indicatorColor: AppColors.gold,
            labelColor: AppColors.goldLight,
            unselectedLabelColor: Color(0xFFB8C7C3),
            labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            tabs: [
              Tab(icon: Icon(Icons.menu_book_rounded, size: 18), text: 'المحاضرات'),
              Tab(icon: Icon(Icons.quiz_rounded, size: 18), text: 'الأسئلة'),
              Tab(icon: Icon(Icons.style_rounded, size: 18), text: 'البطاقات'),
            ],
          ),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.emerald))
            : TabBarView(
                children: [
                  _buildLectures(),
                  _buildQuiz(),
                  _buildFlashcards(),
                ],
              ),
      ),
    );
  }

  Widget _buildLectures() {
    if (lectures.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.folder_open_rounded, size: 46, color: AppColors.muted),
              const SizedBox(height: 8),
              const Text('لا توجد محاضرات مرفوعة لهذه المادة بعد.', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted)),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _openUrl(AppConst.telegramUrl),
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text('متابعة القناة الرسمية'),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: lectures.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final l = lectures[i];
        final isVideo = l.type.contains('vid') || l.type.contains('youtube');
        final isAudio = l.type.contains('aud') || l.type.contains('mp3');
        final icon = isVideo
            ? Icons.play_circle_fill_rounded
            : isAudio
                ? Icons.headphones_rounded
                : Icons.picture_as_pdf_rounded;
        final color = isVideo ? const Color(0xFFDC2626) : isAudio ? const Color(0xFF7C3AED) : AppColors.emerald;
        return Material(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _openUrl(l.url),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.ink)),
                        if (l.note.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(l.note, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                        ],
                      ],
                    ),
                  ),
                  const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.goldText),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuiz() {
    if (questions.isEmpty) {
      return const Center(child: Text('لا توجد أسئلة مؤتمتة لهذه المادة بعد.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)));
    }
    int correct = 0;
    if (showResult) {
      for (int i = 0; i < questions.length; i++) {
        if (answers[i] == questions[i].correctIndex) correct++;
      }
    }
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (showResult)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.emeraldDark,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.gold),
            ),
            child: Row(
              children: [
                const Icon(Icons.workspace_premium_rounded, color: AppColors.goldLight, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('النتيجة: $correct من ${questions.length}', style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w900, fontSize: 15)),
                      Text(
                        'النسبة المئوية: ${((correct / questions.length) * 100).round()}%',
                        style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    answers.clear();
                    showResult = false;
                  }),
                  child: const Text('إعادة', style: TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ...List.generate(questions.length, (i) {
          final q = questions[i];
          final picked = answers[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('س${i + 1}. ${q.question}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.ink)),
                const SizedBox(height: 8),
                ...List.generate(q.options.length, (j) {
                  final isSel = picked == j;
                  final isRight = j == q.correctIndex;
                  Color bg = AppColors.ivory;
                  Color bd = AppColors.border;
                  if (showResult && isRight) {
                    bg = AppColors.emeraldSoft;
                    bd = AppColors.emerald;
                  } else if (showResult && isSel && !isRight) {
                    bg = const Color(0xFFFEF2F2);
                    bd = AppColors.danger;
                  } else if (isSel) {
                    bg = AppColors.goldSoft;
                    bd = AppColors.gold;
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: showResult ? null : () => setState(() => answers[i] = j),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: bd, width: isSel || (showResult && isRight) ? 1.6 : 1),
                        ),
                        child: Text(q.options[j], style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                      ),
                    ),
                  );
                }),
                if (showResult && q.explanation.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('💡 ${q.explanation}', style: const TextStyle(fontSize: 11.5, color: AppColors.emerald, fontWeight: FontWeight.w700)),
                ],
              ],
            ),
          );
        }),
        if (!showResult)
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.emeraldDark,
              foregroundColor: AppColors.goldLight,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            icon: const Icon(Icons.check_circle_outline_rounded),
            label: const Text('تصحيح الاختبار وعرض النتيجة', style: TextStyle(fontWeight: FontWeight.w900)),
            onPressed: answers.isEmpty
                ? null
                : () async {
                    final wrongByTopic = <String, int>{};
                    int ok = 0;
                    for (int i = 0; i < questions.length; i++) {
                      if (answers[i] == questions[i].correctIndex) {
                        ok++;
                      } else {
                        final t = questions[i].topic;
                        wrongByTopic[t] = (wrongByTopic[t] ?? 0) + 1;
                      }
                    }
                    await widget.store.recordExamResult(correct: ok, total: questions.length, wrongByTopic: wrongByTopic);
                    setState(() => showResult = true);
                  },
          ),
      ],
    );
  }

  Widget _buildFlashcards() {
    if (flashcards.isEmpty) {
      return const Center(child: Text('لا توجد بطاقات مراجعة لهذه المادة بعد.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)));
    }
    final card = flashcards[cardIdx % flashcards.length];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('بطاقة ${cardIdx + 1} من ${flashcards.length}', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.muted)),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => setState(() => showBack = !showBack),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 220),
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: showBack ? AppColors.emeraldDark : AppColors.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: showBack ? AppColors.gold : AppColors.border, width: 1.8),
                boxShadow: [BoxShadow(color: AppColors.emeraldDark.withOpacity(0.10), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    showBack ? 'الإجابة' : 'السؤال (اضغط لقلب البطاقة)',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: showBack ? AppColors.gold : AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    showBack ? card.back : card.front,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      height: 1.5,
                      fontWeight: FontWeight.w900,
                      color: showBack ? AppColors.goldLight : AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  cardIdx = (cardIdx - 1 + flashcards.length) % flashcards.length;
                  showBack = false;
                }),
                icon: const Icon(Icons.chevron_right_rounded),
                label: const Text('السابقة'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.emeraldDark, foregroundColor: AppColors.goldLight),
                onPressed: () => setState(() {
                  cardIdx = (cardIdx + 1) % flashcards.length;
                  showBack = false;
                }),
                icon: const Icon(Icons.chevron_left_rounded),
                label: const Text('التالية'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
