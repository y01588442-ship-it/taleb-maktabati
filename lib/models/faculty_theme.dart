import 'package:flutter/material.dart';
import 'app_models.dart';

/// نظام الثيمات الديناميكية المرتبط تلقائياً بفرع الطالب + دعم الوضع الليلي والنهاري
class FacultyThemeData {
  final FacultyCategory category;
  final bool dark;
  final Color primaryDark;
  final Color primary;
  final Color soft;
  final Color accent;
  final Color accentLight;
  final Color canvas;
  final Color card;
  final Color border;
  final Color ink;
  final Color muted;
  final String themeName;
  final String roleGreeting;

  const FacultyThemeData({
    required this.category,
    required this.dark,
    required this.primaryDark,
    required this.primary,
    required this.soft,
    required this.accent,
    required this.accentLight,
    required this.canvas,
    required this.card,
    required this.border,
    required this.ink,
    required this.muted,
    required this.themeName,
    required this.roleGreeting,
  });

  static FacultyThemeData forFaculty(String facultyName, {required bool dark}) {
    final cat = FacultyCategoryExt.detect(facultyName);
    switch (cat) {
      case FacultyCategory.medical:
        return FacultyThemeData(
          category: cat,
          dark: dark,
          primaryDark: const Color(0xFF04251F),
          primary: const Color(0xFF0D5446),
          soft: dark ? const Color(0xFF10362E) : const Color(0xFFE6F2EE),
          accent: const Color(0xFFC6A15B),
          accentLight: const Color(0xFFE7CE98),
          canvas: dark ? const Color(0xFF051714) : const Color(0xFFF9F6F0),
          card: dark ? const Color(0xFF0D231F) : const Color(0xFFFFFDF9),
          border: dark ? const Color(0xFF21463E) : const Color(0xFFDDD5C4),
          ink: dark ? const Color(0xFFF3EFE6) : const Color(0xFF0F2420),
          muted: dark ? const Color(0xFFA7B8B3) : const Color(0xFF5D6F6B),
          themeName: 'زمردي طبي ملكي',
          roleGreeting: 'أهلاً بك،',
        );
      case FacultyCategory.engineering:
        return FacultyThemeData(
          category: cat,
          dark: dark,
          primaryDark: const Color(0xFF0A1D3B),
          primary: const Color(0xFF143B6E),
          soft: dark ? const Color(0xFF142D4E) : const Color(0xFFE6F0FA),
          accent: const Color(0xFF38BDF8),
          accentLight: const Color(0xFFBAE6FD),
          canvas: dark ? const Color(0xFF061121) : const Color(0xFFF4F7FB),
          card: dark ? const Color(0xFF0E1D34) : const Color(0xFFFFFFFF),
          border: dark ? const Color(0xFF1E3A5F) : const Color(0xFFD0DCEB),
          ink: dark ? const Color(0xFFEEF4FB) : const Color(0xFF0F2137),
          muted: dark ? const Color(0xFF9DB2CA) : const Color(0xFF546A84),
          themeName: 'أزرق هندسي ملكي',
          roleGreeting: 'أهلاً بك، مهندسنا',
        );
      case FacultyCategory.science:
        return FacultyThemeData(
          category: cat,
          dark: dark,
          primaryDark: const Color(0xFF1E0F3D),
          primary: const Color(0xFF3E1F78),
          soft: dark ? const Color(0xFF2B1B4F) : const Color(0xFFF0EBFA),
          accent: const Color(0xFFA78BFA),
          accentLight: const Color(0xFFDDD6FE),
          canvas: dark ? const Color(0xFF0E081C) : const Color(0xFFF6F4FB),
          card: dark ? const Color(0xFF18102D) : const Color(0xFFFFFFFF),
          border: dark ? const Color(0xFF34245C) : const Color(0xFFDBD3EC),
          ink: dark ? const Color(0xFFF4F0FC) : const Color(0xFF1F123A),
          muted: dark ? const Color(0xFFB3A5CE) : const Color(0xFF665A80),
          themeName: 'بنفسجي علمي ملكي',
          roleGreeting: 'أهلاً بك،',
        );
      case FacultyCategory.business:
        return FacultyThemeData(
          category: cat,
          dark: dark,
          primaryDark: const Color(0xFF1C1917),
          primary: const Color(0xFF44403C),
          soft: dark ? const Color(0xFF2D2722) : const Color(0xFFF7EFE1),
          accent: const Color(0xFFD97706),
          accentLight: const Color(0xFFFDE68A),
          canvas: dark ? const Color(0xFF110F0E) : const Color(0xFFF9F6F1),
          card: dark ? const Color(0xFF1C1917) : const Color(0xFFFFFFFF),
          border: dark ? const Color(0xFF3A322C) : const Color(0xFFE0D5C5),
          ink: dark ? const Color(0xFFF5F1EB) : const Color(0xFF1F1A17),
          muted: dark ? const Color(0xFFB4A99E) : const Color(0xFF6B6056),
          themeName: 'فحمي كهرماني تنفيذي',
          roleGreeting: 'أهلاً بك،',
        );
      case FacultyCategory.humanities:
        return FacultyThemeData(
          category: cat,
          dark: dark,
          primaryDark: const Color(0xFF380E1E),
          primary: const Color(0xFF681B35),
          soft: dark ? const Color(0xFF421728) : const Color(0xFFF9ECF0),
          accent: const Color(0xFFE09F87),
          accentLight: const Color(0xFFF7D6C8),
          canvas: dark ? const Color(0xFF16070D) : const Color(0xFFFAF6F4),
          card: dark ? const Color(0xFF240D16) : const Color(0xFFFFFFFF),
          border: dark ? const Color(0xFF4C2232) : const Color(0xFFE5D4D8),
          ink: dark ? const Color(0xFFF8EFF2) : const Color(0xFF2C101B),
          muted: dark ? const Color(0xFFC5AAB2) : const Color(0xFF775863),
          themeName: 'عنابي مخملي وذهب وردي',
          roleGreeting: 'أهلاً بك،',
        );
    }
  }
}
