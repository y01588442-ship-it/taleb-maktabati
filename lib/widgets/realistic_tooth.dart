import 'dart:math' as math;
import 'package:flutter/material.dart';

/// ألوان وثوابت محلية مستقلة لمخطط الأسنان داخل كلية طب الأسنان (مكتبتي)
class AppColors {
  static const ivory = Color(0xFF11151C);
  static const card = Color(0xFF18202B);
  static const obsidian = Color(0xFF0E141D);
  static const gold = Color(0xFF38BDF8);
  static const goldSoft = Color(0xFF172838);
  static const goldText = Color(0xFF7DD3FC);
  static const border = Color(0xFF2B3A4D);
  static const muted = Color(0xFF94A3B8);
  static const emerald = Color(0xFF10B981);
  static const rose = Color(0xFFF43F5E);
  static const iceCyan = Color(0xFF38BDF8);
  static const silverText = Color(0xFFE2E8F0);
}

class ToothProcMeta {
  final String key;
  final String label;
  final Color bg;
  final Color stroke;
  final bool custom;
  const ToothProcMeta({
    required this.key,
    required this.label,
    required this.bg,
    required this.stroke,
    this.custom = false,
  });
}

const List<ToothProcMeta> kBuiltInProcedures = [
  ToothProcMeta(key: 'healthy', label: 'سليم', bg: Color(0xFFFFFDF9), stroke: Color(0xFF6E7A78)),
  ToothProcMeta(key: 'caries', label: 'نخر / تسوس', bg: Color(0xFFFEF2F2), stroke: Color(0xFFDC2626)),
  ToothProcMeta(key: 'filling', label: 'حشوة', bg: Color(0xFFEFF6FF), stroke: Color(0xFF2563EB)),
  ToothProcMeta(key: 'post_core', label: 'وتد حشوة', bg: Color(0xFFEDE9FE), stroke: Color(0xFF6D28D9)),
  ToothProcMeta(key: 'rct', label: 'علاج عصب', bg: Color(0xFFF5F3FF), stroke: Color(0xFF7C3AED)),
  ToothProcMeta(key: 'retreat', label: 'إعادة معالجة', bg: Color(0xFFFCE7F3), stroke: Color(0xFFBE185D)),
  ToothProcMeta(key: 'crown', label: 'تاج / تلبيس', bg: Color(0xFFFFFBEB), stroke: Color(0xFFB45309)),
  ToothProcMeta(key: 'crown_porcelain', label: 'تاج خزفي', bg: Color(0xFFFEF3C7), stroke: Color(0xFFD97706)),
  ToothProcMeta(key: 'crown_zircon', label: 'تاج زيركون', bg: Color(0xFFF1F5F9), stroke: Color(0xFF475569)),
  ToothProcMeta(key: 'denture', label: 'تعويضات متحركة', bg: Color(0xFFE0F2FE), stroke: Color(0xFF0369A1)),
  ToothProcMeta(key: 'extract', label: 'قلع / مفقود', bg: Color(0xFFE8E4DA), stroke: Color(0xFF475569)),
  ToothProcMeta(key: 'implant', label: 'زراعة', bg: Color(0xFFECFDF5), stroke: Color(0xFF059669)),
  ToothProcMeta(key: 'scaling', label: 'تنظيف لثة', bg: Color(0xFFECFEFF), stroke: Color(0xFF0284C7)),
];


/// نوع السن تشريحياً حسب الترقيم العالمي (1 ← 32)
enum ToothKind { molar, premolar, canine, incisor }

/// معلومات تشريحية سريعة للسن (علوي/سفلي + نوع السن + عدد الجذور)
class ToothAnatomy {
  final int number;
  final bool isUpper;
  final ToothKind kind;
  final int rootCount;
  final String label;

  const ToothAnatomy({
    required this.number,
    required this.isUpper,
    required this.kind,
    required this.rootCount,
    required this.label,
  });

  static ToothAnatomy of(int n) {
    final isUpper = n >= 1 && n <= 16;
    ToothKind kind;
    int roots;
    String label;
    if (const [1, 2, 3, 14, 15, 16, 17, 18, 19, 30, 31, 32].contains(n)) {
      kind = ToothKind.molar;
      roots = isUpper ? 3 : 2;
      label = 'ضرس';
    } else if (const [4, 5, 12, 13, 20, 21, 28, 29].contains(n)) {
      kind = ToothKind.premolar;
      roots = const [5, 12].contains(n) ? 2 : 1;
      label = 'ضاحك';
    } else if (const [6, 11, 22, 27].contains(n)) {
      kind = ToothKind.canine;
      roots = 1;
      label = 'ناب';
    } else {
      kind = ToothKind.incisor;
      roots = 1;
      label = 'قاطع';
    }
    return ToothAnatomy(
      number: n,
      isUpper: isUpper,
      kind: kind,
      rootCount: roots,
      label: label,
    );
  }
}

/// ويدجت سن تشريحي واقعي يعرض عدة إجراءات متراكبة فوق السن في نفس الوقت
class RealisticToothWidget extends StatelessWidget {
  final int number;
  final List<String> statuses;
  final List<ToothProcMeta> allProcedures;
  final bool selected;
  final double width;
  final double height;
  final bool showNumber;

  const RealisticToothWidget({
    super.key,
    required this.number,
    required this.statuses,
    required this.allProcedures,
    this.selected = false,
    this.width = 40,
    this.height = 66,
    this.showNumber = true,
  });

  @override
  Widget build(BuildContext context) {
    final anatomy = ToothAnatomy.of(number);
    final active = statuses.where((s) => s.isNotEmpty && s != 'healthy').toList();
    final isExtracted = active.contains('extract');

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: selected ? AppColors.obsidian.withOpacity(0.10) : Colors.transparent,
              border: selected
                  ? Border.all(color: AppColors.gold, width: 2.0)
                  : null,
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppColors.gold.withOpacity(0.35),
                        blurRadius: 8,
                        spreadRadius: 0.5,
                      ),
                    ]
                  : null,
            ),
            child: CustomPaint(
              painter: _RealisticToothPainter(
                anatomy: anatomy,
                statuses: active,
                allProcedures: allProcedures,
              ),
            ),
          ),
          if (showNumber)
            Positioned(
              top: anatomy.isUpper ? 1 : null,
              bottom: anatomy.isUpper ? null : 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 0.5),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.obsidian
                      : isExtracted
                          ? const Color(0xFF94A3B8).withOpacity(0.20)
                          : AppColors.card.withOpacity(0.86),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: width < 44 ? 8.5 : 10.5,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                    color: selected
                        ? const Color(0xFF38BDF8)
                        : isExtracted
                            ? const Color(0xFF64748B)
                            : AppColors.obsidian,
                  ),
                ),
              ),
            ),
          if (selected)
            Positioned(
              top: -4,
              left: -4,
              child: Container(
                width: 14,
                height: 14,
                decoration: const BoxDecoration(
                  color: AppColors.silverText,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, size: 9, color: Color(0xFF38BDF8)),
              ),
            )
          else if (active.length > 1)
            Positioned(
              top: -4,
              right: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.silverText,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: const Color(0xFF38BDF8), width: 1),
                ),
                child: Text(
                  '${active.length}',
                  style: const TextStyle(
                    fontSize: 7.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF38BDF8),
                    height: 1.0,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RealisticToothPainter extends CustomPainter {
  final ToothAnatomy anatomy;
  final List<String> statuses;
  final List<ToothProcMeta> allProcedures;

  _RealisticToothPainter({
    required this.anatomy,
    required this.statuses,
    required this.allProcedures,
  });

  bool _has(String key) => statuses.contains(key);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.save();
    // نرسم السن بوضعية افتراضية: الجذور للأعلى والتاج للأسفل (فك علوي)،
    // وإذا كان سناً سفلياً نقلبه عمودياً ليصبح التاج للأعلى والجذور للأسفل.
    if (!anatomy.isUpper) {
      canvas.translate(0, h);
      canvas.scale(1, -1);
    }

    final isExtracted = _has('extract');
    final hasImplant = _has('implant');
    final hasCrown = _has('crown');
    final hasPorcelain = _has('crown_porcelain');
    final hasZircon = _has('crown_zircon');
    final hasRct = _has('rct');
    final hasRetreat = _has('retreat');
    final hasPost = _has('post_core');
    final hasCaries = _has('caries');
    final hasFilling = _has('filling');
    final hasDenture = _has('denture');
    final hasScaling = _has('scaling');

    // أبعاد مرجعية داخل إطار الرسم (تراعي مكان رقم السن في الأعلى)
    final topPad = h * 0.14;
    final botPad = h * 0.05;
    final usableH = h - topPad - botPad;
    final rootTop = topPad;
    final neckY = topPad + usableH * 0.50;
    final crownBot = h - botPad;
    final cx = w / 2;

    final crownHalfW = _crownHalfWidth(w);
    final neckHalfW = crownHalfW * _neckRatio();

    final crownPath = _buildCrownPath(cx, neckY, crownBot, crownHalfW, neckHalfW);
    final rootPaths = _buildRootPaths(cx, rootTop, neckY, neckHalfW);

    // 1) خط اللثة الخلفي الناعم (Gingival ridge)
    final gumRect = Rect.fromLTWH(w * 0.04, rootTop - h * 0.02, w * 0.92, (neckY - rootTop) + h * 0.08);
    final gumPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFE7B8B5).withOpacity(0.18),
          const Color(0xFFE3A5A1).withOpacity(0.42),
          const Color(0xFFD98F8B).withOpacity(0.26),
        ],
      ).createShader(gumRect);
    canvas.drawRRect(RRect.fromRectAndRadius(gumRect, Radius.circular(w * 0.25)), gumPaint);

    // 2) حالة القلع / غير موجود: يختفي السن تماماً ويظهر مكان فارغ بخط متقطع
    if (isExtracted) {
      _drawEmptySocket(canvas, cx, neckY, crownBot, rootTop, crownHalfW, neckHalfW, crownPath, rootPaths, hasImplant);
      if (hasImplant) {
        _drawImplantFixture(canvas, cx, rootTop, neckY, crownBot, crownHalfW, neckHalfW, hasCrown || hasPorcelain || hasZircon);
        if (hasCrown || hasPorcelain || hasZircon) {
          _drawCrownOverlay(canvas, crownPath, cx, neckY, crownBot, crownHalfW, hasGold: hasCrown, hasPorcelain: hasPorcelain, hasZircon: hasZircon);
        }
      }
      if (hasDenture) {
        _drawDentureClasp(canvas, cx, neckY, neckHalfW, crownHalfW);
      }
      _drawCustomBadges(canvas, w, neckY, crownBot);
      canvas.restore();
      return;
    }

    // 3) رسم الجذور الطبيعية بتدرج العاج/الملاط
    final rootRect = Rect.fromLTRB(cx - crownHalfW, rootTop, cx + crownHalfW, neckY + 2);
    final rootFill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: const [
          Color(0xFFCBBBA0),
          Color(0xFFEEE3C8),
          Color(0xFFE5D7B7),
          Color(0xFFBFA98A),
        ],
      ).createShader(rootRect);
    final rootStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.9, w * 0.024)
      ..color = const Color(0xFF8C7759).withOpacity(0.85);

    for (final rp in rootPaths) {
      canvas.drawPath(rp, rootFill);
      canvas.drawPath(rp, rootStroke);
    }

    // 4) إذا وُجدت زراعة بدون قلع: نرسم البرغي المعدني فوق منطقة الجذر
    if (hasImplant) {
      _drawImplantFixture(canvas, cx, rootTop, neckY, crownBot, crownHalfW, neckHalfW, false);
    }

    // 5) علاج العصب (RCT) وإعادة المعالجة والوتد داخل الأقنية الجذرية
    if (hasRct || hasRetreat || hasPost) {
      _drawRootCanals(
        canvas,
        cx,
        rootTop,
        neckY,
        crownBot,
        neckHalfW,
        hasRct: hasRct,
        hasRetreat: hasRetreat,
        hasPost: hasPost,
        w: w,
      );
    }

    // 6) رسم التاج الطبيعي بمينا السن الواقعي وتظليله ثلاثي الأبعاد
    final crownRect = Rect.fromLTRB(cx - crownHalfW, neckY - 2, cx + crownHalfW, crownBot);
    // ظل خفيف أسفل التاج
    canvas.save();
    canvas.translate(0, 1.2);
    canvas.drawPath(crownPath, Paint()..color = const Color(0xFF0284C7).withOpacity(0.10));
    canvas.restore();

    final crownFill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: const [
          Color(0xFFDCE4EE),
          Color(0xFFFFFFFF),
          Color(0xFFF1F5F9),
          Color(0xFFCBD5E1),
        ],
        stops: const [0.0, 0.34, 0.72, 1.0],
      ).createShader(crownRect);

    canvas.drawPath(crownPath, crownFill);

    // شقوق سطح المضغ للأضراس والضواحك
    if (anatomy.kind == ToothKind.molar || anatomy.kind == ToothKind.premolar) {
      _drawOcclusalFissures(canvas, cx, neckY, crownBot, crownHalfW);
    }

    // لمعة المينا الطبيعية (specular enamel highlight)
    final highlightPath = Path()
      ..moveTo(cx - crownHalfW * 0.45, neckY + (crownBot - neckY) * 0.16)
      ..quadraticBezierTo(
        cx - crownHalfW * 0.52,
        neckY + (crownBot - neckY) * 0.48,
        cx - crownHalfW * 0.25,
        neckY + (crownBot - neckY) * 0.70,
      );
    canvas.drawPath(
      highlightPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, w * 0.045)
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withOpacity(0.75),
    );

    // حد التاج الخارجي
    canvas.drawPath(
      crownPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, w * 0.028)
        ..color = const Color(0xFF64748B).withOpacity(0.90),
    );

    // 7) تلبيسات التيجان (ذهبي / خزفي / زيركون) تغطي التاج بملمس معدني أو لؤلؤي حقيقي
    if (hasCrown || hasPorcelain || hasZircon) {
      _drawCrownOverlay(
        canvas,
        crownPath,
        cx,
        neckY,
        crownBot,
        crownHalfW,
        hasGold: hasCrown,
        hasPorcelain: hasPorcelain,
        hasZircon: hasZircon,
      );
    }

    // 8) تنظيف اللثة (موجة مائية زمردية-سماوية عند عنق السن)
    if (hasScaling) {
      _drawScalingWave(canvas, cx, neckY, neckHalfW, crownHalfW);
    }

    // 9) حشوة تجميلية أو أملغم (تظهر على سطح التاج)
    if (hasFilling) {
      _drawFillingOverlay(canvas, cx, neckY, crownBot, crownHalfW);
    }

    // 10) نخر / تسوس (حفرة بنية-حمراء غير منتظمة فوق سطح التاج حتى بوجود حشوة أو تاج)
    if (hasCaries) {
      _drawCariesOverlay(canvas, cx, neckY, crownBot, crownHalfW, shiftAside: hasFilling);
    }

    // 11) تعويضات متحركة (طوق ومشبك معدني عند عنق السن)
    if (hasDenture) {
      _drawDentureClasp(canvas, cx, neckY, neckHalfW, crownHalfW);
    }

    // 12) الإجراءات المخصصة التي يضيفها الدكتور لاحقاً
    _drawCustomBadges(canvas, w, neckY, crownBot);

    canvas.restore();
  }

  double _crownHalfWidth(double w) {
    switch (anatomy.kind) {
      case ToothKind.molar:
        return w * 0.41;
      case ToothKind.premolar:
        return w * 0.34;
      case ToothKind.canine:
        return w * 0.31;
      case ToothKind.incisor:
        return (const [8, 9].contains(anatomy.number)) ? w * 0.33 : w * 0.28;
    }
  }

  double _neckRatio() {
    switch (anatomy.kind) {
      case ToothKind.molar:
        return 0.78;
      case ToothKind.premolar:
        return 0.70;
      case ToothKind.canine:
        return 0.68;
      case ToothKind.incisor:
        return 0.72;
    }
  }

  Path _buildCrownPath(double cx, double neckY, double crownBot, double ch, double nh) {
    final p = Path();
    final midY = neckY + (crownBot - neckY) * 0.56;
    if (anatomy.kind == ToothKind.molar) {
      p.moveTo(cx - nh, neckY);
      p.cubicTo(cx - ch * 1.05, neckY + (midY - neckY) * 0.5, cx - ch * 1.04, crownBot - (crownBot - midY) * 0.3, cx - ch * 0.62, crownBot - 1.5);
      p.quadraticBezierTo(cx - ch * 0.32, crownBot + 1.8, cx, crownBot - 2.6);
      p.quadraticBezierTo(cx + ch * 0.32, crownBot + 1.8, cx + ch * 0.62, crownBot - 1.5);
      p.cubicTo(cx + ch * 1.04, crownBot - (crownBot - midY) * 0.3, cx + ch * 1.05, neckY + (midY - neckY) * 0.5, cx + nh, neckY);
    } else if (anatomy.kind == ToothKind.premolar) {
      p.moveTo(cx - nh, neckY);
      p.cubicTo(cx - ch * 1.05, midY * 0.99, cx - ch * 0.95, crownBot - 2, cx - ch * 0.42, crownBot - 1.2);
      p.quadraticBezierTo(cx - ch * 0.16, crownBot + 1.6, cx, crownBot - 2.0);
      p.quadraticBezierTo(cx + ch * 0.16, crownBot + 1.6, cx + ch * 0.42, crownBot - 1.2);
      p.cubicTo(cx + ch * 0.95, crownBot - 2, cx + ch * 1.05, midY * 0.99, cx + nh, neckY);
    } else if (anatomy.kind == ToothKind.canine) {
      p.moveTo(cx - nh, neckY);
      p.cubicTo(cx - ch * 1.05, midY, cx - ch * 0.80, crownBot - 4, cx, crownBot + 1.2);
      p.cubicTo(cx + ch * 0.80, crownBot - 4, cx + ch * 1.05, midY, cx + nh, neckY);
    } else {
      p.moveTo(cx - nh, neckY);
      p.cubicTo(cx - ch * 0.96, midY, cx - ch * 0.95, crownBot - 2.0, cx - ch * 0.66, crownBot - 0.5);
      p.quadraticBezierTo(cx, crownBot + 0.8, cx + ch * 0.66, crownBot - 0.5);
      p.cubicTo(cx + ch * 0.95, crownBot - 2.0, cx + ch * 0.96, midY, cx + nh, neckY);
    }
    p.quadraticBezierTo(cx, neckY - 3.0, cx - nh, neckY);
    p.close();
    return p;
  }

  List<Path> _buildRootPaths(double cx, double rootTop, double neckY, double nh) {
    final paths = <Path>[];
    final rh = neckY - rootTop;
    if (anatomy.rootCount == 3) {
      // جذر أوسط (حنكي) خلف الجذرين
      paths.add(Path()
        ..moveTo(cx - nh * 0.34, neckY + 1)
        ..quadraticBezierTo(cx - nh * 0.25, rootTop + rh * 0.22, cx, rootTop - 1)
        ..quadraticBezierTo(cx + nh * 0.25, rootTop + rh * 0.22, cx + nh * 0.34, neckY + 1)
        ..close());
      // جذر أيسر
      paths.add(Path()
        ..moveTo(cx - nh * 0.96, neckY + 1)
        ..cubicTo(cx - nh * 0.92, rootTop + rh * 0.38, cx - nh * 0.72, rootTop + rh * 0.14, cx - nh * 0.60, rootTop + 2)
        ..quadraticBezierTo(cx - nh * 0.36, rootTop + rh * 0.22, cx - nh * 0.16, neckY + 1)
        ..close());
      // جذر أيمن
      paths.add(Path()
        ..moveTo(cx + nh * 0.96, neckY + 1)
        ..cubicTo(cx + nh * 0.92, rootTop + rh * 0.38, cx + nh * 0.72, rootTop + rh * 0.14, cx + nh * 0.60, rootTop + 2)
        ..quadraticBezierTo(cx + nh * 0.36, rootTop + rh * 0.22, cx + nh * 0.16, neckY + 1)
        ..close());
    } else if (anatomy.rootCount == 2) {
      paths.add(Path()
        ..moveTo(cx - nh * 0.94, neckY + 1)
        ..cubicTo(cx - nh * 0.90, rootTop + rh * 0.36, cx - nh * 0.62, rootTop + rh * 0.08, cx - nh * 0.48, rootTop + 1.5)
        ..quadraticBezierTo(cx - nh * 0.20, rootTop + rh * 0.32, cx - nh * 0.02, neckY + 1)
        ..close());
      paths.add(Path()
        ..moveTo(cx + nh * 0.94, neckY + 1)
        ..cubicTo(cx + nh * 0.90, rootTop + rh * 0.36, cx + nh * 0.62, rootTop + rh * 0.08, cx + nh * 0.48, rootTop + 1.5)
        ..quadraticBezierTo(cx + nh * 0.20, rootTop + rh * 0.32, cx + nh * 0.02, neckY + 1)
        ..close());
    } else {
      final tipShift = anatomy.kind == ToothKind.canine ? -1.5 : 0.0;
      paths.add(Path()
        ..moveTo(cx - nh * 0.88, neckY + 1)
        ..cubicTo(cx - nh * 0.78, rootTop + rh * 0.38, cx - nh * 0.26 + tipShift, rootTop + rh * 0.06, cx + tipShift, rootTop + 0.5)
        ..cubicTo(cx + nh * 0.26 + tipShift, rootTop + rh * 0.06, cx + nh * 0.78, rootTop + rh * 0.38, cx + nh * 0.88, neckY + 1)
        ..close());
    }
    return paths;
  }

  void _drawEmptySocket(
    Canvas canvas,
    double cx,
    double neckY,
    double crownBot,
    double rootTop,
    double ch,
    double nh,
    Path crownPath,
    List<Path> rootPaths,
    bool hasImplant,
  ) {
    // فراغ لثوي غائر يوضح أن السن مقلوع / مفقود فعلياً
    final socketRect = Rect.fromCenter(center: Offset(cx, neckY + 2), width: nh * 2.1, height: (crownBot - neckY) * 0.38);
    canvas.drawOval(
      socketRect,
      Paint()
        ..color = hasImplant
            ? const Color(0xFFD1FAE5).withOpacity(0.5)
            : const Color(0xFFB5A99A).withOpacity(0.28),
    );
    if (!hasImplant) {
      // رسم محيط خفيف متقطع للشبح فقط ليميز مكان السن الفارغ
      final dashPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0xFF94A3B8).withOpacity(0.55);
      _drawDashedPath(canvas, crownPath, dashPaint, dash: 2.6, gap: 2.4);

      // علامة إزالة رقيقة داخل الفراغ
      final xSize = ch * 0.36;
      final cy = neckY + (crownBot - neckY) * 0.52;
      final xp = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF64748B).withOpacity(0.65);
      canvas.drawLine(Offset(cx - xSize, cy - xSize), Offset(cx + xSize, cy + xSize), xp);
      canvas.drawLine(Offset(cx + xSize, cy - xSize), Offset(cx - xSize, cy + xSize), xp);
    }
  }

  void _drawOcclusalFissures(Canvas canvas, double cx, double neckY, double crownBot, double ch) {
    final cy = neckY + (crownBot - neckY) * 0.58;
    final fp = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF9C8B70).withOpacity(0.42);
    canvas.drawLine(Offset(cx - ch * 0.48, cy), Offset(cx + ch * 0.48, cy), fp);
    canvas.drawLine(Offset(cx, cy - ch * 0.25), Offset(cx, cy + ch * 0.30), fp);
  }

  void _drawCrownOverlay(
    Canvas canvas,
    Path crownPath,
    double cx,
    double neckY,
    double crownBot,
    double ch, {
    required bool hasGold,
    required bool hasPorcelain,
    required bool hasZircon,
  }) {
    final rect = Rect.fromLTRB(cx - ch, neckY - 2, cx + ch, crownBot);
    List<Color> colors;
    Color rim;
    if (hasZircon) {
      colors = const [Color(0xFFCBD5E1), Color(0xFFFFFFFF), Color(0xFFE2E8F0), Color(0xFF94A3B8)];
      rim = const Color(0xFF475569);
    } else if (hasPorcelain) {
      colors = const [Color(0xFFF59E0B), Color(0xFFFEF3C7), Color(0xFFFDE68A), Color(0xFFB45309)];
      rim = const Color(0xFF92400E);
    } else {
      colors = const [Color(0xFFB08435), Color(0xFFF6E6B8), Color(0xFFD6B164), Color(0xFF8C6320)];
      rim = const Color(0xFF785317);
    }
    canvas.drawPath(
      crownPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: colors,
          stops: const [0.0, 0.32, 0.68, 1.0],
        ).createShader(rect),
    );
    // لمعة التاج الاصطناعي
    canvas.drawPath(
      Path()
        ..moveTo(cx - ch * 0.48, neckY + (crownBot - neckY) * 0.18)
        ..quadraticBezierTo(cx - ch * 0.56, neckY + (crownBot - neckY) * 0.48, cx - ch * 0.22, neckY + (crownBot - neckY) * 0.72),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withOpacity(0.85),
    );
    // حافة العنق للتاج
    canvas.drawPath(
      crownPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = rim,
    );
  }

  void _drawRootCanals(
    Canvas canvas,
    double cx,
    double rootTop,
    double neckY,
    double crownBot,
    double nh, {
    required bool hasRct,
    required bool hasRetreat,
    required bool hasPost,
    required double w,
  }) {
    final pulpY = neckY + (crownBot - neckY) * 0.28;
    final canalColor = hasRetreat ? const Color(0xFFBE185D) : const Color(0xFF7C3AED);
    final canalPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.3, w * 0.042)
      ..strokeCap = StrokeCap.round
      ..color = canalColor;

    final tips = <Offset>[];
    if (anatomy.rootCount == 3) {
      tips.addAll([
        Offset(cx - nh * 0.56, rootTop + 5),
        Offset(cx, rootTop + 3),
        Offset(cx + nh * 0.56, rootTop + 5),
      ]);
    } else if (anatomy.rootCount == 2) {
      tips.addAll([
        Offset(cx - nh * 0.44, rootTop + 5),
        Offset(cx + nh * 0.44, rootTop + 5),
      ]);
    } else {
      tips.add(Offset(cx, rootTop + 4));
    }

    if (hasRct || hasRetreat) {
      for (final tip in tips) {
        final cp = Path()
          ..moveTo(cx, pulpY)
          ..quadraticBezierTo((cx + tip.dx) / 2, neckY - 3, tip.dx, tip.dy);
        if (hasRetreat && !hasRct) {
          _drawDashedPath(canvas, cp, canalPaint, dash: 2.2, gap: 1.6);
        } else {
          canvas.drawPath(cp, canalPaint);
        }
        if (hasRetreat) {
          canvas.drawCircle(
            tip,
            2.6,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0
              ..color = const Color(0xFFBE185D),
          );
        }
      }
      // حجرة اللب
      canvas.drawCircle(Offset(cx, pulpY), math.max(2.0, w * 0.055), Paint()..color = canalColor);
    }

    if (hasPost) {
      // وتد معدني مائل داخل القناة الرئيسية + بناء قلب الحشوة
      final postEnd = Offset(cx, rootTop + (neckY - rootTop) * 0.42);
      final postPaint = Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF4C1D95), Color(0xFFC4B5FD), Color(0xFF5B21B6)],
        ).createShader(Rect.fromCenter(center: Offset(cx, neckY), width: 6, height: 18));
      final postPath = Path()
        ..moveTo(cx - 2.2, pulpY + 1)
        ..lineTo(postEnd.dx - 0.8, postEnd.dy)
        ..lineTo(postEnd.dx + 0.8, postEnd.dy)
        ..lineTo(cx + 2.2, pulpY + 1)
        ..close();
      canvas.drawPath(postPath, postPaint);
      // بناء قلب الحشوة (core buildup)
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, pulpY + 1.5), width: nh * 0.9, height: 4.8),
          const Radius.circular(1.5),
        ),
        Paint()..color = const Color(0xFF6D28D9).withOpacity(0.85),
      );
    }
  }

  void _drawImplantFixture(
    Canvas canvas,
    double cx,
    double rootTop,
    double neckY,
    double crownBot,
    double ch,
    double nh,
    bool hasProstheticCrown,
  ) {
    final screwW = math.max(6.5, nh * 0.92);
    final screwTop = rootTop + 3;
    final screwBot = neckY + 1;
    final rect = Rect.fromLTRB(cx - screwW / 2, screwTop, cx + screwW / 2, screwBot);

    // هالة خفيفة تدل على الاندماج العظمي
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.inflate(1.8), const Radius.circular(4)),
      Paint()..color = const Color(0xFF059669).withOpacity(0.20),
    );

    // جسم البرغي التيتانيوم
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(2.5)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF475569), Color(0xFFE2E8F0), Color(0xFF64748B), Color(0xFF334155)],
        ).createShader(rect),
    );

    // أسنان البرغي الحلزونية (Threads)
    final tp = Paint()
      ..strokeWidth = 1.15
      ..color = const Color(0xFF0F172A).withOpacity(0.65);
    const steps = 5;
    for (int i = 1; i < steps; i++) {
      final y = screwTop + (screwBot - screwTop) * (i / steps);
      canvas.drawLine(Offset(cx - screwW * 0.62, y - 0.8), Offset(cx + screwW * 0.62, y + 0.8), tp);
    }

    // دعامة الزراعة (Abutment) إذا لم يكن هناك تاج فوقها
    if (!hasProstheticCrown) {
      final abut = Rect.fromCenter(center: Offset(cx, neckY + 4.5), width: screwW * 1.18, height: 5.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(abut, const Radius.circular(1.5)),
        Paint()..color = const Color(0xFF059669),
      );
    }
  }

  void _drawFillingOverlay(Canvas canvas, double cx, double neckY, double crownBot, double ch) {
    final cy = neckY + (crownBot - neckY) * 0.56;
    final fw = ch * 0.78;
    final fh = (crownBot - neckY) * 0.42;
    final r = Rect.fromCenter(center: Offset(cx, cy), width: fw, height: fh);
    final p = Path()
      ..moveTo(r.left, r.center.dy)
      ..quadraticBezierTo(r.left + fw * 0.25, r.top - 1, r.center.dx, r.top + 1.2)
      ..quadraticBezierTo(r.right - fw * 0.2, r.top, r.right, r.center.dy)
      ..quadraticBezierTo(r.right - fw * 0.22, r.bottom + 0.8, r.center.dx, r.bottom - 1)
      ..quadraticBezierTo(r.left + fw * 0.22, r.bottom, r.left, r.center.dy)
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF93C5FD), Color(0xFF2563EB), Color(0xFF1D4ED8)],
        ).createShader(r),
    );
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0xFF1E3A8A),
    );
  }

  void _drawCariesOverlay(Canvas canvas, double cx, double neckY, double crownBot, double ch, {required bool shiftAside}) {
    final dx = shiftAside ? ch * 0.34 : 0.0;
    final dy = shiftAside ? (crownBot - neckY) * 0.34 : (crownBot - neckY) * 0.52;
    final radius = shiftAside ? ch * 0.30 : ch * 0.38;
    final center = Offset(cx + dx, neckY + dy);

    final blob = Path();
    for (int i = 0; i < 8; i++) {
      final ang = (i * math.pi * 2) / 8;
      final wobble = i.isEven ? 1.08 : 0.80;
      final px = center.dx + math.cos(ang) * radius * wobble;
      final py = center.dy + math.sin(ang) * radius * wobble * 0.88;
      if (i == 0) {
        blob.moveTo(px, py);
      } else {
        blob.lineTo(px, py);
      }
    }
    blob.close();
    canvas.drawPath(blob, Paint()..color = const Color(0xFF7F1D1D));
    canvas.drawCircle(center, radius * 0.45, Paint()..color = const Color(0xFFDC2626).withOpacity(0.95));
  }

  void _drawScalingWave(Canvas canvas, double cx, double neckY, double nh, double ch) {
    final wave = Path()
      ..moveTo(cx - nh * 1.08, neckY + 1.5)
      ..quadraticBezierTo(cx - nh * 0.55, neckY - 2.6, cx, neckY + 1.2)
      ..quadraticBezierTo(cx + nh * 0.55, neckY + 4.4, cx + nh * 1.08, neckY + 0.5);
    canvas.drawPath(
      wave,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF0284C7),
    );
    // لمعة نظافة صغيرة
    canvas.drawCircle(Offset(cx + ch * 0.55, neckY - 1.5), 1.6, Paint()..color = const Color(0xFF38BDF8));
  }

  void _drawDentureClasp(Canvas canvas, double cx, double neckY, double nh, double ch) {
    final y = neckY + 3.0;
    final cp = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF0369A1);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, y), width: nh * 2.15, height: 6.5),
      0.15,
      math.pi - 0.30,
      false,
      cp,
    );
  }

  void _drawCustomBadges(Canvas canvas, double w, double neckY, double crownBot) {
    const builtIn = {
      'healthy', 'caries', 'filling', 'post_core', 'rct', 'retreat',
      'crown', 'crown_porcelain', 'crown_zircon', 'denture', 'extract',
      'implant', 'scaling',
    };
    final customKeys = statuses.where((s) => !builtIn.contains(s)).toList();
    if (customKeys.isEmpty) return;
    double x = w * 0.24;
    final y = crownBot - 6;
    for (final k in customKeys.take(3)) {
      final meta = allProcedures.firstWhere((e) => e.key == k, orElse: () => kBuiltInProcedures.first);
      canvas.drawCircle(Offset(x, y), 3.1, Paint()..color = meta.stroke);
      canvas.drawCircle(
        Offset(x, y),
        3.1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.white,
      );
      x += 7.5;
    }
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint, {double dash = 3, double gap = 2}) {
    for (final m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        final end = math.min(d + dash, m.length);
        canvas.drawPath(m.extractPath(d, end), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RealisticToothPainter oldDelegate) =>
      oldDelegate.anatomy.number != anatomy.number ||
      oldDelegate.statuses.join(',') != statuses.join(',');
}
