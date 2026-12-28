import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/app_models.dart';
import '../../models/faculty_theme.dart';
import '../../services/app_store.dart';
import '../all_tools_screen.dart';
import '../../widgets/faculty_hero_card.dart';

class HomeTab extends StatelessWidget {
  final AppStore store;
  final void Function(int tabIndex) onNavigateTab;
  const HomeTab({super.key, required this.store, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final t = store.activeTheme;
    final activeSubjects = store.subjects.where((s) => s.faculty == store.selectedFaculty).length;
    final doneTasks = store.tasks.where((x) => x.done).length;
    final acc = store.totalAnswered == 0
        ? (store.tasks.isEmpty ? 75 : ((doneTasks / store.tasks.length) * 100).round())
        : ((store.totalCorrectAnswers / store.totalAnswered) * 100).round();

    return RefreshIndicator(
      color: t.primary,
      onRefresh: store.syncFromCloud,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
        children: [
          FacultyHeroCard(
            theme: t,
            studentName: store.studentName,
            faculty: store.selectedFaculty,
            year: store.selectedYear,
            xp: store.xp,
            doneTasks: doneTasks,
            totalTasks: store.tasks.length,
            progressPct: acc,
            syncing: store.syncing,
          ),
          const SizedBox(height: 12),

          // شريط الإعلان المباشر
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: t.accent.withOpacity(0.45)),
            ),
            child: Row(
              children: [
                Icon(Icons.campaign_rounded, color: t.accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    store.announcement,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: t.ink, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Text('الأقسام الرئيسية', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: t.ink)),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.52,
            children: [
              _quickCard(t, 'الكليات والمواد', '$activeSubjects مادة', Icons.school_rounded, () => onNavigateTab(1)),
              _quickCard(t, 'الاختبار المؤقت', 'تقرير نقاط الضعف', Icons.timer_rounded, () => onNavigateTab(2)),
              _quickCard(t, 'المجتمعات الخاصة', 'أنشئ أو انضم بكود', Icons.lock_person_rounded, () => onNavigateTab(3)),
              _quickCard(t, 'المخطط الذكي', 'مهامك والشارات', Icons.event_note_rounded, () => onNavigateTab(4)),
            ],
          ),
          const SizedBox(height: 12),
          // زر الوصول السريع لقسم الأدوات العامة المصنّفة لكل الأفرع
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AllToolsScreen(store: store)),
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [t.primaryDark, t.primary]),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: t.accent.withOpacity(0.55)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: t.accent.withOpacity(0.22), borderRadius: BorderRadius.circular(13)),
                      child: Icon(Icons.apps_rounded, color: t.accentLight, size: 22),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('الأدوات العامة المصنّفة', style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w900)),
                          SizedBox(height: 2),
                          Text('كل أدوات التمريض والهندسة والدراسة الذكية مرتّبة بمكان واحد', style: TextStyle(color: Colors.white70, fontSize: 11)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_left_rounded, color: t.accentLight),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('آخر التحديثات والإشعارات', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: t.ink)),
              TextButton.icon(
                onPressed: () => launchUrl(Uri.parse(AppConst.telegramUrl), mode: LaunchMode.externalApplication),
                icon: Icon(Icons.send_rounded, size: 14, color: t.primary),
                label: Text('القناة الرسمية', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: t.primary)),
              ),
            ],
          ),
          if (store.notifications.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: t.border)),
              child: Text('لا توجد إشعارات جديدة حالياً. اسحب للأسفل لتحديث البيانات.', style: TextStyle(fontSize: 12, color: t.muted, fontWeight: FontWeight.w700)),
            )
          else
            ...store.notifications.take(5).map((n) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: t.border)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.notifications_active_rounded, size: 18, color: t.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((n['title'] ?? 'إشعار مكتبتي').toString(), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: t.ink)),
                            if ((n['body'] ?? n['message'] ?? '').toString().isNotEmpty)
                              Text((n['body'] ?? n['message']).toString(), style: TextStyle(fontSize: 11.5, color: t.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),

          const SizedBox(height: 18),
          Center(
            child: Text(
              '${AppConst.footerText} • ${AppConst.telegramHandle}',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: t.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickCard(FacultyThemeData t, String title, String sub, IconData icon, VoidCallback onTap) => Material(
        color: t.card,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: t.border),
              boxShadow: [
                BoxShadow(
                  color: t.primaryDark.withOpacity(t.dark ? 0.25 : 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(14)),
                  child: Icon(icon, color: t.dark ? t.accentLight : t.primary, size: 22),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: t.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(sub, style: TextStyle(fontSize: 10.5, color: t.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}
