import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/app_models.dart';
import '../../services/app_store.dart';

class ProfileTab extends StatefulWidget {
  final AppStore store;
  const ProfileTab({super.key, required this.store});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final taskCtrl = TextEditingController();
  final codeCtrl = TextEditingController();

  @override
  void dispose() {
    taskCtrl.dispose();
    codeCtrl.dispose();
    super.dispose();
  }

  void _editProfileDialog() {
    final nameCtrl = TextEditingController(text: widget.store.studentName);
    String fac = widget.store.faculties.contains(widget.store.selectedFaculty)
        ? widget.store.selectedFaculty
        : widget.store.faculties.first;
    int yr = widget.store.selectedYear;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('تعديل بيانات الطالب', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'الاسم')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: fac,
                decoration: const InputDecoration(labelText: 'الكلية / الفرع'),
                items: widget.store.faculties.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                onChanged: (v) {
                  if (v != null) setD(() => fac = v);
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: yr,
                decoration: const InputDecoration(labelText: 'السنة الدراسية'),
                items: [1, 2, 3, 4, 5, 6].map((y) => DropdownMenuItem(value: y, child: Text('السنة $y'))).toList(),
                onChanged: (v) {
                  if (v != null) setD(() => yr = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.emeraldDark, foregroundColor: AppColors.goldLight),
              onPressed: () async {
                await widget.store.updateProfile(name: nameCtrl.text, faculty: fac, year: yr);
                if (mounted) Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _openFeedbackDialog(String collection, String title) {
    final tCtrl = TextEditingController();
    final dCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: tCtrl, decoration: const InputDecoration(labelText: 'العنوان')),
            const SizedBox(height: 8),
            TextField(controller: dCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'التفاصيل')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.emeraldDark, foregroundColor: AppColors.goldLight),
            onPressed: () async {
              final ok = await widget.store.submitStudentRequest(collection: collection, title: tCtrl.text, details: dCtrl.text);
              if (!mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(ok ? 'تم الإرسال بنجاح.' : 'تعذّر الإرسال، تأكد من الاتصال بالإنترنت.')),
              );
            },
            child: const Text('إرسال'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final badges = <String>[
      if (widget.store.xp >= 100) 'بداية قوية',
      if (widget.store.completedExams >= 1) 'متحدي الاختبارات',
      if (widget.store.tasks.any((t) => t.done)) 'منظم المهام',
      if (widget.store.isActivated) 'عضو مفعّل',
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
      children: [
        // بطاقة الطالب
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.emeraldDark,
                child: const Icon(Icons.person_rounded, color: AppColors.goldLight, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.store.studentName, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: AppColors.ink)),
                    Text('${widget.store.selectedFaculty} • السنة ${widget.store.selectedYear}', style: const TextStyle(fontSize: 11.5, color: AppColors.muted, fontWeight: FontWeight.w700)),
                    Text('المعرّف: ${widget.store.studentId}${widget.store.studentPhone.isNotEmpty ? ' • ${widget.store.studentPhone}' : ''}', style: const TextStyle(fontSize: 10.5, color: AppColors.emeraldDark, fontWeight: FontWeight.w800)),
                    if (badges.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: badges
                            .map((b) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(99)),
                                  child: Text('🏅 $b', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: AppColors.goldText)),
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(tooltip: 'تعديل البيانات', icon: const Icon(Icons.edit_rounded, color: AppColors.emerald), onPressed: _editProfileDialog),
                  IconButton(tooltip: 'تسجيل الخروج', icon: const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20), onPressed: () => widget.store.logoutStudent()),
                ],
              ),
            ],
          ),
        ),
        // بطاقة فتح مكتبتي على اللابتوب أو الآيفون
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.emeraldDark,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.gold.withOpacity(0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.laptop_mac_rounded, color: AppColors.goldLight, size: 22),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('افتح مكتبتي على اللابتوب أو الآيفون', style: TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w900, fontSize: 13.5)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                AppConst.webAppUrl,
                style: TextStyle(color: Colors.white70, fontSize: 11.5),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.emeraldDark),
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: const Text('نسخ الرابط', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                      onPressed: () {
                        Clipboard.setData(const ClipboardData(text: AppConst.webAppUrl));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ رابط الموقع لفتحه على اللابتوب!')));
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.goldLight, side: const BorderSide(color: AppColors.goldLight)),
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      label: const Text('فتح بالمتصفح', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                      onPressed: () => launchUrl(Uri.parse(AppConst.webAppUrl), mode: LaunchMode.externalApplication),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // المخطط الدراسي الذكي
        const Text('المخطط الدراسي الذكي', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: AppColors.ink)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: taskCtrl,
                decoration: InputDecoration(
                  hintText: 'أضف مهمة دراسية جديدة...',
                  filled: true,
                  fillColor: AppColors.card,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.emeraldDark, foregroundColor: AppColors.goldLight, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
              onPressed: () async {
                final t = taskCtrl.text;
                taskCtrl.clear();
                await widget.store.addTask(t);
              },
              child: const Text('إضافة', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...widget.store.tasks.map((t) => Container(
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
              child: ListTile(
                dense: true,
                leading: Checkbox(
                  value: t.done,
                  activeColor: AppColors.emerald,
                  onChanged: (_) => widget.store.toggleTask(t.id),
                ),
                title: Text(
                  t.title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    decoration: t.done ? TextDecoration.lineThrough : null,
                    color: t.done ? AppColors.muted : AppColors.ink,
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
                  onPressed: () => widget.store.deleteTask(t.id),
                ),
              ),
            )),
        const SizedBox(height: 14),

        // كود التفعيل
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('كود تفعيل الاشتراك', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: AppColors.ink)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: widget.store.isActivated ? AppColors.emeraldSoft : AppColors.goldSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      widget.store.isActivated ? 'مفعّل' : 'تجريبي',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: widget.store.isActivated ? AppColors.emerald : AppColors.goldText),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: codeCtrl,
                      decoration: InputDecoration(
                        hintText: 'أدخل كود التفعيل...',
                        filled: true,
                        fillColor: AppColors.ivory,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.emeraldDark, foregroundColor: AppColors.goldLight),
                    onPressed: () async {
                      final err = await widget.store.activateWithCode(codeCtrl.text);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(err ?? 'تم تفعيل حسابك بنجاح.')),
                      );
                    },
                    child: const Text('تفعيل', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // طلبات الطلاب وبلاغات الأخطاء
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _openFeedbackDialog('material_requests', 'طلب مادة أو ملف ناقص'),
                icon: const Icon(Icons.add_box_outlined, size: 17),
                label: const Text('طلب مادة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _openFeedbackDialog('student_reports', 'إرسال بلاغ أو اقتراح'),
                icon: const Icon(Icons.bug_report_outlined, size: 17),
                label: const Text('إرسال بلاغ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // بطاقة فريق العمل الرسمية (بدون أي اسم أو رقم شخصي)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.emeraldDark,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.gold.withOpacity(0.5)),
          ),
          child: Column(
            children: [
              const Text(AppConst.brandName, style: TextStyle(color: AppColors.goldLight, fontSize: 15.5, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              const Text(
                '${AppConst.footerText} • الإصدار v${AppConst.appVersion}',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 11.5),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.emeraldDark),
                icon: const Icon(Icons.send_rounded, size: 17),
                label: const Text('التواصل عبر تلغرام ${AppConst.telegramHandle}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                onPressed: () => launchUrl(Uri.parse(AppConst.telegramUrl), mode: LaunchMode.externalApplication),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
