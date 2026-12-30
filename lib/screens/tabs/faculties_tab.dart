import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/app_models.dart';
import '../../services/app_store.dart';
import '../subject_detail_screen.dart';
import '../branch_tools_screen.dart';
import '../exam_center_screens.dart';

class FacultiesTab extends StatefulWidget {
  final AppStore store;
  const FacultiesTab({super.key, required this.store});

  @override
  State<FacultiesTab> createState() => _FacultiesTabState();
}

class _FacultiesTabState extends State<FacultiesTab> {
  final searchCtrl = TextEditingController();
  String? openedFaculty;
  int? expandedYear;

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = searchCtrl.text.trim();
    if (openedFaculty != null && q.isEmpty) {
      return _buildFacultyYears(openedFaculty!);
    }

    final filteredSubjects = q.isEmpty
        ? <SubjectItem>[]
        : widget.store.subjects.where((s) => s.name.contains(q) || s.faculty.contains(q)).toList();

    final cats = widget.store.categorizedFaculties;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        TextField(
          controller: searchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'ابحث عن مادة أو كلية...',
            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.emerald),
            suffixIcon: q.isNotEmpty
                ? IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => searchCtrl.clear()))
                : null,
            filled: true,
            fillColor: AppColors.card,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.border)),
          ),
        ),
        const SizedBox(height: 14),
        if (q.isNotEmpty) ...[
          Text('نتائج البحث (${filteredSubjects.length})', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.ink)),
          const SizedBox(height: 8),
          if (filteredSubjects.isEmpty)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد نتائج مطابقة.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700))))
          else
            ...filteredSubjects.map((s) => _subjectTile(s)),
        ] else ...[
          // عرض الكليات والمعاهد والأقسام ضمن مجموعات منظمة
          ...(() {
            final grouped = <String, List<String>>{};
            for (final f in widget.store.faculties) {
              final g = widget.store.facultyGroups[f] ?? 'أقسام أخرى';
              grouped.putIfAbsent(g, () => []).add(f);
            }
            return grouped.entries.map((entry) {
              final groupTitle = entry.key;
              final list = entry.value;
              final firstCat = FacultyCategoryExt.detect(list.first);
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(firstCat.icon, size: 18, color: firstCat.accent),
                        const SizedBox(width: 6),
                        Text(groupTitle, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: firstCat.accent)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...list.map((fac) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => setState(() {
                                openedFaculty = fac;
                                expandedYear = null;
                              }),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(color: firstCat.accent.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
                                      child: Icon(firstCat.icon, color: firstCat.accent, size: 20),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(fac, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: AppColors.ink)),
                                    ),
                                    const Icon(Icons.chevron_left_rounded, color: AppColors.goldText),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        )),
                  ],
                ),
              );
            });
          })(),
        ],
      ],
    );
  }

  /// بطاقات السنوات المتراكبة (rounded-3xl) مع الفصل الأول والفصل الثاني داخل كل سنة
  Widget _buildFacultyYears(String faculty) {
    final years = widget.store.yearsForFaculty(faculty);
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      children: [
        Row(
          children: [
            IconButton.filledTonal(
              style: IconButton.styleFrom(backgroundColor: AppColors.goldSoft),
              icon: const Icon(Icons.arrow_forward_rounded, color: AppColors.ink),
              onPressed: () => setState(() => openedFaculty = null),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(faculty, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: AppColors.ink)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // بطاقة أدوات القسم الحصرية لهذا الفرع
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppColors.emeraldDark, AppColors.emerald]),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.gold.withOpacity(0.55)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BranchToolsScreen(store: widget.store, faculty: faculty)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(color: AppColors.gold.withOpacity(0.22), borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.handyman_rounded, color: AppColors.goldLight, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('أدوات القسم — $faculty', style: const TextStyle(color: AppColors.goldLight, fontSize: 14, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 2),
                        Text(
                          faculty.contains('تمريض')
                              ? 'المهام، المخطط، سؤال اليوم، المركز الذكي، الشارات، وحاسبات التمريض السريرية'
                              : 'المهام، المخطط الدراسي، سؤال اليوم مع التفسير، المركز الذكي، والشارات',
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_left_rounded, color: AppColors.goldLight),
                ],
              ),
            ),
          ),
        ),
        ...years.map((y) {
          final isOpen = expandedYear == y;
          final sem1 = widget.store.subjectsFor(faculty, y, 1);
          final sem2 = widget.store.subjectsFor(faculty, y, 2);
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: isOpen ? AppColors.emerald : AppColors.border, width: isOpen ? 1.6 : 1),
              boxShadow: [BoxShadow(color: AppColors.emeraldDark.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => setState(() => expandedYear = isOpen ? null : y),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isOpen ? AppColors.emeraldDark : AppColors.emeraldSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            '$y',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: isOpen ? AppColors.goldLight : AppColors.emeraldDark),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('السنة الدراسية $y', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: AppColors.ink)),
                              Text('${sem1.length + sem2.length} مواد متاحة', style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        Icon(isOpen ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: AppColors.goldText),
                      ],
                    ),
                  ),
                ),
                if (isOpen) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // واجهة العلامات الامتحانية الخاصة بهذه السنة (نظري وعملي)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppColors.emeraldSoft,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.emerald.withOpacity(0.45)),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              final yearNames = {
                                1: 'السنة الأولى',
                                2: 'السنة الثانية',
                                3: 'السنة الثالثة',
                                4: 'السنة الرابعة',
                                5: 'السنة الخامسة',
                                6: 'السنة السادسة',
                              };
                              final label = yearNames[y] ?? 'السنة $y';
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => YearGradesScreen(
                                    store: widget.store,
                                    faculty: faculty,
                                    year: label,
                                    allGrades: const [],
                                    autoFetch: true,
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                              child: Row(
                                children: [
                                  const Icon(Icons.grading_rounded, color: AppColors.emeraldDark, size: 22),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('العلامات الامتحانية — السنة $y',
                                            style: const TextStyle(color: AppColors.emeraldDark, fontSize: 13, fontWeight: FontWeight.w900)),
                                        const Text('واجهة مقسّمة إلى تبويبين: نظري وعملي',
                                            style: TextStyle(color: AppColors.muted, fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_left_rounded, color: AppColors.emeraldDark),
                                ],
                              ),
                            ),
                          ),
                        ),
                        _semesterHeader('الفصل الأول', sem1.length),
                        const SizedBox(height: 6),
                        if (sem1.isEmpty)
                          const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('لا توجد مواد مضافة في الفصل الأول بعد.', style: TextStyle(fontSize: 11.5, color: AppColors.muted)))
                        else
                          ...sem1.map(_subjectTile),
                        const SizedBox(height: 8),
                        _semesterHeader('الفصل الثاني', sem2.length),
                        const SizedBox(height: 6),
                        if (sem2.isEmpty)
                          const Text('لا توجد مواد مضافة في الفصل الثاني بعد.', style: TextStyle(fontSize: 11.5, color: AppColors.muted))
                        else
                          ...sem2.map(_subjectTile),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _semesterHeader(String title, int count) => Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(99)),
            child: Text('$title ($count)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.goldText)),
          ),
        ],
      );

  Widget _subjectTile(SubjectItem s) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: AppColors.ivory,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => SubjectDetailScreen(store: widget.store, subject: s)),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
              child: Row(
                children: [
                  Text(s.icon, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.ink)),
                        Text('${s.faculty} • ${s.lectureCount} محاضرة • ${s.quizCount} سؤال', style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  if (s.pdfUrl.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.emeraldSoft,
                        foregroundColor: AppColors.emeraldDark,
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () async {
                        final uri = Uri.tryParse(s.pdfUrl.trim());
                        if (uri == null) return;
                        try {
                          final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
                          if (!ok) await launchUrl(uri, mode: LaunchMode.platformDefault);
                        } catch (_) {}
                      },
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 14),
                      label: const Text('تصفح مجاني', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900)),
                    ),
                  ],
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_left_rounded, size: 18, color: AppColors.emerald),
                ],
              ),
            ),
          ),
        ),
      );
}
