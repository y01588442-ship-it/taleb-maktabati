import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/app_models.dart';
import '../../services/app_store.dart';

class ExamsTab extends StatefulWidget {
  final AppStore store;
  const ExamsTab({super.key, required this.store});

  @override
  State<ExamsTab> createState() => _ExamsTabState();
}

class _ExamsTabState extends State<ExamsTab> {
  bool running = false;
  bool finished = false;
  int secondsLeft = 180;
  Timer? _timer;
  List<McqItem> questions = [];
  int currentIdx = 0;
  final Map<int, int> picked = {};
  int lastCorrect = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _startTimedExam() async {
    final pool = <McqItem>[];
    final targetSubs = widget.store.subjects.where((s) => s.faculty == widget.store.selectedFaculty).take(3).toList();
    final subs = targetSubs.isNotEmpty ? targetSubs : widget.store.subjects.take(2).toList();
    for (final s in subs) {
      final raw = await widget.store.loadSubjectContent(s);
      final rq = raw['questions'] ?? raw['mcqs'];
      if (rq is List) {
        for (final x in rq) {
          if (x is Map) {
            final q = McqItem.fromMap(Map<String, dynamic>.from(x));
            if (q.question.isNotEmpty && q.options.isNotEmpty) pool.add(q);
          }
        }
      }
    }
    pool.shuffle();
    final chosen = pool.take(10).toList();
    if (chosen.isEmpty) return;

    _timer?.cancel();
    setState(() {
      questions = chosen;
      picked.clear();
      currentIdx = 0;
      secondsLeft = chosen.length * 30;
      running = true;
      finished = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (secondsLeft <= 1) {
        t.cancel();
        _finishExam();
      } else {
        setState(() => secondsLeft--);
      }
    });
  }

  Future<void> _finishExam() async {
    _timer?.cancel();
    int ok = 0;
    final wrongByTopic = <String, int>{};
    for (int i = 0; i < questions.length; i++) {
      if (picked[i] == questions[i].correctIndex) {
        ok++;
      } else {
        final t = questions[i].topic;
        wrongByTopic[t] = (wrongByTopic[t] ?? 0) + 1;
      }
    }
    await widget.store.recordExamResult(correct: ok, total: questions.length, wrongByTopic: wrongByTopic);
    if (!mounted) return;
    setState(() {
      lastCorrect = ok;
      running = false;
      finished = true;
    });
  }

  String _fmtTimer(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    if (running && questions.isNotEmpty) {
      final q = questions[currentIdx];
      final sel = picked[currentIdx];
      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: AppColors.emeraldDark, borderRadius: BorderRadius.circular(16)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('سؤال ${currentIdx + 1} من ${questions.length}', style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w900)),
                Row(
                  children: [
                    const Icon(Icons.timer_rounded, size: 17, color: AppColors.goldLight),
                    const SizedBox(width: 4),
                    Text(_fmtTimer(secondsLeft), style: TextStyle(color: secondsLeft < 20 ? Colors.redAccent : Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(99)),
                  child: Text(q.topic, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.goldText)),
                ),
                const SizedBox(height: 10),
                Text(q.question, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.ink, height: 1.45)),
                const SizedBox(height: 12),
                ...List.generate(q.options.length, (j) {
                  final active = sel == j;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => picked[currentIdx] = j),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: active ? AppColors.emeraldSoft : AppColors.ivory,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: active ? AppColors.emerald : AppColors.border, width: active ? 1.8 : 1),
                        ),
                        child: Text(q.options[j], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink)),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              if (currentIdx > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => currentIdx--),
                    child: const Text('السابق'),
                  ),
                ),
              if (currentIdx > 0) const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.emeraldDark, foregroundColor: AppColors.goldLight, padding: const EdgeInsets.symmetric(vertical: 13)),
                  onPressed: () {
                    if (currentIdx < questions.length - 1) {
                      setState(() => currentIdx++);
                    } else {
                      _finishExam();
                    }
                  },
                  child: Text(currentIdx < questions.length - 1 ? 'السؤال التالي' : 'إنهاء وتصحيح', style: const TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ],
      );
    }

    final weakEntries = widget.store.weaknessErrors.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final acc = widget.store.totalAnswered == 0 ? 0 : ((widget.store.totalCorrectAnswers / widget.store.totalAnswered) * 100).round();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.emeraldDark,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.gold.withOpacity(0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('الاختبار المؤقت الذكي', style: TextStyle(color: AppColors.goldLight, fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                'أسئلة عشوائية مخصصة لـ ${widget.store.selectedFaculty} مع مؤقت وتصحيح فوري وتقرير نقاط ضعف.',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.emeraldDark,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('ابدأ الاختبار الآن', style: TextStyle(fontWeight: FontWeight.w900)),
                  onPressed: _startTimedExam,
                ),
              ),
            ],
          ),
        ),
        if (finished) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.emeraldSoft, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.emerald)),
            child: Row(
              children: [
                const Icon(Icons.emoji_events_rounded, color: AppColors.emerald, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'أحسنت! نتيجتك: $lastCorrect من ${questions.length} (${((lastCorrect / questions.length) * 100).round()}%)',
                    style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.emeraldDark, fontSize: 13.5),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            _miniStat('الاختبارات المنجزة', '${widget.store.completedExams}', AppColors.emerald),
            const SizedBox(width: 8),
            _miniStat('نسبة الدقة العامة', '$acc%', AppColors.goldText),
          ],
        ),
        const SizedBox(height: 16),
        const Text('تقرير نقاط الضعف حسب المحور', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: AppColors.ink)),
        const SizedBox(height: 8),
        if (weakEntries.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
            child: const Text('لا توجد نقاط ضعف مسجّلة بعد. أكمل اختباراً مؤقتاً لعرض التحليل.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
          )
        else
          ...weakEntries.take(6).map((e) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(99)),
                      child: Text('${e.value} أخطاء', style: const TextStyle(color: AppColors.danger, fontSize: 11, fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
              )),
      ],
    );
  }

  Widget _miniStat(String label, String val, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
          child: Column(
            children: [
              Text(val, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: c)),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );
}
