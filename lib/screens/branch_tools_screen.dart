import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../models/faculty_theme.dart';
import '../services/app_store.dart';
import 'medical_reference_screen.dart';
import 'branch_calculators_widget.dart';

/// شاشة أدوات القسم الحصرية لكل فرع/كلية (بدون أي تداخل بين الفروع)
/// الأدوات السريرية (APGAR / IV / أدوية الطوارئ) تظهر حصراً داخل كلية التمريض فقط.
class BranchToolsScreen extends StatefulWidget {
  final AppStore store;
  final String faculty;
  const BranchToolsScreen({super.key, required this.store, required this.faculty});

  @override
  State<BranchToolsScreen> createState() => _BranchToolsScreenState();
}

class _BranchToolsScreenState extends State<BranchToolsScreen> {
  bool get _isNursing => widget.faculty.contains('تمريض');

  // === السؤال اليومي والعشوائي للفرع ===
  late List<Map<String, dynamic>> _branchQuestions;
  int _qIdx = 0;
  int? _qPicked;
  bool? _tfPicked;

  // === مؤقت التركيز (المركز الذكي) ===
  Timer? _pomoTimer;
  int _pomoSeconds = 25 * 60;
  bool _pomoRunning = false;
  bool _pomoBreak = false;

  // === حاسبة APGAR (كلية التمريض حصراً) ===
  int _apgarAppearance = 2;
  int _apgarPulse = 2;
  int _apgarGrimace = 2;
  int _apgarActivity = 2;
  int _apgarRespiration = 2;

  // === حاسبة IV Drip Rate (كلية التمريض حصراً) ===
  final _ivVolCtrl = TextEditingController(text: '1000');
  final _ivHoursCtrl = TextEditingController(text: '8');
  int _ivDropFactor = 20;

  // === إضافة مهمة/خطة ===
  final _taskCtrl = TextEditingController();
  final _planCtrl = TextEditingController();
  String _planDay = 'السبت';

  @override
  void initState() {
    super.initState();
    _branchQuestions = _buildBranchQuestions(widget.faculty);
  }

  @override
  void dispose() {
    _pomoTimer?.cancel();
    _ivVolCtrl.dispose();
    _ivHoursCtrl.dispose();
    _taskCtrl.dispose();
    _planCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _buildBranchQuestions(String fac) {
    if (fac.contains('تمريض')) {
      return [
        {
          'type': 'mcq',
          'q': 'ما أول أولوية تمريضية عند وصول مريض يعاني من ضيق تنفس حاد وانخفاض الأكسجة؟',
          'options': ['فتح مجرى الهواء ووضع المريض بوضعية Fowler', 'إعطاؤه وجبة خفيفة', 'قياس الطول والوزن', 'تأجيل التقييم للغد'],
          'correct': 0,
          'exp': 'وفق مبدأ ABC (Airway, Breathing, Circulation)، تأمين مجرى الهواء وتحسين التهوية هما الأولوية الأولى المنقذة للحياة.',
        },
        {
          'type': 'tf',
          'q': 'مجموع APGAR من 7 إلى 10 عند حديث الولادة يدل على حالة طبيعية ومستقرة غالباً.',
          'isTrue': true,
          'exp': 'الدرجة 7–10 تُعدّ طبيعية ومطمئنة، بينما 4–6 تتطلب مراقبة/دعم بسيط، وأقل من 4 تستدعي إنعاشاً فورياً.',
        },
        {
          'type': 'mcq',
          'q': 'ما المعدل الطبيعي لنبض البالغ أثناء الراحة؟',
          'options': ['30 - 50 نبضة/دقيقة', '60 - 100 نبضة/دقيقة', '110 - 150 نبضة/دقيقة', '150 - 190 نبضة/دقيقة'],
          'correct': 1,
          'exp': 'المدى المرجعي الطبيعي لنبض البالغ السليم في حالة الراحة هو 60–100 نبضة/دقيقة.',
        },
      ];
    }
    return [
      {
        'type': 'mcq',
        'q': 'ما أفضل طريقة علمية لتثبيت المعلومات قبل الامتحان في $fac؟',
        'options': ['الاسترجاع النشط والتكرار المتباعد', 'القراءة السلبية مرة واحدة', 'السهر ليلة الامتحان فقط', 'تجاهل حل الأسئلة'],
        'correct': 0,
        'exp': 'الاسترجاع النشط (حل الأسئلة دون النظر للإجابة) مع التكرار المتباعد يرفع ثبات الذاكرة طويلة الأمد بنسبة كبيرة.',
      },
      {
        'type': 'tf',
        'q': 'تقسيم وقت المراجعة إلى جلسات مركّزة قصيرة (25 دقيقة) يزيد الانتباه ويقلل الإجهاد.',
        'isTrue': true,
        'exp': 'تقنية بومودورو تساعد الدماغ على الحفاظ على التركيز العالي وتمنع تراجع الاستيعاب الناتج عن الجلسات الطويلة المتواصلة.',
      },
    ];
  }

  void _togglePomodoro() {
    if (_pomoRunning) {
      _pomoTimer?.cancel();
      setState(() => _pomoRunning = false);
      return;
    }
    setState(() => _pomoRunning = true);
    _pomoTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_pomoSeconds <= 1) {
        timer.cancel();
        setState(() {
          _pomoBreak = !_pomoBreak;
          _pomoSeconds = (_pomoBreak ? 5 : 25) * 60;
          _pomoRunning = false;
        });
      } else {
        setState(() => _pomoSeconds--);
      }
    });
  }

  String _fmt(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final t = FacultyThemeData.forFaculty(widget.faculty, dark: widget.store.darkMode);
    final tabs = <Tab>[
      const Tab(text: 'المهام والخطة'),
      const Tab(text: 'سؤال اليوم'),
      const Tab(text: 'المركز الذكي'),
      const Tab(text: 'الشارات'),
      if (_isNursing) const Tab(text: 'سريريات التمريض') else const Tab(text: 'أداة الفرع الخاصة'),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: t.canvas,
          appBar: AppBar(
            backgroundColor: t.primaryDark,
            foregroundColor: t.accentLight,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('أدوات القسم', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
                Text(widget.faculty, style: const TextStyle(fontSize: 11, color: Colors.white70)),
              ],
            ),
            bottom: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: t.accentLight,
              labelColor: t.accentLight,
              unselectedLabelColor: Colors.white70,
              labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
              tabs: tabs,
            ),
          ),
          body: ListenableBuilder(
            listenable: widget.store,
            builder: (_, __) => TabBarView(
              children: [
                _buildTasksAndPlanner(t),
                _buildDailyQuestion(t),
                _buildSmartCenter(t),
                _buildBranchBadges(t),
                if (_isNursing) _buildNursingClinicalTools(t) else BranchCalculatorsWidget(faculty: widget.faculty, store: widget.store),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTasksAndPlanner(FacultyThemeData t) {
    final branchTasks = widget.store.tasks.where((e) => e.faculty == widget.faculty || e.faculty.isEmpty).toList();
    final plans = widget.store.plannerFor(widget.faculty);
    const days = ['السبت', 'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة'];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _sectionCard(
          t,
          title: 'المهام اليومية — ${widget.faculty}',
          icon: Icons.task_alt_rounded,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _taskCtrl,
                      decoration: InputDecoration(
                        hintText: 'أضف مهمة يومية جديدة لهذا القسم...',
                        filled: true,
                        fillColor: t.canvas,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: t.border)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: t.primary),
                    icon: Icon(Icons.add_rounded, color: t.accentLight),
                    onPressed: () async {
                      final txt = _taskCtrl.text.trim();
                      if (txt.isEmpty) return;
                      _taskCtrl.clear();
                      await widget.store.addTask(txt, faculty: widget.faculty);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (branchTasks.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text('لا توجد مهام مضافة لهذا القسم بعد.', style: TextStyle(fontSize: 12, color: t.muted)),
                )
              else
                ...branchTasks.map((task) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Checkbox(
                        value: task.done,
                        activeColor: t.primary,
                        onChanged: (_) => widget.store.toggleTask(task.id),
                      ),
                      title: Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: t.ink,
                          decoration: task.done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 19, color: Colors.redAccent),
                        onPressed: () => widget.store.deleteTask(task.id),
                      ),
                    )),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          t,
          title: 'المخطط الدراسي الذكي',
          icon: Icons.calendar_month_rounded,
          child: Column(
            children: [
              Row(
                children: [
                  DropdownButton<String>(
                    value: _planDay,
                    underline: const SizedBox(),
                    items: days.map((d) => DropdownMenuItem(value: d, child: Text(d, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: t.ink)))).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _planDay = v);
                    },
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      controller: _planCtrl,
                      decoration: InputDecoration(
                        hintText: 'عنوان جلسة المذاكرة...',
                        filled: true,
                        fillColor: t.canvas,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: t.border)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: t.accent),
                    icon: Icon(Icons.add_rounded, color: t.primaryDark),
                    onPressed: () async {
                      final txt = _planCtrl.text.trim();
                      if (txt.isEmpty) return;
                      _planCtrl.clear();
                      await widget.store.addPlannerItem(widget.faculty, _planDay, txt);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (plans.isEmpty)
                Text('رتّب خطتك الأسبوعية الخاصة بـ ${widget.faculty}.', style: TextStyle(fontSize: 12, color: t.muted))
              else
                ...plans.map((p) => Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: t.canvas, borderRadius: BorderRadius.circular(12), border: Border.all(color: t.border)),
                      child: Row(
                        children: [
                          Checkbox(
                            value: p['done'] == true,
                            activeColor: t.primary,
                            onChanged: (_) => widget.store.togglePlannerItem(widget.faculty, p['id'].toString()),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p['day'].toString(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: t.accent)),
                                Text(
                                  p['title'].toString(),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: t.ink,
                                    decoration: p['done'] == true ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18, color: Colors.redAccent),
                            onPressed: () => widget.store.deletePlannerItem(widget.faculty, p['id'].toString()),
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDailyQuestion(FacultyThemeData t) {
    final item = _branchQuestions[_qIdx % _branchQuestions.length];
    final isTf = item['type'] == 'tf';
    final exp = (item['exp'] ?? '').toString();
    final answered = isTf ? _tfPicked != null : _qPicked != null;
    final isCorrect = isTf ? _tfPicked == item['isTrue'] : _qPicked == item['correct'];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _sectionCard(
          t,
          title: isTf ? 'سؤال صح وخطأ — ${widget.faculty}' : 'سؤال اليوم العشوائي — ${widget.faculty}',
          icon: Icons.quiz_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item['q'].toString(), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: t.ink, height: 1.5)),
              const SizedBox(height: 14),
              if (isTf)
                Row(
                  children: [
                    Expanded(
                      child: _tfChoiceBtn(t, label: 'صح', value: true, expected: item['isTrue'] as bool),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _tfChoiceBtn(t, label: 'خطأ', value: false, expected: item['isTrue'] as bool),
                    ),
                  ],
                )
              else
                ...List.generate((item['options'] as List).length, (i) {
                  final opt = (item['options'] as List)[i].toString();
                  final isRight = i == item['correct'];
                  final isPicked = _qPicked == i;
                  Color border = t.border;
                  Color bg = t.canvas;
                  if (answered) {
                    if (isRight) {
                      border = Colors.green;
                      bg = Colors.green.withOpacity(0.12);
                    } else if (isPicked) {
                      border = Colors.redAccent;
                      bg = Colors.redAccent.withOpacity(0.12);
                    }
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: answered ? null : () => setState(() => _qPicked = i),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border, width: 1.4)),
                        child: Text(opt, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: t.ink)),
                      ),
                    ),
                  );
                }),
              if (answered) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (isCorrect ? Colors.green : Colors.orange).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isCorrect ? Colors.green : Colors.orange),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isCorrect ? 'إجابة صحيحة! أحسنت 👏' : 'إجابة غير صحيحة — راجع التفسير:',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: isCorrect ? Colors.green.shade800 : Colors.orange.shade900),
                      ),
                      const SizedBox(height: 4),
                      Text('سبب صحة الجواب: $exp', style: TextStyle(fontSize: 12, color: t.ink, height: 1.45)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: t.primaryDark, foregroundColor: t.accentLight, padding: const EdgeInsets.symmetric(vertical: 12)),
                  icon: const Icon(Icons.shuffle_rounded),
                  label: const Text('سؤال عشوائي آخر', style: TextStyle(fontWeight: FontWeight.w900)),
                  onPressed: () {
                    setState(() {
                      _qIdx = (_qIdx + 1 + Random().nextInt(max(1, _branchQuestions.length - 1))) % _branchQuestions.length;
                      _qPicked = null;
                      _tfPicked = null;
                    });
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tfChoiceBtn(FacultyThemeData t, {required String label, required bool value, required bool expected}) {
    final answered = _tfPicked != null;
    final picked = _tfPicked == value;
    final isRight = value == expected;
    Color bg = t.canvas;
    Color border = t.border;
    if (answered) {
      if (isRight) {
        bg = Colors.green.withOpacity(0.14);
        border = Colors.green;
      } else if (picked) {
        bg = Colors.redAccent.withOpacity(0.14);
        border = Colors.redAccent;
      }
    }
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: answered ? null : () => setState(() => _tfPicked = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border, width: 1.5)),
        child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: t.ink)),
      ),
    );
  }

  Widget _buildSmartCenter(FacultyThemeData t) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _sectionCard(
          t,
          title: _pomoBreak ? 'المركز الذكي — استراحة قصيرة (5 د)' : 'المركز الذكي — جلسة تركيز (25 د)',
          icon: Icons.psychology_rounded,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 150,
                height: 150,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: t.primaryDark,
                  border: Border.all(color: t.accent, width: 4),
                ),
                child: Text(_fmt(_pomoSeconds), style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: t.accentLight)),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: t.primary, foregroundColor: Colors.white),
                    icon: Icon(_pomoRunning ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    label: Text(_pomoRunning ? 'إيقاف مؤقت' : 'بدء الجلسة', style: const TextStyle(fontWeight: FontWeight.w900)),
                    onPressed: _togglePomodoro,
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('إعادة'),
                    onPressed: () {
                      _pomoTimer?.cancel();
                      setState(() {
                        _pomoRunning = false;
                        _pomoBreak = false;
                        _pomoSeconds = 25 * 60;
                      });
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBranchBadges(FacultyThemeData t) {
    final doneTasks = widget.store.tasks.where((e) => (e.faculty == widget.faculty || e.faculty.isEmpty) && e.done).length;
    final badges = [
      {'title': 'انطلاقة القسم', 'desc': 'فتح أدوات ${widget.faculty}', 'ok': true, 'icon': Icons.flag_rounded},
      {'title': 'منظّم المهام', 'desc': 'إنجاز مهمة يومية واحدة على الأقل', 'ok': doneTasks >= 1, 'icon': Icons.task_alt_rounded},
      {'title': 'المتفوق اليومي', 'desc': 'جمع 100 نقطة XP أو أكثر', 'ok': widget.store.xp >= 100, 'icon': Icons.workspace_premium_rounded},
      {'title': 'نجم الاختبارات', 'desc': 'إنهاء اختبار مؤقت واحد على الأقل', 'ok': widget.store.completedExams >= 1, 'icon': Icons.emoji_events_rounded},
    ];
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: badges.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final b = badges[i];
        final ok = b['ok'] == true;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ok ? t.card : t.canvas,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ok ? t.accent : t.border, width: ok ? 1.5 : 1),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: ok ? t.primaryDark : t.border.withOpacity(0.5),
                child: Icon(b['icon'] as IconData, color: ok ? t.accentLight : t.muted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b['title'].toString(), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: t.ink)),
                    Text(b['desc'].toString(), style: TextStyle(fontSize: 11.5, color: t.muted)),
                  ],
                ),
              ),
              Icon(ok ? Icons.verified_rounded : Icons.lock_outline_rounded, color: ok ? t.accent : t.muted),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNursingClinicalTools(FacultyThemeData t) {
    final apgar = _apgarAppearance + _apgarPulse + _apgarGrimace + _apgarActivity + _apgarRespiration;
    final apgarStatus = apgar >= 7
        ? 'طبيعي ومستقر (7–10)'
        : apgar >= 4
            ? 'اكتئاب متوسط — يتطلب مراقبة ودعم تنفسي (4–6)'
            : 'حالة حرجة — يتطلب إنعاشاً فورياً (<4)';
    final vol = double.tryParse(_ivVolCtrl.text.trim()) ?? 0;
    final hrs = double.tryParse(_ivHoursCtrl.text.trim()) ?? 0;
    final mlHr = hrs > 0 ? vol / hrs : 0;
    final gttMin = hrs > 0 ? (vol * _ivDropFactor) / (hrs * 60) : 0;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: t.primaryDark,
            foregroundColor: t.accentLight,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: const Icon(Icons.menu_book_rounded),
          label: const Text('فتح المراجع الطبية (513 دواء • 503 تحاليل • 2000 اختصار • 889 مصطلح)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5)),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalReferenceScreen(store: widget.store))),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          t,
          title: 'حاسبة APGAR (كلية التمريض حصراً)',
          icon: Icons.child_care_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _apgarRow(t, 'اللون (Appearance)', _apgarAppearance, (v) => setState(() => _apgarAppearance = v)),
              _apgarRow(t, 'النبض (Pulse)', _apgarPulse, (v) => setState(() => _apgarPulse = v)),
              _apgarRow(t, 'الاستجابة (Grimace)', _apgarGrimace, (v) => setState(() => _apgarGrimace = v)),
              _apgarRow(t, 'المقوية العضلية (Activity)', _apgarActivity, (v) => setState(() => _apgarActivity = v)),
              _apgarRow(t, 'التنفس (Respiration)', _apgarRespiration, (v) => setState(() => _apgarRespiration = v)),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: t.primaryDark, borderRadius: BorderRadius.circular(14)),
                child: Column(
                  children: [
                    Text('النتيجة: $apgar / 10', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: t.accentLight)),
                    const SizedBox(height: 2),
                    Text(apgarStatus, style: const TextStyle(fontSize: 12, color: Colors.white), textAlign: TextAlign.center),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          t,
          title: 'حاسبة معدل التسريب الوريدي (IV Drip)',
          icon: Icons.water_drop_rounded,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ivVolCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(labelText: 'الحجم (mL)', filled: true, fillColor: t.canvas, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _ivHoursCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(labelText: 'المدة (ساعات)', filled: true, fillColor: t.canvas, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('معامل القطرات: ', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.ink)),
                  const SizedBox(width: 6),
                  DropdownButton<int>(
                    value: _ivDropFactor,
                    items: const [10, 15, 20, 60].map((v) => DropdownMenuItem(value: v, child: Text('$v gtt/mL'))).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _ivDropFactor = v);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: t.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: t.primary)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text('${gttMin.round()} gtt/min', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: t.primaryDark)),
                    Text('${mlHr.round()} mL/hr', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: t.primaryDark)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          t,
          title: 'مرجع أدوية الطوارئ السريعة',
          icon: Icons.medical_services_rounded,
          child: Column(
            children: [
              const _MedRefRow(name: 'Adrenaline (Epinephrine)', note: '1 mg IV كل 3–5 دقائق في توقف القلب (للمرجعية الأكاديمية فقط).'),
              const _MedRefRow(name: 'Atropine', note: '1 mg IV كل 3–5 دقائق في بطء القلب العرضي (الحد الأقصى 3 mg).'),
              const _MedRefRow(name: 'Amiodarone', note: '300 mg IV دفعة أولى في الرجفان البطيني المقاوم.'),
              const _MedRefRow(name: 'Naloxone', note: 'ترياق الجرعات الزائدة من الأفيونات تحت إشراف طبي.'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _apgarRow(FacultyThemeData t, String label, int val, ValueChanged<int> onChanged) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.ink))),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('0')),
                ButtonSegment(value: 1, label: Text('1')),
                ButtonSegment(value: 2, label: Text('2')),
              ],
              selected: {val},
              onSelectionChanged: (s) => onChanged(s.first),
            ),
          ],
        ),
      );

  Widget _sectionCard(FacultyThemeData t, {required String title, required IconData icon, required Widget child}) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: t.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: t.accent, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: t.ink))),
              ],
            ),
            const Divider(height: 18),
            child,
          ],
        ),
      );
}

class _MedRefRow extends StatelessWidget {
  final String name;
  final String note;
  const _MedRefRow({required this.name, required this.note});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.medication_rounded, size: 17, color: Colors.teal),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
                  Text(note, style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                ],
              ),
            ),
          ],
        ),
      );
}
