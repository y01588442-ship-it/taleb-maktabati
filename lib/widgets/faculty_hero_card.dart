import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../models/faculty_theme.dart';

/// بطاقة ترحيب فاخرة تتغيّر ألوانها وزخرفتها الهندسية تلقائياً حسب فرع الطالب
class FacultyHeroCard extends StatelessWidget {
  final FacultyThemeData theme;
  final String studentName;
  final String faculty;
  final int year;
  final int xp;
  final int doneTasks;
  final int totalTasks;
  final int progressPct;
  final bool syncing;

  const FacultyHeroCard({
    super.key,
    required this.theme,
    required this.studentName,
    required this.faculty,
    required this.year,
    required this.xp,
    required this.doneTasks,
    required this.totalTasks,
    required this.progressPct,
    this.syncing = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [theme.primaryDark, theme.primary],
        ),
        border: Border.all(color: theme.accent.withOpacity(0.45), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: theme.primaryDark.withOpacity(theme.dark ? 0.55 : 0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // زخرفة خلفية خاصة بكل فرع (نبض طبي / مخطط هندسي / مدارات علمية / بيان إداري / أقواس أدبية)
            Positioned.fill(
              child: CustomPaint(
                painter: _MotifPainter(category: theme.category, accent: theme.accentLight),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset('assets/icon.png', width: 34, height: 34, fit: BoxFit.cover),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: theme.accent.withOpacity(0.4)),
                              ),
                              child: Text(
                                theme.themeName,
                                style: TextStyle(color: theme.accentLight, fontSize: 9.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                            if (syncing) ...[
                              const SizedBox(width: 6),
                              SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(strokeWidth: 1.8, color: theme.accentLight),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${theme.roleGreeting} $studentName',
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$faculty • السنة $year',
                          style: TextStyle(color: theme.accentLight.withOpacity(0.92), fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _glassPill(Icons.stars_rounded, '$xp XP', theme.accentLight),
                            _glassPill(Icons.task_alt_rounded, '$doneTasks/$totalTasks المهام', theme.accentLight),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // حلقة الإنجاز الدائرية المضيئة
                  SizedBox(
                    width: 82,
                    height: 82,
                    child: CustomPaint(
                      painter: _RingPainter(
                        progress: (progressPct / 100).clamp(0.0, 1.0),
                        accent: theme.accentLight,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$progressPct%',
                              style: TextStyle(color: theme.accentLight, fontSize: 16, fontWeight: FontWeight.w900, height: 1.0),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'الإنجاز',
                              style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glassPill(IconData icon, String text, Color accent) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.13),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: accent.withOpacity(0.32)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: accent),
            const SizedBox(width: 4),
            Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
          ],
        ),
      );
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color accent;
  _RingPainter({required this.progress, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 5;
    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..color = Colors.white.withOpacity(0.16);
    canvas.drawCircle(center, radius, bgPaint);

    final fgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..color = accent;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * (progress == 0 ? 0.06 : progress),
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.accent != accent;
}

class _MotifPainter extends CustomPainter {
  final FacultyCategory category;
  final Color accent;
  _MotifPainter({required this.category, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = accent.withOpacity(0.14);

    switch (category) {
      case FacultyCategory.engineering:
        // شبكة مخطط هندسي ناعمة
        for (double x = 0; x < size.width; x += 26) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
        }
        for (double y = 0; y < size.height; y += 26) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
        }
        break;
      case FacultyCategory.science:
        // مدارات ذرية ناعمة
        final c = Offset(size.width * 0.20, size.height * 0.55);
        for (final ang in [0.2, 1.2, 2.2]) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(ang);
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 140, height: 48), p);
          canvas.restore();
        }
        break;
      case FacultyCategory.business:
        // خطوط بيانية صاعدة
        final path = Path()
          ..moveTo(0, size.height * 0.85)
          ..lineTo(size.width * 0.25, size.height * 0.65)
          ..lineTo(size.width * 0.45, size.height * 0.72)
          ..lineTo(size.width * 0.72, size.height * 0.35)
          ..lineTo(size.width, size.height * 0.20);
        canvas.drawPath(path, p..strokeWidth = 2.0);
        break;
      case FacultyCategory.medical:
        // نبض حيوي وأقواس ناعمة
        final y = size.height * 0.82;
        final ecg = Path()
          ..moveTo(0, y)
          ..lineTo(size.width * 0.22, y)
          ..lineTo(size.width * 0.26, y - 16)
          ..lineTo(size.width * 0.30, y + 12)
          ..lineTo(size.width * 0.34, y - 6)
          ..lineTo(size.width * 0.39, y)
          ..lineTo(size.width, y);
        canvas.drawPath(ecg, p..strokeWidth = 1.6);
        canvas.drawCircle(Offset(size.width * 0.10, size.height * 0.25), 55, p..strokeWidth = 1.1);
        break;
      case FacultyCategory.humanities:
        // أقواس هندسية شرقية ناعمة
        canvas.drawCircle(Offset(size.width * 0.12, size.height * 0.50), 68, p);
        canvas.drawCircle(Offset(size.width * 0.12, size.height * 0.50), 46, p);
        canvas.drawCircle(Offset(size.width * 0.12, size.height * 0.50), 24, p);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MotifPainter oldDelegate) =>
      oldDelegate.category != category || oldDelegate.accent != accent;
}
