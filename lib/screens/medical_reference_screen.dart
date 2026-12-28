import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/faculty_theme.dart';
import '../services/app_store.dart';
import 'clinical_generators_screen.dart';
import 'medical_ai_screen.dart';

/// شاشة المراجع الطبية والسريرية الكبرى داخل التطبيق (تعمل بالكامل بدون إنترنت):
/// 1) الأدوية (513)        2) التحاليل (503)      3) الاختصارات (2,000)
/// 4) المصطلحات (889)     5) NANDA-I (85)         6) الحالات السريرية التفاعلية (20)
/// 7) المهارات التمريضية (300)  8) الإجراءات (5)     9) الدرر السريرية (12)
class MedicalReferenceScreen extends StatefulWidget {
  final AppStore store;
  final int initialTab;
  const MedicalReferenceScreen({super.key, required this.store, this.initialTab = 0});

  @override
  State<MedicalReferenceScreen> createState() => _MedicalReferenceScreenState();
}

class _MedicalReferenceScreenState extends State<MedicalReferenceScreen> {
  bool _loading = true;
  String _query = '';
  String _drugCat = 'all';
  String _labCat = 'all';

  List<Map<String, dynamic>> _drugCats = [];
  List<Map<String, dynamic>> _drugs = [];
  List<Map<String, dynamic>> _labCats = [];
  List<List<dynamic>> _labs = [];
  List<List<dynamic>> _abbrs = [];
  List<List<dynamic>> _glossary = [];
  List<dynamic> _dxData = [];
  List<Map<String, dynamic>> _clinicalCases = [];
  List<Map<String, dynamic>> _skillCats = [];
  String _skillCat = 'all';
  final Set<String> _checkedSkills = {};
  List<dynamic> _procedures = [];
  List<dynamic> _pearls = [];

  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    Future<dynamic> loadJson(String name) async {
      final raw = await rootBundle.loadString('assets/data/$name');
      return jsonDecode(raw);
    }

    try {
      final results = await Future.wait([
        loadJson('drug_cats.json'),
        loadJson('drugs.json'),
        loadJson('lab_cats.json'),
        loadJson('lab_items.json'),
        loadJson('abbr.json'),
        loadJson('glossary.json'),
        loadJson('dx_data.json'),
        loadJson('clinical_cases.json'),
        loadJson('skills.json'),
        loadJson('procedures.json'),
        loadJson('pearls.json'),
      ]);
      if (!mounted) return;
      setState(() {
        _drugCats = (results[0] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _drugs = (results[1] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _labCats = (results[2] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _labs = (results[3] as List).whereType<List>().toList();
        _abbrs = (results[4] as List).whereType<List>().toList();
        _glossary = (results[5] as List).whereType<List>().toList();
        _dxData = (results[6] as List);
        _clinicalCases = (results[7] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _skillCats = (results[8] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _procedures = (results[9] as List);
        _pearls = (results[10] as List);
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = FacultyThemeData.forFaculty(widget.store.selectedFaculty, dark: widget.store.darkMode);
    return DefaultTabController(
      length: 9,
      initialIndex: widget.initialTab.clamp(0, 8),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: t.canvas,
          appBar: AppBar(
            backgroundColor: t.primaryDark,
            foregroundColor: t.accentLight,
            title: const Text('المراجع الطبية والسريرية الكبرى', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
            actions: [
              IconButton(
                tooltip: 'المساعد الطبي الذكي',
                icon: const Icon(Icons.psychology_rounded),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalAiScreen(store: widget.store))),
              ),
              IconButton(
                tooltip: 'المولّدات التفاعلية ومرجع الصيدلة',
                icon: const Icon(Icons.auto_awesome_rounded),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ClinicalGeneratorsScreen(store: widget.store))),
              ),
            ],
            bottom: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: t.accentLight,
              labelColor: t.accentLight,
              unselectedLabelColor: Colors.white70,
              labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
              tabs: [
                Tab(text: 'الأدوية (${_drugs.isEmpty ? 513 : _drugs.length})'),
                Tab(text: 'التحاليل (${_labs.isEmpty ? 503 : _labs.length})'),
                Tab(text: 'الاختصارات (${_abbrs.isEmpty ? 2000 : _abbrs.length})'),
                Tab(text: 'المصطلحات (${_glossary.isEmpty ? 889 : _glossary.length})'),
                Tab(text: 'NANDA-I (${_dxData.isEmpty ? 85 : _dxData.length})'),
                Tab(text: 'الحالات (${_clinicalCases.isEmpty ? 20 : _clinicalCases.length})'),
                const Tab(text: 'المهارات (300)'),
                Tab(text: 'الإجراءات (${_procedures.isEmpty ? 5 : _procedures.length})'),
                Tab(text: 'الدرر (${_pearls.isEmpty ? 12 : _pearls.length})'),
              ],
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'ابحث بالعربي أو الإنجليزي...',
                    prefixIcon: Icon(Icons.search_rounded, color: t.primary),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: t.card,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: t.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: t.border)),
                  ),
                ),
              ),
              Expanded(
                child: _loading
                    ? Center(child: CircularProgressIndicator(color: t.primary))
                    : TabBarView(
                        children: [
                          _buildDrugsTab(t),
                          _buildLabsTab(t),
                          _buildAbbrsTab(t),
                          _buildGlossaryTab(t),
                          _buildGenericListTab(t, _dxData, 'تشخيص NANDA-I'),
                          _buildClinicalCasesTab(t),
                          _buildSkillsTab(t),
                          _buildGenericListTab(t, _procedures, 'إجراء سريري'),
                          _buildGenericListTab(t, _pearls, 'درّة سريرية'),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrugsTab(FacultyThemeData t) {
    final filtered = _drugs.where((d) {
      if (_drugCat != 'all' && d['cat'] != _drugCat) return false;
      if (_query.isEmpty) return true;
      return '${d['ar'] ?? ''} ${d['en'] ?? ''} ${d['cls'] ?? ''} ${d['use'] ?? ''}'.toLowerCase().contains(_query);
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _catChip(t, 'الكل (${_drugs.length})', _drugCat == 'all', () => setState(() => _drugCat = 'all')),
              ..._drugCats.map((c) {
                final id = (c['id'] ?? '').toString();
                return _catChip(t, '${c['icon'] ?? ''} ${c['name'] ?? id}', _drugCat == id, () => setState(() => _drugCat = id));
              }),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
            itemCount: filtered.length,
            itemBuilder: (_, i) {
              final d = filtered[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: t.border)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${d['ar'] ?? ''} (${d['en'] ?? ''})', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink)),
                    if ((d['cls'] ?? '').toString().isNotEmpty)
                      Text(d['cls'].toString(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: t.primary)),
                    if ((d['use'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('الاستطباب: ${d['use']}', style: TextStyle(fontSize: 12, color: t.ink, height: 1.4)),
                    ],
                    if ((d['dose'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text('الجرعة: ${d['dose']}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: t.accent)),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLabsTab(FacultyThemeData t) {
    final filtered = _labs.where((row) {
      if (row.length < 4) return false;
      if (_labCat != 'all' && row[0].toString() != _labCat) return false;
      if (_query.isEmpty) return true;
      return row.join(' ').toLowerCase().contains(_query);
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _catChip(t, 'الكل (${_labs.length})', _labCat == 'all', () => setState(() => _labCat = 'all')),
              ..._labCats.map((c) {
                final id = (c['id'] ?? '').toString();
                return _catChip(t, '${c['icon'] ?? ''} ${c['name'] ?? id}', _labCat == id, () => setState(() => _labCat = id));
              }),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
            itemCount: filtered.length,
            itemBuilder: (_, i) {
              final r = filtered[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: t.border)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r[2]} — ${r[1]}', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink)),
                    const SizedBox(height: 4),
                    Text('القيمة الطبيعية: ${r[3]}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: t.primaryDark)),
                    if (r.length > 4) Text(r[4].toString(), style: TextStyle(fontSize: 11.5, color: t.muted, height: 1.4)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAbbrsTab(FacultyThemeData t) {
    final filtered = _abbrs.where((r) => _query.isEmpty || r.join(' ').toLowerCase().contains(_query)).toList();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
      itemCount: filtered.length,
      itemBuilder: (_, i) {
        final r = filtered[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 7),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: t.border)),
          child: Row(
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 58),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: t.primaryDark, borderRadius: BorderRadius.circular(10)),
                child: Text(r[0].toString(), style: TextStyle(color: t.accentLight, fontWeight: FontWeight.w900, fontSize: 12)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.length > 2 ? r[2].toString() : '', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: t.ink)),
                    Text(r.length > 1 ? r[1].toString() : '', style: TextStyle(fontSize: 11, color: t.muted)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGlossaryTab(FacultyThemeData t) {
    final filtered = _glossary.where((r) => _query.isEmpty || r.join(' ').toLowerCase().contains(_query)).toList();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
      itemCount: filtered.length,
      itemBuilder: (_, i) {
        final r = filtered[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 7),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: t.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r[0].toString(), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: t.primaryDark)),
              const SizedBox(height: 2),
              Text(r.length > 1 ? r[1].toString() : '', style: TextStyle(fontSize: 12.5, color: t.ink, height: 1.4)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildClinicalCasesTab(FacultyThemeData t) {
    final filtered = _clinicalCases.where((c) {
      if (_query.isEmpty) return true;
      return jsonEncode(c).toLowerCase().contains(_query);
    }).toList();
    if (filtered.isEmpty) {
      return Center(child: Text('لا توجد حالات مطابقة للبحث', style: TextStyle(color: t.muted, fontWeight: FontWeight.w700)));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
      itemCount: filtered.length,
      itemBuilder: (_, i) {
        final c = filtered[i];
        final title = (c['title'] ?? 'حالة سريرية').toString();
        final patient = (c['patient'] ?? '').toString();
        final vitals = (c['vitals'] ?? '').toString();
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showCaseModal(t, c),
          child: Container(
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: t.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: t.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                      child: Text('حالة #${i + 1}', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: t.primaryDark)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink))),
                    Icon(Icons.touch_app_rounded, size: 17, color: t.primary),
                  ],
                ),
                if (patient.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(patient, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.muted)),
                ],
                if (vitals.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: t.canvas, borderRadius: BorderRadius.circular(10), border: Border.all(color: t.border)),
                    child: Text(vitals, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: t.primaryDark)),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showCaseModal(FacultyThemeData t, Map<String, dynamic> c) {
    final title = (c['title'] ?? 'حالة سريرية').toString();
    final patient = (c['patient'] ?? '').toString();
    final vitals = (c['vitals'] ?? '').toString();
    final desc = (c['desc'] ?? '').toString();
    final opts = (c['opts'] is List) ? (c['opts'] as List).map((e) => e.toString()).toList() : <String>[];
    final ans = (c['ans'] is int) ? (c['ans'] as int) : 0;
    final why = (c['why'] ?? '').toString();
    int? picked;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Directionality(
          textDirection: TextDirection.rtl,
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.78,
            maxChildSize: 0.94,
            minChildSize: 0.5,
            builder: (_, scrollCtrl) => SingleChildScrollView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(width: 44, height: 4, decoration: BoxDecoration(color: t.border, borderRadius: BorderRadius.circular(9)))),
                  const SizedBox(height: 14),
                  Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: t.primaryDark)),
                  if (patient.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(patient, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: t.muted)),
                  ],
                  if (vitals.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: t.canvas, borderRadius: BorderRadius.circular(12), border: Border.all(color: t.border)),
                      child: Text('العلامات الحيوية: $vitals', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: t.primaryDark)),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(desc, style: TextStyle(fontSize: 13.5, color: t.ink, height: 1.55, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 14),
                  Text('ما هو التصرف السريري الأول والأصوب؟', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: t.ink)),
                  const SizedBox(height: 8),
                  ...List.generate(opts.length, (idx) {
                    final isSelected = picked == idx;
                    final isCorrect = idx == ans;
                    Color bg = t.canvas;
                    Color borderCol = t.border;
                    if (picked != null) {
                      if (isCorrect) {
                        bg = const Color(0xFFDCFCE7);
                        borderCol = const Color(0xFF16A34A);
                      } else if (isSelected) {
                        bg = const Color(0xFFFEE2E2);
                        borderCol = const Color(0xFFDC2626);
                      }
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: picked == null ? () => setModalState(() => picked = idx) : null,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(13), border: Border.all(color: borderCol, width: 1.3)),
                          child: Row(
                            children: [
                              Expanded(child: Text(opts[idx], style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.ink))),
                              if (picked != null && isCorrect) const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 19),
                              if (picked != null && isSelected && !isCorrect) const Icon(Icons.cancel_rounded, color: Color(0xFFDC2626), size: 19),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  if (picked != null && why.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: picked == ans ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: picked == ans ? const Color(0xFF10B981) : const Color(0xFFF59E0B)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(picked == ans ? 'إجابة صحيحة! أحسنت 👏' : 'التفسير السريري الصحيح:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: picked == ans ? const Color(0xFF047857) : const Color(0xFFB45309))),
                          const SizedBox(height: 4),
                          Text(why, style: TextStyle(fontSize: 12.5, color: t.ink, height: 1.45)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('إغلاق الحالة', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkillsTab(FacultyThemeData t) {
    final cats = _skillCats;
    final flat = <Map<String, String>>[];
    for (final cat in cats) {
      final cid = (cat['id'] ?? '').toString();
      if (_skillCat != 'all' && cid != _skillCat) continue;
      final cname = (cat['name'] ?? '').toString();
      final icon = (cat['icon'] ?? '🩺').toString();
      final items = (cat['items'] is List) ? (cat['items'] as List) : [];
      for (final item in items) {
        final s = item.toString();
        if (_query.isEmpty || s.toLowerCase().contains(_query) || cname.toLowerCase().contains(_query)) {
          flat.add({'id': '$cid::$s', 'cat': '$icon $cname', 'text': s});
        }
      }
    }
    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            children: [
              _catChip(t, 'الكل (${cats.fold<int>(0, (a, b) => a + ((b['items'] as List?)?.length ?? 0))})', _skillCat == 'all', () => setState(() => _skillCat = 'all')),
              ...cats.map((c) {
                final cid = (c['id'] ?? '').toString();
                final label = '${c['icon'] ?? ''} ${c['name'] ?? ''} (${(c['items'] as List?)?.length ?? 0})';
                return _catChip(t, label, _skillCat == cid, () => setState(() => _skillCat = cid));
              }),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
            itemCount: flat.length,
            itemBuilder: (_, i) {
              final item = flat[i];
              final key = item['id']!;
              final done = _checkedSkills.contains(key);
              return Container(
                margin: const EdgeInsets.only(bottom: 7),
                decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: done ? const Color(0xFF16A34A) : t.border)),
                child: CheckboxListTile(
                  dense: true,
                  value: done,
                  activeColor: const Color(0xFF16A34A),
                  title: Text(item['text']!, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.ink, decoration: done ? TextDecoration.lineThrough : null)),
                  subtitle: Text(item['cat']!, style: TextStyle(fontSize: 10.5, color: t.muted)),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      _checkedSkills.add(key);
                    } else {
                      _checkedSkills.remove(key);
                    }
                  }),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildGenericListTab(FacultyThemeData t, List<dynamic> items, String fallbackTitle) {
    final filtered = items.where((item) => _query.isEmpty || jsonEncode(item).toLowerCase().contains(_query)).toList();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
      itemCount: filtered.length,
      itemBuilder: (_, i) {
        final item = filtered[i];
        String title = fallbackTitle;
        final details = <String>[];
        if (item is Map) {
          title = (item['title'] ?? item['name'] ?? item['ar'] ?? item['dx'] ?? item['en'] ?? fallbackTitle).toString();
          item.forEach((k, v) {
            final sv = v is List ? v.join(' • ') : v.toString();
            if (sv.trim().isNotEmpty && sv != title) {
              details.add(sv);
            }
          });
        } else if (item is List) {
          title = item.isNotEmpty ? item[0].toString() : fallbackTitle;
          for (int j = 1; j < item.length; j++) {
            details.add(item[j].toString());
          }
        } else {
          title = item.toString();
        }
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: details.isEmpty ? null : () => _showDetailModal(t, title, details),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: t.border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink)),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  ...details.take(4).map((d) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(d, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: t.muted, height: 1.4)),
                      )),
                  if (details.length > 4)
                    Text('اضغط لعرض التفاصيل الكاملة...', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: t.primary)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDetailModal(FacultyThemeData t, String title, List<String> details) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.92,
          builder: (_, scrollCtrl) => SingleChildScrollView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 44, height: 4, decoration: BoxDecoration(color: t.border, borderRadius: BorderRadius.circular(9)))),
                const SizedBox(height: 14),
                Text(title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: t.primaryDark)),
                const SizedBox(height: 10),
                ...details.map((d) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(color: t.canvas, borderRadius: BorderRadius.circular(12), border: Border.all(color: t.border)),
                      child: Text(d, style: TextStyle(fontSize: 12.5, color: t.ink, height: 1.5)),
                    )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _catChip(FacultyThemeData t, String label, bool active, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(left: 6, top: 4, bottom: 4),
        child: ChoiceChip(
          selected: active,
          selectedColor: t.primaryDark,
          backgroundColor: t.card,
          side: BorderSide(color: active ? t.accent : t.border),
          label: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: active ? t.accentLight : t.ink)),
          onSelected: (_) => onTap(),
        ),
      );
}
