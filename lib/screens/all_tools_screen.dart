import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../models/faculty_theme.dart';
import '../services/app_store.dart';
import 'branch_tools_screen.dart';
import 'medical_reference_screen.dart';
import 'medical_ai_screen.dart';
import 'anatomical_atlas_screen.dart';
import 'exam_center_screens.dart';

/// قسم الأدوات العامة: يجمع كل أدوات جميع الأفرع مرتّبة ومصنّفة في مكان واحد أنيق.
class AllToolsScreen extends StatelessWidget {
  final AppStore store;
  const AllToolsScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final t = FacultyThemeData.forFaculty(store.selectedFaculty, dark: store.darkMode);
    final nursingFac = store.faculties.firstWhere((f) => f.contains('تمريض'), orElse: () => 'كلية التمريض');

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: t.canvas,
        appBar: AppBar(
          backgroundColor: t.primaryDark,
          foregroundColor: t.accentLight,
          title: const Text('الأدوات العامة المصنّفة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          children: [
            // بطاقة ترحيبية مختصرة
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [t.primaryDark, t.primary]),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: t.accent.withOpacity(0.55)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: t.accent.withOpacity(0.22), borderRadius: BorderRadius.circular(14)),
                    child: Icon(Icons.apps_rounded, color: t.accentLight, size: 26),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('كل أدوات الأفرع في مكان واحد', style: TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w900)),
                        SizedBox(height: 3),
                        Text('مصنّفة ومرتّبة حسب النوع والاختصاص لسهولة الوصول السريع.', style: TextStyle(color: Colors.white70, fontSize: 11.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalAiScreen(store: store))),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: t.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: t.accent, width: 1.4),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: t.primaryDark, borderRadius: BorderRadius.circular(13)),
                      child: Icon(Icons.psychology_rounded, color: t.accentLight, size: 25),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('المساعد الذكي (متاح لجميع الأفرع)', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.primaryDark)),
                          const SizedBox(height: 2),
                          Text('اسأل أي سؤال دراسي أو طبي — يعمل مجاناً وبدون VPN.', style: TextStyle(fontSize: 11.5, color: t.muted)),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_back_ios_new_rounded, size: 15, color: t.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // 1. الأدوات الدراسية الذكية (لكل الفروع)
            _catHeader(t, '1) الأدوات الدراسية الذكية (لكل الفروع)', Icons.auto_awesome_rounded, t.primary),
            const SizedBox(height: 8),
            _toolGrid([
              _ToolCardData(
                title: 'المهام اليومية',
                sub: 'نظّم مهامك واكسب XP',
                icon: Icons.task_alt_rounded,
                color: t.primary,
                onTap: () => _openBranch(context, store.selectedFaculty),
              ),
              _ToolCardData(
                title: 'المخطط الدراسي',
                sub: 'جدول أسبوعي ذكي',
                icon: Icons.calendar_month_rounded,
                color: const Color(0xFF0F766E),
                onTap: () => _openBranch(context, store.selectedFaculty),
              ),
              _ToolCardData(
                title: 'سؤال اليوم',
                sub: 'مؤتمت وصح/خطأ مع تفسير',
                icon: Icons.quiz_rounded,
                color: const Color(0xFFB45309),
                onTap: () => _openBranch(context, store.selectedFaculty),
              ),
              _ToolCardData(
                title: 'المركز الذكي',
                sub: 'مؤقت تركيز بومودورو 25 د',
                icon: Icons.psychology_rounded,
                color: const Color(0xFF4338CA),
                onTap: () => _openBranch(context, store.selectedFaculty),
              ),
              _ToolCardData(
                title: 'شارات الإنجاز',
                sub: 'تابع تقدّمك ومستواك',
                icon: Icons.workspace_premium_rounded,
                color: const Color(0xFF9D174D),
                onTap: () => _openBranch(context, store.selectedFaculty),
              ),
            ], t),
            const SizedBox(height: 18),

            // 1.5 المراجع الطبية الكبرى (513 دواء + 503 تحاليل + 2000 اختصار + 889 مصطلح)
            _catHeader(t, 'المراجع الطبية الكبرى (تعمل بدون إنترنت)', Icons.menu_book_rounded, const Color(0xFF047857)),
            const SizedBox(height: 8),
            _toolGrid([
              _ToolCardData(
                title: 'الأدوية (513 دواء)',
                sub: 'مصنّفة ضمن 16 فئة',
                icon: Icons.medication_rounded,
                color: const Color(0xFFDC2626),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalReferenceScreen(store: store, initialTab: 0))),
              ),
              _ToolCardData(
                title: 'التحاليل المخبرية (503)',
                sub: '12 تصنيف مع القيم الطبيعية',
                icon: Icons.biotech_rounded,
                color: const Color(0xFF0284C7),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalReferenceScreen(store: store, initialTab: 1))),
              ),
              _ToolCardData(
                title: 'الاختصارات الطبية (2,000)',
                sub: 'بحث عربي وإنجليزي فوري',
                icon: Icons.short_text_rounded,
                color: const Color(0xFF0F766E),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalReferenceScreen(store: store, initialTab: 2))),
              ),
              _ToolCardData(
                title: 'المصطلحات الطبية (889)',
                sub: 'قاموس عربي / إنجليزي',
                icon: Icons.translate_rounded,
                color: const Color(0xFF4338CA),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalReferenceScreen(store: store, initialTab: 3))),
              ),
            ], t),
            const SizedBox(height: 12),
            // بطاقة الأطلس والرسوم التشريحية (9 أجهزة + توسعة سحابية حتى 300+ لوحة)
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnatomicalAtlasScreen(store: store))),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: t.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF0D9488), width: 1.4),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: const Color(0xFF0D9488).withOpacity(0.14), borderRadius: BorderRadius.circular(13)),
                      child: const Icon(Icons.layers_rounded, color: Color(0xFF0D9488), size: 25),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('الأطلس والرسوم التشريحية (9 أجهزة)', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink)),
                          const SizedBox(height: 2),
                          Text('لوحات تشريحية موثّقة بمسميات عربية/إنجليزية وقابلة للتوسعة سحابياً.', style: TextStyle(fontSize: 11.2, color: t.muted)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_back_ios_new_rounded, size: 15, color: Color(0xFF0D9488)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // النماذج الامتحانية + أسئلة السنوات السابقة + العلامات الامتحانية
            _catHeader(t, 'الاختبارات والسنوات السابقة والعلامات', Icons.assignment_rounded, const Color(0xFF2563EB)),
            const SizedBox(height: 8),
            _toolGrid([
              _ToolCardData(
                title: 'النماذج الامتحانية (A–D)',
                sub: '4 نماذج × 50 سؤال مع الحل',
                icon: Icons.quiz_rounded,
                color: const Color(0xFF2563EB),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ExamModelsScreen(store: store))),
              ),
              _ToolCardData(
                title: 'أسئلة السنوات السابقة',
                sub: 'ملفات PDF لكل الكليات',
                icon: Icons.picture_as_pdf_rounded,
                color: const Color(0xFFDC2626),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PastPapersScreen(store: store))),
              ),
              _ToolCardData(
                title: 'العلامات الامتحانية',
                sub: 'واجهتين: نظري وعملي',
                icon: Icons.grading_rounded,
                color: const Color(0xFF047857),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ExamGradesScreen(store: store))),
              ),
            ], t),
            const SizedBox(height: 18),

            // 2. أدوات كلية التمريض والعلوم الطبية
            _catHeader(t, '2) أدوات التمريض والعلوم الطبية السريرية', Icons.medical_services_rounded, const Color(0xFF047857)),
            const SizedBox(height: 8),
            _toolGrid([
              _ToolCardData(
                title: 'حاسبة APGAR',
                sub: 'تقييم حديثي الولادة (0–10)',
                icon: Icons.child_care_rounded,
                color: const Color(0xFF047857),
                onTap: () => _openBranch(context, nursingFac),
              ),
              _ToolCardData(
                title: 'حاسبة IV Drip',
                sub: 'معدل التسريب gtt/min',
                icon: Icons.water_drop_rounded,
                color: const Color(0xFF0284C7),
                onTap: () => _openBranch(context, nursingFac),
              ),
              _ToolCardData(
                title: 'أدوية الطوارئ (513 دواء)',
                sub: '16 فئة مع الجرعات والتنبيهات',
                icon: Icons.medication_rounded,
                color: const Color(0xFFDC2626),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalReferenceScreen(store: store, initialTab: 0))),
              ),
            ], t),
            const SizedBox(height: 18),

            // 3. أدوات الكليات العلمية والأدبية
            _catHeader(t, '3) أدوات الكليات العلمية والأدبية', Icons.science_rounded, const Color(0xFF4338CA)),
            const SizedBox(height: 8),
            _toolGrid([
              _ToolCardData(
                title: 'بنك أسئلة العلوم',
                sub: 'مع تفسير سبب صحة الجواب',
                icon: Icons.code_rounded,
                color: const Color(0xFF1D4ED8),
                onTap: () => _openBranch(context, store.selectedFaculty),
              ),
              _ToolCardData(
                title: 'خطة المذاكرة العملية',
                sub: 'تنظيم المشاريع والعملي',
                icon: Icons.view_kanban_rounded,
                color: const Color(0xFF6D28D9),
                onTap: () => _openBranch(context, store.selectedFaculty),
              ),
            ], t),
            const SizedBox(height: 18),

            // 4. وصول سريع لأدوات كل فرع منفرداً
            _catHeader(t, '4) اختر أي فرع لفتح أدواته مباشرة', Icons.school_rounded, t.accent),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: store.faculties.map((f) {
                return ActionChip(
                  avatar: Icon(Icons.handyman_rounded, size: 16, color: t.primaryDark),
                  backgroundColor: t.card,
                  side: BorderSide(color: t.border),
                  label: Text(f, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: t.ink)),
                  onPressed: () => _openBranch(context, f),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _openBranch(BuildContext context, String faculty) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BranchToolsScreen(store: store, faculty: faculty)),
    );
  }

  Widget _catHeader(FacultyThemeData t, String title, IconData icon, Color color) => Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: color.withOpacity(0.14), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink))),
        ],
      );

  Widget _toolGrid(List<_ToolCardData> items, FacultyThemeData t) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.55,
        ),
        itemCount: items.length,
        itemBuilder: (_, i) {
          final item = items[i];
          return Material(
            color: t.card,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: item.onTap,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: t.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.icon, color: item.color, size: 22),
                    const SizedBox(height: 6),
                    Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: t.ink)),
                    const SizedBox(height: 2),
                    Text(item.sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: t.muted)),
                  ],
                ),
              ),
            ),
          );
        },
      );
}

class _ToolCardData {
  final String title;
  final String sub;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ToolCardData({
    required this.title,
    required this.sub,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}
