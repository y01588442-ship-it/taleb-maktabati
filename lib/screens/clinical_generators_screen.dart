import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/faculty_theme.dart';
import '../services/app_store.dart';

/// شاشة المولّدات التفاعلية ومرجع الصيدلة المنقولة بالكامل من النسخة القديمة:
/// 1) مولّد الحالات السريرية العشوائية (ملايين التركيبات)
/// 2) مولّد الأسئلة اليومية التفاعلي (15 صيغة × 25 موضوع)
/// 3) مرجع الصيدلة (التصنيفات، الأشكال الدوائية، العيارات، المواصفات)
/// 4) مولّد المهام اليومية والأسبوعية مع نقاط XP
class ClinicalGeneratorsScreen extends StatefulWidget {
  final AppStore store;
  final int initialTab;
  const ClinicalGeneratorsScreen({super.key, required this.store, this.initialTab = 0});

  @override
  State<ClinicalGeneratorsScreen> createState() => _ClinicalGeneratorsScreenState();
}

class _ClinicalGeneratorsScreenState extends State<ClinicalGeneratorsScreen> {
  final _rng = Random();
  bool _loading = true;

  Map<String, dynamic> _extras = {};
  Map<String, dynamic> _pharmacy = {};

  // حالة مولّد الحالات العشوائي
  Map<String, String>? _currentCase;
  bool _showCaseAnswer = false;

  // حالة مولّد الأسئلة اليومية
  Map<String, dynamic>? _currentQ;
  int? _pickedQ;

  // حالة المهام المولّدة
  List<Map<String, dynamic>> _generatedDaily = [];
  List<Map<String, dynamic>> _generatedWeekly = [];
  final Set<String> _doneTasks = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final exRaw = await rootBundle.loadString('assets/data/old_app_extras.json');
      final phRaw = await rootBundle.loadString('assets/data/pharmacy_ref.json');
      if (!mounted) return;
      _extras = Map<String, dynamic>.from(jsonDecode(exRaw) as Map);
      _pharmacy = Map<String, dynamic>.from(jsonDecode(phRaw) as Map);
      _rollCase();
      _rollQuestion();
      _rollTasks();
      setState(() => _loading = false);
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _rollCase() {
    final rg = (_extras['randomGen'] as Map?) ?? {};
    final ages = (rg['ages'] as List?) ?? [35];
    final genders = (rg['genders'] as List?) ?? ['مريض'];
    final conds = (rg['conds'] as List?) ?? [];
    final hrs = (rg['hr'] as List?) ?? [88];
    final bps = (rg['bp'] as List?) ?? ['118/76'];
    final spo2s = (rg['spo2'] as List?) ?? [96];
    final temps = (rg['temp'] as List?) ?? [37.0];
    if (conds.isEmpty) return;

    final age = ages[_rng.nextInt(ages.length)].toString();
    final gender = genders[_rng.nextInt(genders.length)].toString();
    final cond = conds[_rng.nextInt(conds.length)] as List;
    final hr = hrs[_rng.nextInt(hrs.length)].toString();
    final bp = bps[_rng.nextInt(bps.length)].toString();
    final spo2 = spo2s[_rng.nextInt(spo2s.length)].toString();
    final temp = temps[_rng.nextInt(temps.length)].toString();

    _currentCase = {
      'patient': '$gender عمره/عمرها $age سنة',
      'cond': cond[0].toString(),
      'action': cond.length > 1 ? cond[1].toString() : '',
      'vitals': 'BP $bp  •  HR $hr  •  SpO2 $spo2%  •  Temp $temp°C',
    };
    _showCaseAnswer = false;
  }

  void _rollQuestion() {
    final stems = (_extras['dailyStems'] as List?) ?? [];
    final topics = (_extras['dailyTopics'] as List?) ?? [];
    if (topics.isEmpty) return;
    final topic = Map<String, dynamic>.from(topics[_rng.nextInt(topics.length)] as Map);
    final k = (topic['k'] ?? '').toString();
    final ok = (topic['ok'] ?? '').toString();
    final wrongs = ((topic['w'] as List?) ?? []).map((e) => e.toString()).toList();
    final stem = stems.isNotEmpty
        ? stems[_rng.nextInt(stems.length)].toString().replaceAll('{topic}', k)
        : 'ما هي القيمة أو الإجابة الصحيحة حول: $k؟';
    final opts = <String>[ok, ...wrongs]..shuffle(_rng);
    _currentQ = {
      'stem': stem,
      'topic': k,
      'opts': opts,
      'ans': opts.indexOf(ok),
      'ok': ok,
    };
    _pickedQ = null;
  }

  void _rollTasks() {
    final topics = ((_extras['taskTopics'] as List?) ?? []).map((e) => e.toString()).toList();
    final dailies = (_extras['dailyTasks'] as List?) ?? [];
    final weeklies = (_extras['weeklyTasks'] as List?) ?? [];
    if (topics.isEmpty) return;

    List<Map<String, dynamic>> pick(List src, int count, String prefix) {
      final out = <Map<String, dynamic>>[];
      for (int i = 0; i < count && src.isNotEmpty; i++) {
        final item = src[_rng.nextInt(src.length)] as Map;
        final tName = topics[_rng.nextInt(topics.length)];
        out.add({
          'id': '${prefix}_$i\_${tName}_$i',
          'text': item['text'].toString().replaceAll('{topic}', tName),
          'xp': item['xp'] ?? 10,
        });
      }
      return out;
    }

    _generatedDaily = pick(dailies, 5, 'd');
    _generatedWeekly = pick(weeklies, 3, 'w');
  }

  @override
  Widget build(BuildContext context) {
    final t = FacultyThemeData.forFaculty(widget.store.selectedFaculty, dark: widget.store.darkMode);
    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialTab.clamp(0, 3),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: t.canvas,
          appBar: AppBar(
            backgroundColor: t.primaryDark,
            foregroundColor: t.accentLight,
            title: const Text('المولّدات التفاعلية ومرجع الصيدلة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            bottom: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: t.accentLight,
              labelColor: t.accentLight,
              unselectedLabelColor: Colors.white70,
              labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
              tabs: const [
                Tab(text: 'مولّد الحالات'),
                Tab(text: 'الأسئلة اليومية'),
                Tab(text: 'مرجع الصيدلة'),
                Tab(text: 'مولّد المهام'),
              ],
            ),
          ),
          body: _loading
              ? Center(child: CircularProgressIndicator(color: t.primary))
              : TabBarView(
                  children: [
                    _buildRandomCaseTab(t),
                    _buildDailyQuestionTab(t),
                    _buildPharmacyRefTab(t),
                    _buildTasksGeneratorTab(t),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildRandomCaseTab(FacultyThemeData t) {
    final c = _currentCase;
    if (c == null) return Center(child: Text('لا توجد بيانات حالات', style: TextStyle(color: t.muted)));
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: t.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: t.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text('حالة سريرية مولّدة تلقائياً', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: t.primaryDark))),
                ],
              ),
              const SizedBox(height: 12),
              Text(c['patient']!, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: t.ink)),
              const SizedBox(height: 6),
              Text('التشخيص المشتبه: ${c['cond']}', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: t.primary)),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(color: t.canvas, borderRadius: BorderRadius.circular(12), border: Border.all(color: t.border)),
                child: Text(c['vitals']!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: t.primaryDark)),
              ),
              const SizedBox(height: 14),
              if (_showCaseAnswer)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF10B981))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('التدخل السريري الأول والأصوب:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: Color(0xFF047857))),
                      const SizedBox(height: 4),
                      Text(c['action']!, style: TextStyle(fontSize: 13, color: t.ink, height: 1.45, fontWeight: FontWeight.w700)),
                    ],
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: t.primary, foregroundColor: Colors.white),
                    icon: const Icon(Icons.visibility_rounded),
                    label: const Text('إظهار التدخل السريري الصحيح', style: TextStyle(fontWeight: FontWeight.w900)),
                    onPressed: () => setState(() => _showCaseAnswer = true),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: t.primaryDark,
            foregroundColor: t.accentLight,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: const Icon(Icons.casino_rounded),
          label: const Text('توليد حالة سريرية جديدة', style: TextStyle(fontWeight: FontWeight.w900)),
          onPressed: () => setState(_rollCase),
        ),
      ],
    );
  }

  Widget _buildDailyQuestionTab(FacultyThemeData t) {
    final q = _currentQ;
    if (q == null) return Center(child: Text('لا توجد أسئلة يومية', style: TextStyle(color: t.muted)));
    final opts = q['opts'] as List<String>;
    final ans = q['ans'] as int;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: t.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(q['stem'].toString(), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: t.ink, height: 1.5)),
              const SizedBox(height: 12),
              ...List.generate(opts.length, (i) {
                Color bg = t.canvas;
                Color border = t.border;
                if (_pickedQ != null) {
                  if (i == ans) {
                    bg = const Color(0xFFDCFCE7);
                    border = const Color(0xFF16A34A);
                  } else if (_pickedQ == i) {
                    bg = const Color(0xFFFEE2E2);
                    border = const Color(0xFFDC2626);
                  }
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: _pickedQ == null ? () => setState(() => _pickedQ = i) : null,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(13), border: Border.all(color: border, width: 1.2)),
                      child: Text(opts[i], style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: t.ink)),
                    ),
                  ),
                );
              }),
              if (_pickedQ != null) ...[
                const SizedBox(height: 6),
                Text(
                  _pickedQ == ans ? 'إجابة صحيحة! ممتاز 👏' : 'الإجابة الصحيحة: ${q['ok']}',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: _pickedQ == ans ? const Color(0xFF047857) : const Color(0xFFB45309)),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: t.primaryDark,
            foregroundColor: t.accentLight,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('سؤال جديد', style: TextStyle(fontWeight: FontWeight.w900)),
          onPressed: () => setState(_rollQuestion),
        ),
      ],
    );
  }

  Widget _buildPharmacyRefTab(FacultyThemeData t) {
    final cats = ((_pharmacy['cats'] as List?) ?? []).whereType<Map>().toList();
    final forms = ((_pharmacy['forms'] as List?) ?? []).map((e) => e.toString()).toList();
    final strengths = ((_pharmacy['strengths'] as List?) ?? []).map((e) => e.toString()).toList();
    final specs = ((_pharmacy['specs'] as List?) ?? []).map((e) => e.toString()).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _infoBlock(t, 'التصنيفات الدوائية الرئيسية (${cats.length})', Column(
          children: cats.map((c) => ListTile(
            dense: true,
            leading: Text((c['icon'] ?? '💊').toString(), style: const TextStyle(fontSize: 19)),
            title: Text((c['name'] ?? '').toString(), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: t.ink)),
          )).toList(),
        )),
        const SizedBox(height: 10),
        _chipBlock(t, 'الأشكال الصيدلانية (${forms.length})', forms),
        const SizedBox(height: 10),
        _chipBlock(t, 'العيارات القياسية (${strengths.length})', strengths),
        const SizedBox(height: 10),
        _chipBlock(t, 'المواصفات الدوائية (${specs.length})', specs),
      ],
    );
  }

  Widget _buildTasksGeneratorTab(FacultyThemeData t) {
    Widget taskCard(Map<String, dynamic> task, Color badgeColor) {
      final id = task['id'].toString();
      final done = _doneTasks.contains(id);
      return Container(
        margin: const EdgeInsets.only(bottom: 7),
        decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: done ? const Color(0xFF16A34A) : t.border)),
        child: CheckboxListTile(
          dense: true,
          value: done,
          activeColor: const Color(0xFF16A34A),
          title: Text(task['text'].toString(), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.ink, decoration: done ? TextDecoration.lineThrough : null)),
          secondary: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: badgeColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(8)),
            child: Text('+${task['xp']} XP', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: badgeColor)),
          ),
          onChanged: (v) => setState(() {
            if (v == true) {
              _doneTasks.add(id);
            } else {
              _doneTasks.remove(id);
            }
          }),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text('مهام اليوم المقترحة', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: t.primaryDark)),
        const SizedBox(height: 8),
        ..._generatedDaily.map((e) => taskCard(e, t.primary)),
        const SizedBox(height: 12),
        Text('التحديات الأسبوعية', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: t.primaryDark)),
        const SizedBox(height: 8),
        ..._generatedWeekly.map((e) => taskCard(e, const Color(0xFFD97706))),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: t.primaryDark,
            foregroundColor: t.accentLight,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: const Icon(Icons.autorenew_rounded),
          label: const Text('توليد قائمة مهام جديدة', style: TextStyle(fontWeight: FontWeight.w900)),
          onPressed: () => setState(() {
            _doneTasks.clear();
            _rollTasks();
          }),
        ),
      ],
    );
  }

  Widget _infoBlock(FacultyThemeData t, String title, Widget child) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: t.border)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.primaryDark)),
            const SizedBox(height: 6),
            child,
          ],
        ),
      );

  Widget _chipBlock(FacultyThemeData t, String title, List<String> items) => _infoBlock(
        t,
        title,
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: items.map((s) => Chip(
                label: Text(s, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: t.ink)),
                backgroundColor: t.canvas,
                side: BorderSide(color: t.border),
              )).toList(),
        ),
      );
}
