import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/faculty_theme.dart';
import '../services/app_store.dart';

/// نموذج مسمّى تشريحي واحد (عربي + إنجليزي + وظيفة/ملاحظة امتحانية)
class AnatomyLabel {
  final String ar;
  final String en;
  final String note;
  const AnatomyLabel({
    required this.ar,
    required this.en,
    this.note = '',
  });

  factory AnatomyLabel.fromMap(Map<String, dynamic> m) => AnatomyLabel(
        ar: (m['ar'] ?? '').toString().trim(),
        en: (m['en'] ?? '').toString().trim(),
        note: (m['note'] ?? '').toString().trim(),
      );
}

/// نموذج لوحة تشريحية كاملة ضمن الأطلس
class AnatomyPlate {
  final String id;
  final String system;
  final String titleAr;
  final String titleEn;
  final String summary;
  final String clinicalNote;
  final String sourceLabel;
  final String sourceUrl;
  final String imageUrl;
  final List<AnatomyLabel> labels;
  final bool isRemote;

  const AnatomyPlate({
    required this.id,
    required this.system,
    required this.titleAr,
    required this.titleEn,
    required this.summary,
    required this.clinicalNote,
    required this.sourceLabel,
    required this.sourceUrl,
    this.imageUrl = '',
    required this.labels,
    this.isRemote = false,
  });

  factory AnatomyPlate.fromFirestore(String docId, Map<String, dynamic> m) {
    final rawLabels = m['labels'];
    final parsed = <AnatomyLabel>[];
    if (rawLabels is List) {
      for (final item in rawLabels) {
        if (item is Map) {
          final l = AnatomyLabel.fromMap(Map<String, dynamic>.from(item));
          if (l.ar.isNotEmpty || l.en.isNotEmpty) parsed.add(l);
        }
      }
    }
    return AnatomyPlate(
      id: docId,
      system: (m['system'] ?? 'عام').toString().trim(),
      titleAr: (m['titleAr'] ?? m['title'] ?? 'لوحة تشريحية').toString().trim(),
      titleEn: (m['titleEn'] ?? '').toString().trim(),
      summary: (m['summary'] ?? '').toString().trim(),
      clinicalNote: (m['clinicalNote'] ?? '').toString().trim(),
      sourceLabel: (m['sourceLabel'] ?? 'مرجع طبي مفتوح').toString().trim(),
      sourceUrl: (m['sourceUrl'] ?? '').toString().trim(),
      imageUrl: (m['imageUrl'] ?? '').toString().trim(),
      labels: parsed,
      isRemote: true,
    );
  }
}

/// قسم الأطلس والرسوم التشريحية التفاعلي
class AnatomicalAtlasScreen extends StatefulWidget {
  final AppStore store;
  const AnatomicalAtlasScreen({super.key, required this.store});

  @override
  State<AnatomicalAtlasScreen> createState() => _AnatomicalAtlasScreenState();
}

class _AnatomicalAtlasScreenState extends State<AnatomicalAtlasScreen> {
  static const List<String> _systems = [
    'الكل',
    'العظمي',
    'العضلي',
    'القلبي الوعائي',
    'التنفسي',
    'الهضمي',
    'العصبي',
    'البولي',
    'الغدد الصماء',
    'الأسنان والفم',
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedSystem = 'الكل';
  String _query = '';
  List<AnatomyPlate> _remotePlates = const [];
  bool _loadingRemote = false;

  @override
  void initState() {
    super.initState();
    _fetchRemotePlates();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchRemotePlates() async {
    if (!mounted) return;
    setState(() => _loadingRemote = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('anatomy_atlas')
          .limit(350)
          .get()
          .timeout(const Duration(seconds: 8));
      final list = <AnatomyPlate>[];
      for (final d in snap.docs) {
        final data = d.data();
        if (data['hidden'] == true) continue;
        list.add(AnatomyPlate.fromFirestore(d.id, data));
      }
      if (!mounted) return;
      setState(() {
        _remotePlates = list;
        _loadingRemote = false;
      });
    } catch (_) {
      // يفشل بصمت عند عدم توفر الإنترنت أو عدم وجود المجموعة بعد
      if (!mounted) return;
      setState(() => _loadingRemote = false);
    }
  }

  List<AnatomyPlate> get _allPlates => [..._builtInPlates, ..._remotePlates];

  List<AnatomyPlate> get _filteredPlates {
    final q = _query.trim().toLowerCase();
    return _allPlates.where((p) {
      if (_selectedSystem != 'الكل' && p.system != _selectedSystem) return false;
      if (q.isEmpty) return true;
      if (p.titleAr.toLowerCase().contains(q)) return true;
      if (p.titleEn.toLowerCase().contains(q)) return true;
      if (p.system.toLowerCase().contains(q)) return true;
      if (p.summary.toLowerCase().contains(q)) return true;
      for (final l in p.labels) {
        if (l.ar.toLowerCase().contains(q) ||
            l.en.toLowerCase().contains(q) ||
            l.note.toLowerCase().contains(q)) {
          return true;
        }
      }
      return false;
    }).toList();
  }

  IconData _iconForSystem(String system) {
    switch (system) {
      case 'العظمي':
        return Icons.accessibility_new_rounded;
      case 'العضلي':
        return Icons.fitness_center_rounded;
      case 'القلبي الوعائي':
        return Icons.favorite_rounded;
      case 'التنفسي':
        return Icons.air_rounded;
      case 'الهضمي':
        return Icons.restaurant_rounded;
      case 'العصبي':
        return Icons.psychology_rounded;
      case 'البولي':
        return Icons.water_drop_rounded;
      case 'الغدد الصماء':
        return Icons.hub_rounded;
      case 'الأسنان والفم':
        return Icons.medical_services_rounded;
      default:
        return Icons.biotech_rounded;
    }
  }

  Color _colorForSystem(String system) {
    switch (system) {
      case 'العظمي':
        return const Color(0xFF475569);
      case 'العضلي':
        return const Color(0xFFBE123C);
      case 'القلبي الوعائي':
        return const Color(0xFFDC2626);
      case 'التنفسي':
        return const Color(0xFF0284C7);
      case 'الهضمي':
        return const Color(0xFFD97706);
      case 'العصبي':
        return const Color(0xFF6D28D9);
      case 'البولي':
        return const Color(0xFF0D9488);
      case 'الغدد الصماء':
        return const Color(0xFF0F766E);
      case 'الأسنان والفم':
        return const Color(0xFF2563EB);
      default:
        return const Color(0xFF047857);
    }
  }

  Future<void> _openUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (ok) return;
    } catch (_) {}
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      if (ok) return;
    } catch (_) {}
    try {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر فتح الرابط الخارجي — تأكد من وجود متصفح واتصال بالإنترنت.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = FacultyThemeData.forFaculty(widget.store.selectedFaculty, dark: widget.store.darkMode);
    final items = _filteredPlates;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: t.canvas,
        appBar: AppBar(
          backgroundColor: t.primaryDark,
          foregroundColor: t.accentLight,
          title: const Text(
            'الأطلس والرسوم التشريحية',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث اللوحات السحابية',
              icon: _loadingRemote
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: t.accentLight),
                    )
                  : const Icon(Icons.cloud_sync_rounded),
              onPressed: _loadingRemote ? null : _fetchRemotePlates,
            ),
          ],
        ),
        body: Column(
          children: [
            // شريط الترويسة + البحث + الفلاتر
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              decoration: BoxDecoration(
                color: t.card,
                border: Border(bottom: BorderSide(color: t.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // بطاقة تعريف مختصرة
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [t.primaryDark, t.primary]),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.layers_rounded, color: t.accentLight, size: 22),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_allPlates.length} لوحة تشريحية • 9 أجهزة رئيسية',
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _remotePlates.isEmpty
                                    ? 'مسميات عربية/إنجليزية دقيقة + قابل للتوسعة سحابياً إلى 300+ لوحة.'
                                    : 'تمت مزامنة ${_remotePlates.length} لوحة إضافية من السحابة.',
                                style: const TextStyle(color: Colors.white70, fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // البحث الفوري
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: TextStyle(color: t.ink, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'ابحث باسم العضو أو اللوحة (عربي أو إنجليزي)...',
                      hintStyle: TextStyle(color: t.muted, fontSize: 12),
                      prefixIcon: Icon(Icons.search_rounded, color: t.primary, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: Icon(Icons.close_rounded, color: t.muted, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            ),
                      filled: true,
                      fillColor: t.canvas,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: t.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: t.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: t.primary, width: 1.4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // فلاتر الأجهزة
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _systems.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (_, i) {
                        final sys = _systems[i];
                        final selected = sys == _selectedSystem;
                        return ChoiceChip(
                          label: Text(
                            sys,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: selected ? Colors.white : t.ink,
                            ),
                          ),
                          selected: selected,
                          selectedColor: t.primaryDark,
                          backgroundColor: t.canvas,
                          side: BorderSide(color: selected ? t.primaryDark : t.border),
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => setState(() => _selectedSystem = sys),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // قائمة اللوحات
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.search_off_rounded, size: 42, color: t.muted),
                            const SizedBox(height: 8),
                            Text(
                              'لم يتم العثور على لوحات مطابقة لبحثك.',
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: t.ink),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'جرّب البحث بمصطلح أبسط أو اختر «الكل».',
                              style: TextStyle(fontSize: 11.5, color: t.muted),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
                      itemCount: items.length,
                      itemBuilder: (_, i) => _plateCard(items[i], t),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _plateCard(AnatomyPlate plate, FacultyThemeData t) {
    final sysColor = _colorForSystem(plate.system);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => _AnatomyPlateDetailScreen(
                plate: plate,
                theme: t,
                sysColor: sysColor,
                sysIcon: _iconForSystem(plate.system),
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: sysColor.withOpacity(0.13),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: sysColor.withOpacity(0.35)),
                  ),
                  child: Icon(_iconForSystem(plate.system), color: sysColor, size: 25),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: sysColor.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              plate.system,
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: sysColor),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${plate.labels.length} مسمّى تشريحي',
                            style: TextStyle(fontSize: 10, color: t.muted, fontWeight: FontWeight.w700),
                          ),
                          if (plate.isRemote) ...[
                            const Spacer(),
                            Icon(Icons.cloud_done_rounded, size: 14, color: t.primary),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        plate.titleAr,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink),
                      ),
                      if (plate.titleEn.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          plate.titleEn,
                          style: TextStyle(fontSize: 11, color: t.muted, fontWeight: FontWeight.w600),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        plate.summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.2, color: t.muted, height: 1.35),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.arrow_back_ios_new_rounded, size: 15, color: t.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// شاشة تفاصيل اللوحة التشريحية مع المسميات العربية/الإنجليزية والتكبير
class _AnatomyPlateDetailScreen extends StatelessWidget {
  final AnatomyPlate plate;
  final FacultyThemeData theme;
  final Color sysColor;
  final IconData sysIcon;

  const _AnatomyPlateDetailScreen({
    required this.plate,
    required this.theme,
    required this.sysColor,
    required this.sysIcon,
  });

  Future<void> _openUrl(BuildContext context, String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (ok) return;
    } catch (_) {}
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      if (ok) return;
    } catch (_) {}
    try {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر فتح الرابط الخارجي — تأكد من وجود متصفح واتصال بالإنترنت.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = theme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: t.canvas,
        appBar: AppBar(
          backgroundColor: t.primaryDark,
          foregroundColor: t.accentLight,
          title: Text(
            plate.titleAr,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
          children: [
            // بطاقة معاينة الصورة (إن توفر رابط مباشر قابل للعرض مع تكبير باللمس)
            if (plate.imageUrl.isNotEmpty) ...[
              Container(
                decoration: BoxDecoration(
                  color: t.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: t.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Container(
                      height: 270,
                      width: double.infinity,
                      color: Colors.white,
                      child: InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 4.0,
                        child: Image.network(
                          plate.imageUrl,
                          headers: const {'User-Agent': 'MaktabatiApp/8.1.0 (https://t.me/librarynurs)'},
                          fit: BoxFit.contain,
                          loadingBuilder: (ctx, child, prog) {
                            if (prog == null) return child;
                            return Center(
                              child: CircularProgressIndicator(color: sysColor),
                            );
                          },
                          errorBuilder: (ctx, err, stack) => Container(
                            color: sysColor.withOpacity(0.08),
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.wifi_off_rounded, size: 36, color: sysColor),
                                const SizedBox(height: 8),
                                Text(
                                  'لم تُحمَّل الصورة حالياً (تحقق من الاتصال).',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: t.ink),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'يمكنك فتح اللوحة الأصلية مباشرة أو مراجعة المسميات بالأسفل.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 11, color: t.muted),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      color: sysColor.withOpacity(0.08),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Text(
                        'اضغط بإصبعين للتكبير والتصغير حتى 4×',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: sysColor),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // بطاقة معلومات اللوحة + زر فتح المصدر الأصلي
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: t.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: sysColor.withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: sysColor.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(sysIcon, color: sysColor, size: 24),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plate.titleAr,
                              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: t.ink),
                            ),
                            if (plate.titleEn.isNotEmpty)
                              Text(
                                plate.titleEn,
                                style: TextStyle(fontSize: 11.5, color: t.muted, fontWeight: FontWeight.w600),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    plate.summary,
                    style: TextStyle(fontSize: 12.2, color: t.ink, height: 1.45),
                  ),
                  if (plate.sourceUrl.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: sysColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: Text(
                          'فتح اللوحة الأصلية بدقة عالية (${plate.sourceLabel})',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                        ),
                        onPressed: () => _openUrl(context, plate.sourceUrl),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            if (plate.clinicalNote.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7).withOpacity(t.dark ? 0.16 : 0.9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.55)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_rounded, color: Color(0xFFD97706), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ملاحظة سريرية وامتحانية',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: t.ink),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            plate.clinicalNote,
                            style: TextStyle(fontSize: 11.5, color: t.ink, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.label_important_rounded, size: 18, color: sysColor),
                const SizedBox(width: 6),
                Text(
                  'المسميات التشريحية المعتمدة (${plate.labels.length})',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // جدول المسميات العربية والإنجليزية
            Container(
              decoration: BoxDecoration(
                color: t.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: t.border),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: plate.labels.length,
                separatorBuilder: (_, __) => Divider(height: 1, color: t.border),
                itemBuilder: (_, i) {
                  final l = plate.labels[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: sysColor.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: sysColor),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      l.ar,
                                      style: TextStyle(fontSize: 12.8, fontWeight: FontWeight.w900, color: t.ink),
                                    ),
                                  ),
                                  if (l.en.isNotEmpty)
                                    Text(
                                      l.en,
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w700, color: sysColor),
                                    ),
                                ],
                              ),
                              if (l.note.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  l.note,
                                  style: TextStyle(fontSize: 11, color: t.muted, height: 1.35),
                                ),
                              ],
                            ],
                          ),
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

/// الأطلس التأسيسي المدمج — 9 أجهزة رئيسية بمراجع Wikimedia Commons / OpenStax موثّقة
const List<AnatomyPlate> _builtInPlates = [
  // 1. الجهاز العظمي
  AnatomyPlate(
    id: 'skel_front',
    system: 'العظمي',
    titleAr: 'الهيكل العظمي البشري — المنظر الأمامي',
    titleEn: 'Human Skeleton — Anterior View',
    summary: 'التوزيع الكامل لعظام الهيكل المحوري والطرفي في الوضعية التشريحية القياسية.',
    clinicalNote: 'يبلغ عدد عظام الإنسان البالغ 206 عظمة: 80 عظمة في الهيكل المحوري و126 في الهيكل الطرفي.',
    sourceLabel: 'Wikimedia Commons',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Human_skeleton_front_en.svg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Human_skeleton_front_en.svg?width=960',
    labels: [
      AnatomyLabel(ar: 'الجمجمة', en: 'Skull', note: 'تحمي الدماغ وتتكوّن من عظام القحف والوجه.'),
      AnatomyLabel(ar: 'الترقوة', en: 'Clavicle', note: 'تربط عظم القص بلوح الكتف وهي أكثر العظام عرضة للكسر.'),
      AnatomyLabel(ar: 'القص', en: 'Sternum', note: 'عظم مسطّح في منتصف الصدر يتكوّن من المقبض والجسم والناتئ الرهابي.'),
      AnatomyLabel(ar: 'الأضلاع', en: 'Ribs', note: '12 زوجاً تحمي القلب والرئتين.'),
      AnatomyLabel(ar: 'عظم العضد', en: 'Humerus', note: 'العظم الطويل للذراع بين الكتف والمرفق.'),
      AnatomyLabel(ar: 'الكعبرة والزند', en: 'Radius & Ulna', note: 'الكعبرة في الجهة الوحشية (الإبهام) والزند في الأنسية.'),
      AnatomyLabel(ar: 'الحوض', en: 'Pelvis', note: 'يتكوّن من الحرقفة والإسك والعانة.'),
      AnatomyLabel(ar: 'عظم الفخذ', en: 'Femur', note: 'أطول وأقوى عظم في جسم الإنسان.'),
      AnatomyLabel(ar: 'الرضفة', en: 'Patella', note: 'عظم سمسمي يحمي مفصل الركبة.'),
      AnatomyLabel(ar: 'الظنبوب والشظية', en: 'Tibia & Fibula', note: 'الظنبوب يحمل وزن الجسم والشظية في الجهة الوحشية.'),
    ],
  ),
  AnatomyPlate(
    id: 'skel_back',
    system: 'العظمي',
    titleAr: 'الهيكل العظمي البشري — المنظر الخلفي',
    titleEn: 'Human Skeleton — Posterior View',
    summary: 'العمود الفقري ولوحا الكتف والحوض من الجهة الظهرية.',
    clinicalNote: 'يتكوّن العمود الفقري من 33 فقرة: 7 رقبية، 12 صدرية، 5 قطنية، 5 عجزية ملتحمة، و4 عصعصية.',
    sourceLabel: 'Wikimedia Commons',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Human_skeleton_back_en.svg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Human_skeleton_back_en.svg?width=960',
    labels: [
      AnatomyLabel(ar: 'الفقرات الرقبية', en: 'Cervical vertebrae', note: 'C1–C7؛ الأولى الأطلس والثانية المحور.'),
      AnatomyLabel(ar: 'لوح الكتف', en: 'Scapula', note: 'عظم مثلّث يحمل الحفرة الحقانية لمفصل الكتف.'),
      AnatomyLabel(ar: 'الفقرات الصدرية', en: 'Thoracic vertebrae', note: 'T1–T12 تتمفصل مع الأضلاع.'),
      AnatomyLabel(ar: 'الفقرات القطنية', en: 'Lumbar vertebrae', note: 'L1–L5 الأكبر والأكثر تحمّلاً للوزن.'),
      AnatomyLabel(ar: 'العجز', en: 'Sacrum', note: 'خمس فقرات ملتحمة تشكّل الجدار الخلفي للحوض.'),
      AnatomyLabel(ar: 'العصعص', en: 'Coccyx', note: 'نهاية العمود الفقري.'),
    ],
  ),

  // 2. الجهاز العضلي
  AnatomyPlate(
    id: 'musc_ant',
    system: 'العضلي',
    titleAr: 'الجهاز العضلي البشري — المنظر الأمامي',
    titleEn: 'Human Muscular System — Anterior View',
    summary: 'العضلات الهيكلية السطحية الرئيسية في الجذع والأطراف العلوية والسفلية.',
    clinicalNote: 'العضلة الدالية (Deltoid) والمستقيمة الوحشية للفخذ (Vastus lateralis) من أشهر مواقع الحقن العضلي.',
    sourceLabel: 'Wikimedia Commons',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Muscles_anterior_labeled.png',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Muscles_anterior_labeled.png?width=960',
    labels: [
      AnatomyLabel(ar: 'العضلة القصية الترقوية الخشائية', en: 'Sternocleidomastoid', note: 'تدير الرأس وتثني العنق.'),
      AnatomyLabel(ar: 'العضلة الدالية', en: 'Deltoid', note: 'تبعّد الذراع وتغطي مفصل الكتف.'),
      AnatomyLabel(ar: 'العضلة الصدرية الكبيرة', en: 'Pectoralis major', note: 'تقرّب الذراع وتديره نحو الداخل.'),
      AnatomyLabel(ar: 'ذات الرأسين العضدية', en: 'Biceps brachii', note: 'تثني المرفق وتبسط الساعد للخارج.'),
      AnatomyLabel(ar: 'المستقيمة البطنية', en: 'Rectus abdominis', note: 'تثني الجذع وتحمي أحشاء البطن.'),
      AnatomyLabel(ar: 'المائلة الخارجية', en: 'External oblique', note: 'تساعد في تدوير الجذع وثنيه جانبياً.'),
      AnatomyLabel(ar: 'رباعية الرؤوس الفخذية', en: 'Quadriceps femoris', note: 'أربع عضلات تبسط مفصل الركبة.'),
      AnatomyLabel(ar: 'الساقية الأمامية', en: 'Tibialis anterior', note: 'ترفع القدم للأعلى (العطف الظهري).'),
    ],
  ),
  AnatomyPlate(
    id: 'musc_bougle',
    system: 'العضلي',
    titleAr: 'الأطلس الكلاسيكي للعضلات السطحية',
    titleEn: 'Classical Superficial Muscular Atlas',
    summary: 'لوحة تشريحية تفصيلية لمجاميع العضلات والأوتار من الأمام.',
    clinicalNote: 'يساعد تتبع اتجاه الألياف العضلية على فهم ميكانيكية كل حركة وإصابات الشد والتمزق.',
    sourceLabel: 'Wikimedia Commons',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Bougle,_Human_muscular_system,_anterior-ca.svg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Bougle,_Human_muscular_system,_anterior-ca.svg?width=960',
    labels: [
      AnatomyLabel(ar: 'العضلة شبه المنحرفة', en: 'Trapezius', note: 'ترفع الكتفين وتثبّت لوح الكتف.'),
      AnatomyLabel(ar: 'العضلة الخياطية', en: 'Sartorius', note: 'أطول عضلة في جسم الإنسان.'),
      AnatomyLabel(ar: 'العضلة الألوية المتوسطة', en: 'Gluteus medius', note: 'تبعّد الفخذ وتثبّت الحوض أثناء المشي.'),
      AnatomyLabel(ar: 'وتر العرقوب (أخيل)', en: 'Achilles tendon', note: 'أقوى وتر في الجسم ويربط الساق بالعقب.'),
    ],
  ),

  // 3. الجهاز القلبي الوعائي
  AnatomyPlate(
    id: 'cardio_int',
    system: 'القلبي الوعائي',
    titleAr: 'التشريح الداخلي للقلب والصمامات',
    titleEn: 'Internal Anatomy of the Heart',
    summary: 'الحجرات الأربع والصمامات والأوعية الدموية الكبرى التي تضخ الدم في الجسم.',
    clinicalNote: 'البطين الأيسر يمتلك الجدار العضلي الأسمك لأنه يضخ الدم عبر الأبهر إلى كامل الجسم.',
    sourceLabel: 'OpenStax / Wikimedia',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:2008_Internal_Anatomy_of_the_HeartN.jpg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/2008_Internal_Anatomy_of_the_HeartN.jpg?width=960',
    labels: [
      AnatomyLabel(ar: 'الأذين الأيمن', en: 'Right atrium', note: 'يستقبل الدم غير المؤكسج من الوريدين الأجوفين.'),
      AnatomyLabel(ar: 'الصمام مثلث الشرف', en: 'Tricuspid valve', note: 'يفصل بين الأذين الأيمن والبطين الأيمن.'),
      AnatomyLabel(ar: 'البطين الأيمن', en: 'Right ventricle', note: 'يضخ الدم عبر الجذع الرئوي إلى الرئتين.'),
      AnatomyLabel(ar: 'الأذين الأيسر', en: 'Left atrium', note: 'يستقبل الدم المؤكسج من الأوردة الرئوية الأربعة.'),
      AnatomyLabel(ar: 'الصمام التاجي (ثنائي الشرف)', en: 'Mitral valve', note: 'يفصل بين الأذين الأيسر والبطين الأيسر.'),
      AnatomyLabel(ar: 'البطين الأيسر', en: 'Left ventricle', note: 'يضخ الدم المؤكسج إلى الأبهر.'),
      AnatomyLabel(ar: 'الصمام الأبهري', en: 'Aortic valve', note: 'يمنع عودة الدم من الأبهر إلى البطين الأيسر.'),
      AnatomyLabel(ar: 'الأبهر', en: 'Aorta', note: 'أكبر شريان في جسم الإنسان.'),
      AnatomyLabel(ar: 'الوريد الأجوف العلوي', en: 'Superior vena cava', note: 'يعيد الدم من الرأس والذراعين للقلب.'),
    ],
  ),
  AnatomyPlate(
    id: 'cardio_surf',
    system: 'القلبي الوعائي',
    titleAr: 'التشريح السطحي للقلب والشرايين التاجية',
    titleEn: 'Surface Anatomy of the Heart',
    summary: 'المنظر الخارجي للقلب وتوزّع الأوعية التاجية المغذّية لعضلة القلب.',
    clinicalNote: 'انسداد الشريان التاجي الأمامي النازل (LAD) يسبّب الاحتشاء الأمامي الواسع في البطين الأيسر.',
    sourceLabel: 'OpenStax / Wikimedia',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:2005_Surface_Anatomy_of_the_Heart.jpg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/2005_Surface_Anatomy_of_the_Heart.jpg?width=960',
    labels: [
      AnatomyLabel(ar: 'قمة القلب', en: 'Apex of heart', note: 'تتوضع في الورب الخامس الأيسر على خط منتصف الترقوة.'),
      AnatomyLabel(ar: 'قاعدة القلب', en: 'Base of heart', note: 'تتجه للأعلى والخلف واليمين.'),
      AnatomyLabel(ar: 'الجذع الرئوي', en: 'Pulmonary trunk', note: 'ينقسم إلى الشريانين الرئويين الأيمن والأيسر.'),
      AnatomyLabel(ar: 'الشريان التاجي الأيمن', en: 'Right coronary artery', note: 'يغذي معظم الجانب الأيمن للقلب.'),
      AnatomyLabel(ar: 'الشريان التاجي الأيسر', en: 'Left coronary artery', note: 'ينقسم للأمامي النازل والمنعطف.'),
    ],
  ),

  // 4. الجهاز التنفسي
  AnatomyPlate(
    id: 'resp_major',
    system: 'التنفسي',
    titleAr: 'الأعضاء الرئيسية للجهاز التنفسي',
    titleEn: 'Major Respiratory Organs',
    summary: 'المسلك التنفسي العلوي والسفلي من التجويف الأنفي حتى الرئتين والحجاب الحاجز.',
    clinicalNote: 'القصبة الهوائية الرئيسية اليمنى أقصر وأوسع وأكثر عمودية، لذلك تشيع فيها حالات استنشاق الأجسام الأجنبية.',
    sourceLabel: 'OpenStax / Wikimedia',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:2301_Major_Respiratory_Organs.jpg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/2301_Major_Respiratory_Organs.jpg?width=960',
    labels: [
      AnatomyLabel(ar: 'التجويف الأنفي', en: 'Nasal cavity', note: 'يرطّب ويدفئ الهواء الداخل وينقّيه.'),
      AnatomyLabel(ar: 'البلعوم', en: 'Pharynx', note: 'ممر مشترك بين الجهاز التنفسي والهضمي.'),
      AnatomyLabel(ar: 'الحنجرة', en: 'Larynx', note: 'تحوي الحبال الصوتية ولسان المزمار.'),
      AnatomyLabel(ar: 'الرغامى (القصبة الهوائية)', en: 'Trachea', note: 'مدعّمة بحلقات غضروفية بشكل حرف C.'),
      AnatomyLabel(ar: 'القصبات الهوائية', en: 'Bronchi', note: 'تتفرّع داخل الرئتين إلى قصيبات دقيقة.'),
      AnatomyLabel(ar: 'الرئة اليمنى واليسرى', en: 'Right & Left lungs', note: 'اليمنى من 3 فصوص واليسرى من فصّين.'),
      AnatomyLabel(ar: 'الحجاب الحاجز', en: 'Diaphragm', note: 'العضلة الرئيسية للشهيق وتفصل الصدر عن البطن.'),
    ],
  ),

  // 5. الجهاز الهضمي
  AnatomyPlate(
    id: 'dig_main',
    system: 'الهضمي',
    titleAr: 'الجهاز الهضمي الكامل والغدد الملحقة',
    titleEn: 'Digestive System Diagram',
    summary: 'القناة الهضمية الكاملة من الفم حتى المستقيم مع الكبد والمرارة والبنكرياس.',
    clinicalNote: 'يتوضّع الألم الأولي لالتهاب الزائدة الدودية حول السرة ثم ينتقل للربع السفلي الأيمن (نقطة ماكبيرني).',
    sourceLabel: 'Wikimedia Commons',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Digestive_system_diagram_en.svg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Digestive_system_diagram_en.svg?width=960',
    labels: [
      AnatomyLabel(ar: 'الغدد اللعابية', en: 'Salivary glands', note: 'النكفية وتحت الفك وتحت اللسان.'),
      AnatomyLabel(ar: 'المريء', en: 'Esophagus', note: 'أنبوب عضلي ينقل الطعام للمعدة بالحركة الدودية.'),
      AnatomyLabel(ar: 'المعدة', en: 'Stomach', note: 'تفرز حمض المعدة وإنزيم الببسين لهضم البروتين.'),
      AnatomyLabel(ar: 'الكبد', en: 'Liver', note: 'ينتج العصارة الصفراوية ويستقلب الأدوية والمغذيات.'),
      AnatomyLabel(ar: 'المرارة', en: 'Gallbladder', note: 'تخزّن الصفراء وتركّزها.'),
      AnatomyLabel(ar: 'البنكرياس', en: 'Pancreas', note: 'يفرز الإنزيمات الهاضمة والإنسولين والغلوكاغون.'),
      AnatomyLabel(ar: 'الأمعاء الدقيقة', en: 'Small intestine', note: 'العفج والصائم واللفائفي؛ الموقع الرئيسي للامتصاص.'),
      AnatomyLabel(ar: 'الأمعاء الغليظة (القولون)', en: 'Large intestine', note: 'تمتص الماء وتشكّل البراز.'),
      AnatomyLabel(ar: 'المستقيم', en: 'Rectum', note: 'نهاية القناة الهضمية قبل الشرج.'),
    ],
  ),
  AnatomyPlate(
    id: 'dig_num',
    system: 'الهضمي',
    titleAr: 'الجهاز الهضمي المرقّم للمراجعة السريعة',
    titleEn: 'Numbered Digestive System Diagram',
    summary: 'نسخة مرقّمة مخصّصة لاختبار حفظك لمواقع أعضاء القناة الهضمية.',
    clinicalNote: 'استخدمها للمراجعة الذاتية: غطِّ المسمى العربي وحاول تسمية كل رقم من 1 إلى نهاية القناة.',
    sourceLabel: 'Wikimedia Commons',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Digestive_system_diagram_numbered.svg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Digestive_system_diagram_numbered.svg?width=960',
    labels: [
      AnatomyLabel(ar: 'جوف الفم والبلعوم', en: 'Oral cavity & Pharynx'),
      AnatomyLabel(ar: 'المريء والمعدة', en: 'Esophagus & Stomach'),
      AnatomyLabel(ar: 'العفج (الاثنا عشر)', en: 'Duodenum', note: 'يستقبل الصفراء وإفرازات البنكرياس.'),
      AnatomyLabel(ar: 'الصائم واللفائفي', en: 'Jejunum & Ileum'),
      AnatomyLabel(ar: 'الأعور والزائدة الدودية', en: 'Cecum & Appendix'),
      AnatomyLabel(ar: 'القولون الصاعد والمستعرض والنازل', en: 'Ascending, Transverse & Descending colon'),
    ],
  ),

  // 6. الجهاز العصبي
  AnatomyPlate(
    id: 'nerv_overview',
    system: 'العصبي',
    titleAr: 'نظرة شاملة على الجهاز العصبي المركزي والمحيطي',
    titleEn: 'Overview of the Nervous System',
    summary: 'العلاقة التشريحية بين الدماغ والحبل الشوكي والأعصاب القحفية والشوكية.',
    clinicalNote: 'يمتد الحبل الشوكي عند البالغين حتى مستوى الفقرة القطنية الأولى والثانية (L1–L2)، لذا يُجرى البزل القطني أسفل هذا المستوى.',
    sourceLabel: 'OpenStax / Wikimedia',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:1201_Overview_of_Nervous_System.jpg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/1201_Overview_of_Nervous_System.jpg?width=960',
    labels: [
      AnatomyLabel(ar: 'الدماغ', en: 'Brain', note: 'يشمل المخ والمخيخ وجذع الدماغ.'),
      AnatomyLabel(ar: 'الحبل الشوكي', en: 'Spinal cord', note: 'ينقل السيالات بين الدماغ وبقية الجسم.'),
      AnatomyLabel(ar: 'الأعصاب القحفية', en: 'Cranial nerves', note: '12 زوجاً تنشأ من الدماغ وجذع الدماغ.'),
      AnatomyLabel(ar: 'الأعصاب الشوكية', en: 'Spinal nerves', note: '31 زوجاً تتوزّع على الجذع والأطراف.'),
      AnatomyLabel(ar: 'الضفيرة العضدية', en: 'Brachial plexus', note: 'تغذّي الطرف العلوي حسياً وحركياً.'),
      AnatomyLabel(ar: 'العصب الوركي', en: 'Sciatic nerve', note: 'أكبر عصب في جسم الإنسان.'),
    ],
  ),
  AnatomyPlate(
    id: 'nerv_limbic',
    system: 'العصبي',
    titleAr: 'الفص الحوفي والذاكرة والانفعالات',
    titleEn: 'The Limbic Lobe',
    summary: 'مقطع تشريحي في الدماغ يوضّح مكونات الجهاز الحوفي المسؤولة عن الذاكرة والعاطفة.',
    clinicalNote: 'تأذي الحصين (Hippocampus) يسبّب فقدان القدرة على تكوين ذكريات جديدة طويلة الأمد.',
    sourceLabel: 'OpenStax / Wikimedia',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:1511_The_Limbic_Lobe.svg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/1511_The_Limbic_Lobe.svg?width=960',
    labels: [
      AnatomyLabel(ar: 'الحصين', en: 'Hippocampus', note: 'أساسي في تثبيت الذاكرة الحديثة.'),
      AnatomyLabel(ar: 'اللوزة الدماغية', en: 'Amygdala', note: 'معالجة الخوف والاستجابات العاطفية.'),
      AnatomyLabel(ar: 'التلفيف الحزامي', en: 'Cingulate gyrus', note: 'تنظيم الانفعالات والألم والانتباه.'),
      AnatomyLabel(ar: 'الجسم الثفني', en: 'Corpus callosum', note: 'يربط نصفي الكرة المخية.'),
    ],
  ),

  // 7. الجهاز البولي
  AnatomyPlate(
    id: 'uri_main',
    system: 'البولي',
    titleAr: 'الجهاز البولي والأوعية الكلوية',
    titleEn: 'Human Urinary System',
    summary: 'الكلية اليمنى واليسرى والحالبين والمثانة والإحليل وعلاقتهما بالشريان الأبهر والوريد الأجوف.',
    clinicalNote: 'تقع الكلية اليمنى أخفض قليلاً من اليسرى بسبب وجود الفص الأيمن للكبد فوقها.',
    sourceLabel: 'Wikimedia Commons',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Urinary_system.svg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Urinary_system.svg?width=960',
    labels: [
      AnatomyLabel(ar: 'الكلية', en: 'Kidney', note: 'تضم نحو مليون نفرون لتصفية الدم وتكوين البول.'),
      AnatomyLabel(ar: 'الحويضة الكلوية', en: 'Renal pelvis', note: 'تجمع البول قبل انتقاله للحالب.'),
      AnatomyLabel(ar: 'الغدة الكظرية', en: 'Adrenal gland', note: 'تتوضع فوق القطب العلوي لكل كلية.'),
      AnatomyLabel(ar: 'الحالب', en: 'Ureter', note: 'ينقل البول من الكلية إلى المثانة.'),
      AnatomyLabel(ar: 'المثانة البولية', en: 'Urinary bladder', note: 'عضو عضلي مجوّف لتخزين البول مؤقتاً.'),
      AnatomyLabel(ar: 'الإحليل', en: 'Urethra', note: 'القناة التي تطرح البول خارج الجسم.'),
      AnatomyLabel(ar: 'الشريان والوريد الكلويان', en: 'Renal artery & vein', note: 'تفرّعات مباشرة من الأبهر البطني والأجوف السفلي.'),
    ],
  ),

  // 8. جهاز الغدد الصماء
  AnatomyPlate(
    id: 'endo_main',
    system: 'الغدد الصماء',
    titleAr: 'جهاز الغدد الصماء الرئيسي',
    titleEn: 'Human Endocrine System',
    summary: 'توزّع الغدد الصماء المسؤولة عن تنظيم الاستقلاب والنمو والتوازن الهرموني.',
    clinicalNote: 'الغدة النخامية تُعدّ «الغدة القائدة» لأنها تنظّم عمل الدرقية والكظرية والغدد التناسلية.',
    sourceLabel: 'OpenStax / Wikimedia',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Endocrine_English.svg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Endocrine_English.svg?width=960',
    labels: [
      AnatomyLabel(ar: 'الغدة الصنوبرية', en: 'Pineal gland', note: 'تفرز الميلاتونين المنظّم لإيقاع النوم.'),
      AnatomyLabel(ar: 'الغدة النخامية', en: 'Pituitary gland', note: 'تقع في السرج التركي أسفل الوطاء.'),
      AnatomyLabel(ar: 'الغدة الدرقية', en: 'Thyroid gland', note: 'تفرز T3 وT4 والكالسيتونين.'),
      AnatomyLabel(ar: 'جارات الدرق', en: 'Parathyroid glands', note: '4 غدد صغيرة تنظم كالسيوم الدم.'),
      AnatomyLabel(ar: 'الغدة الزعترية (التيموس)', en: 'Thymus', note: 'تنضج فيها الخلايا التائية المناعية.'),
      AnatomyLabel(ar: 'الغدة الكظرية', en: 'Adrenal gland', note: 'تفرز الكورتيزول والألدوستيرون والأدرينالين.'),
      AnatomyLabel(ar: 'البنكرياس', en: 'Pancreas', note: 'جزر لانغرهانس تفرز الإنسولين والغلوكاغون.'),
      AnatomyLabel(ar: 'المبيض / الخصية', en: 'Ovary / Testis', note: 'إنتاج الهرمونات الجنسية والأعراس.'),
    ],
  ),

  // 9. الأسنان والفم
  AnatomyPlate(
    id: 'dental_tooth',
    system: 'الأسنان والفم',
    titleAr: 'التشريح الداخلي للسن البشري',
    titleEn: 'Human Tooth Anatomy',
    summary: 'مقطع طولي يوضّح طبقات التاج والجذر واللب والنسج الداعمة للسن.',
    clinicalNote: 'الميناء (Enamel) هو أقسى نسيج في جسم الإنسان ولا يتجدّد ذاتياً عند النخر.',
    sourceLabel: 'Wikimedia Commons',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Human_tooth_diagram-en.svg',
    imageUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Human_tooth_diagram-en.svg?width=960',
    labels: [
      AnatomyLabel(ar: 'التاج', en: 'Crown', note: 'الجزء الظاهر فوق اللثة.'),
      AnatomyLabel(ar: 'الميناء', en: 'Enamel', note: 'الطبقة الخارجية الصلبة الواقية للتاج.'),
      AnatomyLabel(ar: 'العاج', en: 'Dentin', note: 'الطبقة الأساسية تحت الميناء والملاط.'),
      AnatomyLabel(ar: 'اللب السني', en: 'Pulp', note: 'يحوي الأوعية الدموية والأعصاب الحسية.'),
      AnatomyLabel(ar: 'اللثة', en: 'Gingiva', note: 'النسيج المخاطي المحيط بعنق السن.'),
      AnatomyLabel(ar: 'الملاط', en: 'Cementum', note: 'يغطّي سطح الجذر ويثبّت الرباط حول السني.'),
      AnatomyLabel(ar: 'الرباط حول السني', en: 'Periodontal ligament', note: 'يربط الجذر بالعظم السنخي ويمتص الصدمات.'),
      AnatomyLabel(ar: 'القناة الجذرية', en: 'Root canal', note: 'مسار الأعصاب والأوعية حتى الثقبة الذروية.'),
    ],
  ),
];
