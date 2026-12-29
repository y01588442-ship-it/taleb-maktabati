import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/faculty_theme.dart';
import '../services/app_store.dart';
import '../widgets/luxury_dental_arch.dart';
import '../widgets/realistic_tooth.dart';

/// أداة الفرع التفاعلية المستعادة بالكامل من التطبيق القديم لجميع الفروع الـ 21+
/// (بدون اعتماد على الشبكة أو مكتبات خارجية).
class BranchCalculatorsWidget extends StatefulWidget {
  final String faculty;
  final AppStore store;
  const BranchCalculatorsWidget({super.key, required this.faculty, required this.store});

  @override
  State<BranchCalculatorsWidget> createState() => _BranchCalculatorsWidgetState();
}

class _BranchCalculatorsWidgetState extends State<BranchCalculatorsWidget> {
  // controllers عامة للحاسبات المختلفة
  final _c1 = TextEditingController();
  final _c2 = TextEditingController();
  final _c3 = TextEditingController();
  final _c4 = TextEditingController();
  String _opt1 = 'a';
  int _selectedTooth = 1;
  final Map<String, dynamic> _dentalTeeth = {};
  double _stressScore = 3;

  @override
  void dispose() {
    _c1.dispose();
    _c2.dispose();
    _c3.dispose();
    _c4.dispose();
    super.dispose();
  }

  String _detectKey(String f) {
    final s = f.toLowerCase();
    if (s.contains('أسنان') || s.contains('اسنان') || s.contains('dent')) {
      if (s.contains('تعويض') || s.contains('معهد')) return 'dental_tech';
      return 'dentistry';
    }
    if (s.contains('تعويض')) return 'dental_tech';
    if (s.contains('معهد') && s.contains('طب')) return 'med_inst';
    if (s.contains('صيدل')) return 'med_inst';
    if (s.contains('بشري') || (s.contains('طب') && !s.contains('تمريض'))) return 'med_inst';
    if (s.contains('مدني')) return 'civil_eng';
    if (s.contains('معمار')) return 'arch_eng';
    if (s.contains('معلومات') || s.contains('حاسوب') || s.contains('برمج') || s.contains('it')) return 'it_eng';
    if (s.contains('كهرب')) return 'elec_eng';
    if (s.contains('زراع')) return 'agri_eng';
    if (s.contains('كيمياء')) return 'chemistry';
    if (s.contains('رياضيات')) return 'math';
    if (s.contains('فيزياء')) return 'physics';
    if (s.contains('علوم')) return 'science';
    if (s.contains('عرب')) return 'arabic';
    if (s.contains('إنكليز') || s.contains('انكليز') || s.contains('إنجليز') || s.contains('انجليز')) return 'english';
    if (s.contains('فرنس')) return 'french';
    if (s.contains('حقوق') || s.contains('قانون')) return 'law';
    if (s.contains('اقتصاد') || s.contains('تجار') || s.contains('إدار') || s.contains('ادار') || s.contains('محاسب')) return 'economics';
    if (s.contains('تاريخ')) return 'history';
    if (s.contains('جغراف')) return 'geography';
    if (s.contains('فلسف')) return 'philosophy';
    if (s.contains('إرشاد') || s.contains('ارشاد') || s.contains('نفس')) return 'counseling';
    return 'general';
  }

  @override
  Widget build(BuildContext context) {
    final t = FacultyThemeData.forFaculty(widget.faculty, dark: widget.store.darkMode);
    final key = _detectKey(widget.faculty);

    Widget content;
    switch (key) {
      case 'dentistry':
        content = _buildDentistry(t);
        break;
      case 'dental_tech':
        content = _buildDentalTech(t);
        break;
      case 'med_inst':
        content = _buildMedInst(t);
        break;
      case 'civil_eng':
        content = _buildCivilEng(t);
        break;
      case 'arch_eng':
        content = _buildArchEng(t);
        break;
      case 'it_eng':
        content = _buildItEng(t);
        break;
      case 'elec_eng':
        content = _buildElecEng(t);
        break;
      case 'agri_eng':
        content = _buildAgriEng(t);
        break;
      case 'chemistry':
        content = _buildChemistry(t);
        break;
      case 'math':
        content = _buildMath(t);
        break;
      case 'physics':
        content = _buildPhysics(t);
        break;
      case 'science':
        content = _buildScience(t);
        break;
      case 'arabic':
        content = _buildArabic(t);
        break;
      case 'english':
        content = _buildEnglish(t);
        break;
      case 'french':
        content = _buildFrench(t);
        break;
      case 'law':
        content = _buildLaw(t);
        break;
      case 'economics':
        content = _buildEconomics(t);
        break;
      case 'history':
        content = _buildHistory(t);
        break;
      case 'geography':
        content = _buildGeography(t);
        break;
      case 'philosophy':
        content = _buildPhilosophy(t);
        break;
      case 'counseling':
        content = _buildCounseling(t);
        break;
      default:
        content = _buildGeneral(t);
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [content],
    );
  }

  // ==================== Helpers ====================
  Widget _card(FacultyThemeData t, {required String title, required IconData icon, required Widget child}) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: t.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: t.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink))),
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );

  Widget _numField(FacultyThemeData t, TextEditingController ctrl, String label, {String hint = ''}) => TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: t.canvas,
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

  Widget _resultBox(FacultyThemeData t, String text, {Color? accent}) {
    final c = accent ?? t.primaryDark;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withOpacity(0.5)),
      ),
      child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: c, height: 1.5)),
    );
  }

  double _d(TextEditingController c, [double fallback = 0]) => double.tryParse(c.text.trim()) ?? fallback;

  // ==================== 1. طب الأسنان (نفس مخطط عَاج + حاسبة التخدير) ====================
  List<String> _resolveDentalStatuses(Map<String, dynamic> teeth, List<dynamic> hist, int n) {
    final v = teeth['$n'];
    if (v is List) return v.map((e) => e.toString()).where((s) => s.isNotEmpty && s != 'healthy').toList();
    if (v is String && v.isNotEmpty && v != 'healthy') return [v];
    return [];
  }

  void _openToothProcSheet(int toothNum) {
    final current = Set<String>.from(_resolveDentalStatuses(_dentalTeeth, const [], toothNum));
    final anatomy = ToothAnatomy.of(toothNum);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF131D2B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'السن رقم $toothNum • ${anatomy.isUpper ? "علوي" : "سفلي"} (${anatomy.label})',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF7DD3FC)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Color(0xFF94A3B8)),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kBuiltInProcedures.map((proc) {
                    final active = proc.key == 'healthy' ? current.isEmpty : current.contains(proc.key);
                    return FilterChip(
                      label: Text(
                        proc.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: active ? const Color(0xFF071019) : const Color(0xFFE2E8F0),
                        ),
                      ),
                      selected: active,
                      selectedColor: proc.key == 'healthy' ? const Color(0xFF10B981) : proc.stroke,
                      backgroundColor: const Color(0xFF0E1622),
                      side: BorderSide(color: active ? proc.stroke : const Color(0xFF2B3A4D)),
                      onSelected: (_) {
                        setSheet(() {
                          if (proc.key == 'healthy') {
                            current.clear();
                          } else if (current.contains(proc.key)) {
                            current.remove(proc.key);
                          } else {
                            current.add(proc.key);
                          }
                        });
                        setState(() {
                          _selectedTooth = toothNum;
                          if (current.isEmpty) {
                            _dentalTeeth.remove('$toothNum');
                          } else {
                            _dentalTeeth['$toothNum'] = current.toList();
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF38BDF8),
                    foregroundColor: const Color(0xFF071019),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('تم الحفظ', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDentistry(FacultyThemeData t) {
    final kg = _d(_c1, 70);
    final withEpi = _opt1 == 'epi';
    final maxMg = (kg * (withEpi ? 7.0 : 4.4)).clamp(0, withEpi ? 500 : 300);
    final cart2Pct = maxMg / 36.0;
    return Column(
      children: [
        _card(
          t,
          title: 'مخطط الأسنان التشريحي الكامل (1–32)',
          icon: Icons.medical_information_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'اضغط على أي سن لتطبيق الإجراءات والتدرّب عليها (السن المحدد: #$_selectedTooth)',
                      style: TextStyle(fontSize: 11, color: t.ink.withOpacity(0.75), fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (_dentalTeeth.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => setState(() => _dentalTeeth.clear()),
                      icon: const Icon(Icons.refresh_rounded, size: 16, color: Color(0xFFDC2626)),
                      label: const Text('مسح', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFFDC2626))),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              LuxuryDentalArch(
                upperNums: List.generate(16, (i) => i + 1),
                lowerNums: List.generate(16, (i) => 32 - i),
                teeth: _dentalTeeth,
                history: const [],
                allProcedures: kBuiltInProcedures,
                selectedTeeth: {_selectedTooth},
                multiSelect: false,
                resolveStatuses: _resolveDentalStatuses,
                onToothTap: (n) {
                  setState(() => _selectedTooth = n);
                  _openToothProcSheet(n);
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                alignment: WrapAlignment.center,
                children: kBuiltInProcedures.where((p) => p.key != 'healthy').map((p) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E1622),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: p.stroke.withOpacity(0.6)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 7, height: 7, decoration: BoxDecoration(color: p.stroke, shape: BoxShape.circle)),
                        const SizedBox(width: 4),
                        Text(p.label, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFFE2E8F0))),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        _card(
          t,
          title: 'حاسبة الجرعة القصوى للتخدير الموضعي (Lidocaine)',
          icon: Icons.medical_services_rounded,
          child: Column(
            children: [
              _numField(t, _c1, 'وزن المريض (كغ)', hint: '70'),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'plain', label: Text('بدون أدرينالين (4.4)')),
                  ButtonSegment(value: 'epi', label: Text('مع أدرينالين (7.0)')),
                ],
                selected: {_opt1 == 'epi' ? 'epi' : 'plain'},
                onSelectionChanged: (s) => setState(() => _opt1 = s.first),
              ),
              _resultBox(
                t,
                'الحد الأقصى: ${maxMg.toStringAsFixed(1)} mg\n≈ ${cart2Pct.toStringAsFixed(1)} أمبولة ليدوكائين 2% (1.8 mL)',
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== 2. التعويضات السنية ====================
  Widget _buildDentalTech(FacultyThemeData t) => _card(
        t,
        title: 'دليل تظليل الألوان VITA Classic ومقاسات التعويضات',
        icon: Icons.palette_rounded,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RefRow('A1 – A4', 'أحمر مائل للبني — الأكثر شيوعاً في التيجان والجسور'),
            _RefRow('B1 – B4', 'أحمر مائل للأصفر — للأسنان الفاتحة والابتسامات الشابة'),
            _RefRow('C1 – C4', 'تدرّجات رمادية — مناسب للأسنان الداكنة نسبياً'),
            _RefRow('D2 – D4', 'رمادي مائل للأحمر — حالات المطابقة الخاصة'),
            _RefRow('الزيركون (Monolithic)', 'تحضير هامش 0.8–1.0 mm مع مقاومة كسر عالية'),
            _RefRow('E-Max الخزفي', 'تحضير 1.0–1.5 mm للتجميل الأمامي والعدسات'),
          ],
        ),
      );

  // ==================== 3. المعهد الطبي / الطب / الصيدلة ====================
  Widget _buildMedInst(FacultyThemeData t) {
    final hr = _d(_c1, 78);
    final temp = _d(_c2, 37.0);
    final spo2 = _d(_c3, 98);
    final sys = _d(_c4, 120);
    final alerts = <String>[];
    if (hr < 60) alerts.add('بطء نبض (<60)');
    if (hr > 100) alerts.add('تسرّع نبض (>100)');
    if (temp >= 38) alerts.add('حمّى (≥38°C)');
    if (temp < 36) alerts.add('انخفاض حرارة (<36°C)');
    if (spo2 < 95) alerts.add('نقص أكسجة (SpO2 < 95%)');
    if (sys >= 140) alerts.add('ارتفاع ضغط انقباضي (≥140)');
    if (sys < 90) alerts.add('هبوط ضغط انقباضي (<90)');
    return _card(
      t,
      title: 'فاحص العلامات الحيوية الفوري',
      icon: Icons.monitor_heart_rounded,
      child: Column(
        children: [
          Row(children: [
            Expanded(child: _numField(t, _c1, 'النبض (bpm)', hint: '78')),
            const SizedBox(width: 8),
            Expanded(child: _numField(t, _c2, 'الحرارة (°C)', hint: '37.0')),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _numField(t, _c3, 'الأكسجة %', hint: '98')),
            const SizedBox(width: 8),
            Expanded(child: _numField(t, _c4, 'الضغط الانقباضي', hint: '120')),
          ]),
          _resultBox(
            t,
            alerts.isEmpty ? 'القيم ضمن المدى الطبيعي المرجعي.' : 'تنبيهات مرجعية:\n• ${alerts.join('\n• ')}',
            accent: alerts.isEmpty ? const Color(0xFF059669) : const Color(0xFFDC2626),
          ),
        ],
      ),
    );
  }

  // ==================== 4. الهندسة المدنية ====================
  Widget _buildCivilEng(FacultyThemeData t) {
    final l = _d(_c1, 5);
    final w = _d(_c2, 4);
    final h = _d(_c3, 0.2);
    final vol = l * w * h;
    final cementBags = (vol * 7).ceil();
    final steelKg = (vol * 95).round();
    return _card(
      t,
      title: 'حاسبة حجم البيتون وحديد التسليح والإسمنت',
      icon: Icons.apartment_rounded,
      child: Column(
        children: [
          Row(children: [
            Expanded(child: _numField(t, _c1, 'الطول (م)', hint: '5')),
            const SizedBox(width: 8),
            Expanded(child: _numField(t, _c2, 'العرض (م)', hint: '4')),
            const SizedBox(width: 8),
            Expanded(child: _numField(t, _c3, 'السماكة (م)', hint: '0.2')),
          ]),
          _resultBox(
            t,
            'حجم البيتون: ${vol.toStringAsFixed(2)} m³\nعدد أكياس الإسمنت التقريبي (50 كغ): ~$cementBags كيس\nوزن حديد التسليح التقريبي: ~$steelKg كغ',
          ),
        ],
      ),
    );
  }

  // ==================== 5. الهندسة المعمارية ====================
  Widget _buildArchEng(FacultyThemeData t) {
    final totalH = _d(_c1, 300); // سم
    final riser = _d(_c2, 16.5).clamp(12, 22);
    final steps = (totalH / riser).ceil();
    final actualR = totalH / steps;
    final tread = (63 - 2 * actualR).clamp(24, 34);
    final runLen = (steps - 1) * tread;
    return _card(
      t,
      title: 'حاسبة الدرج بقاعدة بلونديل (2R + T ≈ 63 سم)',
      icon: Icons.stairs_rounded,
      child: Column(
        children: [
          Row(children: [
            Expanded(child: _numField(t, _c1, 'ارتفاع الطابق (سم)', hint: '300')),
            const SizedBox(width: 8),
            Expanded(child: _numField(t, _c2, 'القائمة R المطلوبة (سم)', hint: '16.5')),
          ]),
          _resultBox(
            t,
            'عدد الدرجات: $steps درجة\nالقائمة الفعلية (R): ${actualR.toStringAsFixed(1)} سم\nالنائمة المثالية (T): ${tread.toStringAsFixed(1)} سم\nالطول الأفقي الإجمالي: ${(runLen / 100).toStringAsFixed(2)} م',
          ),
        ],
      ),
    );
  }

  // ==================== 6. الهندسة المعلوماتية ====================
  Widget _buildItEng(FacultyThemeData t) {
    final raw = _c1.text.trim().isEmpty ? '42' : _c1.text.trim();
    final dec = int.tryParse(raw);
    return _card(
      t,
      title: 'محوّل الأنظمة العددية الفوري',
      icon: Icons.memory_rounded,
      child: Column(
        children: [
          _numField(t, _c1, 'أدخل عدداً عشرياً (Decimal)', hint: '42'),
          _resultBox(
            t,
            dec == null
                ? 'أدخل عدداً صحيحاً صالحاً.'
                : 'Binary (2): ${dec.toRadixString(2)}\nOctal (8): ${dec.toRadixString(8)}\nHex (16): ${dec.toRadixString(16).toUpperCase()}',
          ),
        ],
      ),
    );
  }

  // ==================== 7. الهندسة الكهربائية ====================
  Widget _buildElecEng(FacultyThemeData t) {
    final v = _d(_c1, 220);
    final i = _d(_c2, 10);
    final r = i == 0 ? 0 : v / i;
    final p1 = v * i;
    final p3 = v * i * math.sqrt(3) * 0.85;
    return _card(
      t,
      title: 'حاسبة قانون أوم والقدرة الكهربائية (1Φ / 3Φ)',
      icon: Icons.bolt_rounded,
      child: Column(
        children: [
          Row(children: [
            Expanded(child: _numField(t, _c1, 'الجهد V (فولت)', hint: '220')),
            const SizedBox(width: 8),
            Expanded(child: _numField(t, _c2, 'التيار I (أمبير)', hint: '10')),
          ]),
          _resultBox(
            t,
            'المقاومة R = ${r.toStringAsFixed(2)} Ω\nالقدرة أحادي الطور (1Φ): ${p1.toStringAsFixed(0)} W\nالقدرة ثلاثي الطور (cosφ=0.85): ${p3.toStringAsFixed(0)} W',
          ),
        ],
      ),
    );
  }

  // ==================== 8. الهندسة الزراعية ====================
  Widget _buildAgriEng(FacultyThemeData t) {
    final area = _d(_c1, 1000); // م2
    final nKg = area * 0.015;
    final pKg = area * 0.008;
    final kKg = area * 0.012;
    return _card(
      t,
      title: 'حاسبة مساحة الزراعة والتسميد (NPK)',
      icon: Icons.grass_rounded,
      child: Column(
        children: [
          _numField(t, _c1, 'مساحة الأرض (م²)', hint: '1000'),
          _resultBox(
            t,
            'الكمية الإرشادية لمساحة ${area.round()} م² (1 دونم = 1000 م²):\n• آزوت (N): ${nKg.toStringAsFixed(1)} كغ\n• فوسفور (P): ${pKg.toStringAsFixed(1)} كغ\n• بوتاسيوم (K): ${kKg.toStringAsFixed(1)} كغ',
          ),
        ],
      ),
    );
  }

  // ==================== 9. الكيمياء ====================
  Widget _buildChemistry(FacultyThemeData t) {
    final c1 = _d(_c1, 1.0);
    final c2 = _d(_c2, 0.2);
    final v2 = _d(_c3, 100);
    final v1 = c1 == 0 ? 0 : (c2 * v2) / c1;
    return Column(
      children: [
        _card(
          t,
          title: 'حاسبة التخفيف المخبري (C₁·V₁ = C₂·V₂)',
          icon: Icons.science_rounded,
          child: Column(
            children: [
              Row(children: [
                Expanded(child: _numField(t, _c1, 'C₁ (التركيز الأم)', hint: '1.0')),
                const SizedBox(width: 8),
                Expanded(child: _numField(t, _c2, 'C₂ (المطلوب)', hint: '0.2')),
                const SizedBox(width: 8),
                Expanded(child: _numField(t, _c3, 'V₂ (mL)', hint: '100')),
              ]),
              _resultBox(t, 'الحجم المطلوب أخذه V₁ = ${v1.toStringAsFixed(2)} mL\nثم أكمل بالماء المقطّر حتى ${v2.toStringAsFixed(1)} mL'),
            ],
          ),
        ),
        _card(
          t,
          title: 'أهم العناصر الكتلية المرجعية',
          icon: Icons.table_chart_rounded,
          child: const Column(
            children: [
              _RefRow('H = 1.008', 'C = 12.011  •  N = 14.007  •  O = 15.999'),
              _RefRow('Na = 22.99', 'Mg = 24.31  •  S = 32.06  •  Cl = 35.45'),
              _RefRow('K = 39.10', 'Ca = 40.08  •  Fe = 55.85  •  Cu = 63.55'),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== 10. الرياضيات ====================
  Widget _buildMath(FacultyThemeData t) {
    final a = _d(_c1, 1);
    final b = _d(_c2, -5);
    final c = _d(_c3, 6);
    String res;
    if (a == 0) {
      res = 'المعامل a لا يجب أن يساوي صفراً.';
    } else {
      final delta = b * b - 4 * a * c;
      if (delta > 0) {
        final x1 = (-b + math.sqrt(delta)) / (2 * a);
        final x2 = (-b - math.sqrt(delta)) / (2 * a);
        res = 'Δ = ${delta.toStringAsFixed(2)} (جذران حقيقيان)\nx₁ = ${x1.toStringAsFixed(3)}\nx₂ = ${x2.toStringAsFixed(3)}';
      } else if (delta == 0) {
        final x = -b / (2 * a);
        res = 'Δ = 0 (جذر مزدوج)\nx = ${x.toStringAsFixed(3)}';
      } else {
        final re = (-b / (2 * a)).toStringAsFixed(2);
        final im = (math.sqrt(-delta) / (2 * a)).toStringAsFixed(2);
        res = 'Δ = ${delta.toStringAsFixed(2)} (جذران عقديان)\nx = $re ± ${im}i';
      }
    }
    return _card(
      t,
      title: 'حلّال المعادلة التربيعية (ax² + bx + c = 0)',
      icon: Icons.functions_rounded,
      child: Column(
        children: [
          Row(children: [
            Expanded(child: _numField(t, _c1, 'a', hint: '1')),
            const SizedBox(width: 8),
            Expanded(child: _numField(t, _c2, 'b', hint: '-5')),
            const SizedBox(width: 8),
            Expanded(child: _numField(t, _c3, 'c', hint: '6')),
          ]),
          _resultBox(t, res),
        ],
      ),
    );
  }

  // ==================== 11. الفيزياء ====================
  Widget _buildPhysics(FacultyThemeData t) {
    final lam = _d(_c1, 2.5);
    final freq = _d(_c2, 100);
    return Column(
      children: [
        _card(
          t,
          title: 'حاسبة سرعة الموجة (v = λ · f)',
          icon: Icons.waves_rounded,
          child: Column(
            children: [
              Row(children: [
                Expanded(child: _numField(t, _c1, 'طول الموجة λ (م)', hint: '2.5')),
                const SizedBox(width: 8),
                Expanded(child: _numField(t, _c2, 'التردد f (Hz)', hint: '100')),
              ]),
              _resultBox(t, 'سرعة الموجة v = ${(lam * freq).toStringAsFixed(2)} m/s'),
            ],
          ),
        ),
        _card(
          t,
          title: 'الثوابت الفيزيائية الأساسية',
          icon: Icons.auto_awesome_rounded,
          child: const Column(
            children: [
              _RefRow('سرعة الضوء c', '3.0 × 10⁸ m/s'),
              _RefRow('ثابت بلانك h', '6.626 × 10⁻³⁴ J·s'),
              _RefRow('تسارع الجاذبية g', '9.81 m/s²'),
              _RefRow('عدد أفوغادرو NA', '6.022 × 10²³ mol⁻¹'),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== 12. كلية العلوم ====================
  Widget _buildScience(FacultyThemeData t) => Column(
        children: [
          _buildChemistry(t),
          _buildPhysics(t),
        ],
      );

  // ==================== 13. اللغة العربية ====================
  Widget _buildArabic(FacultyThemeData t) => _card(
        t,
        title: 'دليل البحور الشعرية وتفعيلاتها الأساسية',
        icon: Icons.menu_book_rounded,
        child: const Column(
          children: [
            _RefRow('الطويل', 'فعولن مفاعيلن فعولن مفاعلن'),
            _RefRow('الكامل', 'متفاعلن متفاعلن متفاعلن'),
            _RefRow('البسيط', 'مستفعلن فاعلن مستفعلن فاعلن'),
            _RefRow('الوافر', 'مفاعلتن مفاعلتن فعولن'),
            _RefRow('المتقارب', 'فعولن فعولن فعولن فعولن'),
          ],
        ),
      );

  // ==================== 14. اللغة الإنجليزية ====================
  Widget _buildEnglish(FacultyThemeData t) => _card(
        t,
        title: 'ملخّص الأزمنة الإنجليزية (Quick Tenses)',
        icon: Icons.translate_rounded,
        child: const Column(
          children: [
            _RefRow('Present Simple', 'V1 / V1+s — I study daily'),
            _RefRow('Present Continuous', 'am/is/are + V-ing — I am studying'),
            _RefRow('Present Perfect', 'have/has + V3 — I have studied'),
            _RefRow('Past Simple', 'V2 — I studied yesterday'),
            _RefRow('Future Simple', 'will + V1 — I will study'),
          ],
        ),
      );

  // ==================== 15. اللغة الفرنسية ====================
  Widget _buildFrench(FacultyThemeData t) => _card(
        t,
        title: 'تصريف الأفعال الشاذة الأساسية (Présent)',
        icon: Icons.language_rounded,
        child: const Column(
          children: [
            _RefRow('Être (يكون)', 'je suis, tu es, il est, nous sommes, vous êtes, ils sont'),
            _RefRow('Avoir (يملك)', 'j’ai, tu as, il a, nous avons, vous avez, ils ont'),
            _RefRow('Aller (يذهب)', 'je vais, tu vas, il va, nous allons, vous allez, ils vont'),
            _RefRow('Faire (يفعل)', 'je fais, tu fais, il fait, nous faisons, vous faites, ils font'),
          ],
        ),
      );

  // ==================== 16. كلية الحقوق ====================
  Widget _buildLaw(FacultyThemeData t) => _card(
        t,
        title: 'دليل المهل القانونية ومراحل الدعوى',
        icon: Icons.gavel_rounded,
        child: const Column(
          children: [
            _RefRow('1. التثبت من الاختصاص', 'النوعي والمكاني قبل رفع الدعوى'),
            _RefRow('2. قيد الدعوى والتبليغ', 'تسديد الرسوم وتبليغ الخصم أصولاً'),
            _RefRow('3. تبادل اللوائح والبيّنات', 'المستندات، الشهود، اليمين، الخبرة'),
            _RefRow('4. المرافعة وإصدار الحكم', 'ختم باب المرافعة والنطق بالقرار'),
            _RefRow('5. الطعن والتنفيذ', 'مراعاة المهل القانونية للاعتراض والاستئناف'),
          ],
        ),
      );

  // ==================== 17. الاقتصاد والتجارة ====================
  Widget _buildEconomics(FacultyThemeData t) {
    final p = _d(_c1, 1000);
    final r = _d(_c2, 10) / 100.0;
    final years = _d(_c3, 3);
    final fv = p * math.pow(1 + r, years);
    return _card(
      t,
      title: 'حاسبة الفائدة المركّبة ونقطة النمو',
      icon: Icons.calculate_rounded,
      child: Column(
        children: [
          Row(children: [
            Expanded(child: _numField(t, _c1, 'رأس المال (\$)', hint: '1000')),
            const SizedBox(width: 8),
            Expanded(child: _numField(t, _c2, 'الفائدة %', hint: '10')),
            const SizedBox(width: 8),
            Expanded(child: _numField(t, _c3, 'السنوات', hint: '3')),
          ]),
          _resultBox(
            t,
            'القيمة المستقبلية: \$${fv.toStringAsFixed(2)}\nصافي الأرباح المركّبة: \$${(fv - p).toStringAsFixed(2)}',
          ),
        ],
      ),
    );
  }

  // ==================== 18. التاريخ ====================
  Widget _buildHistory(FacultyThemeData t) => _card(
        t,
        title: 'الخط الزمني للحقب التاريخية الكبرى',
        icon: Icons.history_edu_rounded,
        child: const Column(
          children: [
            _RefRow('العصور القديمة', 'من اختراع الكتابة حتى سقوط روما (476 م)'),
            _RefRow('العصور الوسطى', 'من 476 م حتى فتح القسطنطينية (1453 م)'),
            _RefRow('العصور الحديثة', 'من 1453 م حتى الثورة الفرنسية (1789 م)'),
            _RefRow('التاريخ المعاصر', 'من 1789 م وحتى اليوم'),
          ],
        ),
      );

  // ==================== 19. الجغرافيا ====================
  Widget _buildGeography(FacultyThemeData t) {
    final lonDiff = _d(_c1, 30);
    final hours = lonDiff / 15.0;
    final km = lonDiff.abs() * 111.32;
    return _card(
      t,
      title: 'حاسبة فرق التوقيت والمسافة بين خطوط الطول',
      icon: Icons.public_rounded,
      child: Column(
        children: [
          _numField(t, _c1, 'الفرق بدرجات خط الطول (°)', hint: '30'),
          _resultBox(
            t,
            'فرق التوقيت الزمني: ${hours.toStringAsFixed(2)} ساعة\nالمسافة التقريبية عند خط الاستواء: ${km.toStringAsFixed(1)} كم',
          ),
        ],
      ),
    );
  }

  // ==================== 20. الفلسفة ====================
  Widget _buildPhilosophy(FacultyThemeData t) => _card(
        t,
        title: 'دليل المدارس الفلسفية الكبرى وأبرز روادها',
        icon: Icons.psychology_alt_rounded,
        child: const Column(
          children: [
            _RefRow('المثالية', 'أفلاطون • كانط • هيغل'),
            _RefRow('الواقعية والتجريبية', 'أرسطو • جون لوك • ديفيد هيوم'),
            _RefRow('العقلانية', 'ديكارت • سبينوزا • لايبنتز'),
            _RefRow('الوجودية', 'كيركغارد • سارتر • هايدغر'),
          ],
        ),
      );

  // ==================== 21. الإرشاد النفسي ====================
  Widget _buildCounseling(FacultyThemeData t) {
    final tip = _stressScore <= 2
        ? 'مستوى توترك منخفض — استمر على جدولك المتوازن.'
        : _stressScore <= 3.5
            ? 'توتر متوسط طبيعي — خصّص فترات استراحة قصيرة كل 25 دقيقة.'
            : 'توتر مرتفع — استخدم تقنية التنفّس 4-7-8 وقسّم المهام لخطوات صغيرة.';
    return _card(
      t,
      title: 'مؤشر تنظيم التوتر الدراسي الذاتي',
      icon: Icons.self_improvement_rounded,
      child: Column(
        children: [
          Slider(
            value: _stressScore,
            min: 1,
            max: 5,
            divisions: 4,
            activeColor: t.primary,
            label: '${_stressScore.round()} / 5',
            onChanged: (v) => setState(() => _stressScore = v),
          ),
          _resultBox(t, 'الدرجة: ${_stressScore.round()} / 5\n$tip'),
        ],
      ),
    );
  }

  Widget _buildGeneral(FacultyThemeData t) => _card(
        t,
        title: 'أدوات المذاكرة السريعة — ${widget.faculty}',
        icon: Icons.school_rounded,
        child: const Text(
          'يمكنك استخدام المخطط الدراسي الذكي والمهام اليومية ومؤقّت بومودورو في التبويبات المجاورة لتنظيم دراستك.',
          style: TextStyle(fontSize: 12.5, height: 1.6),
        ),
      );
}

class _RefRow extends StatelessWidget {
  final String title;
  final String value;
  const _RefRow(this.title, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.03),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
          const SizedBox(width: 8),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 11.5, height: 1.4))),
        ],
      ),
    );
  }
}
