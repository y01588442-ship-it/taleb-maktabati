import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models/app_models.dart';
import 'models/faculty_theme.dart';
import 'screens/auth_screen.dart';
import 'screens/medical_ai_screen.dart';
import 'screens/tabs/communities_tab.dart';
import 'screens/tabs/exams_tab.dart';
import 'screens/tabs/faculties_tab.dart';
import 'screens/tabs/home_tab.dart';
import 'screens/tabs/profile_tab.dart';
import 'services/alerts_service.dart';
import 'services/app_store.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.initLocal();
  runApp(MaktabatiNativeApp(store: store));
  unawaited(_initCloudInBackground(store));
}

Future<void> _initCloudInBackground(AppStore store) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: AppConst.firebaseApiKey,
          authDomain: AppConst.firebaseAuthDomain,
          projectId: AppConst.firebaseProjectId,
          storageBucket: AppConst.firebaseStorageBucket,
          messagingSenderId: AppConst.firebaseSenderId,
          appId: AppConst.firebaseAppId,
        ),
      );
    }
  } catch (_) {}
  try {
    store.attachFirebase(FirebaseFirestore.instance);
  } catch (_) {}
  try {
    await AlertsService.init();
  } catch (_) {}
}

class MaktabatiNativeApp extends StatelessWidget {
  final AppStore store;
  const MaktabatiNativeApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (_, __) {
        final t = store.activeTheme;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: AppConst.appName,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            useMaterial3: true,
            brightness: t.dark ? Brightness.dark : Brightness.light,
            scaffoldBackgroundColor: t.canvas,
            textTheme: GoogleFonts.tajawalTextTheme(
              t.dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
            ),
            colorScheme: ColorScheme.fromSeed(
              seedColor: t.primaryDark,
              brightness: t.dark ? Brightness.dark : Brightness.light,
              primary: t.primary,
              secondary: t.accent,
            ),
          ),
          home: store.isLoggedIn ? MaktabatiShell(store: store) : AuthScreen(store: store),
        );
      },
    );
  }
}

class MaktabatiShell extends StatefulWidget {
  final AppStore store;
  const MaktabatiShell({super.key, required this.store});

  @override
  State<MaktabatiShell> createState() => _MaktabatiShellState();
}

class _MaktabatiShellState extends State<MaktabatiShell> {
  int _tab = 0;
  bool _updateDialogShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoCheckModals());
    widget.store.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (!mounted || _updateDialogShown) return;
    if (_isNewerVersion(widget.store.latestVersion, AppConst.appVersion)) {
      _updateDialogShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showUpdateAvailable(widget.store.activeTheme);
      });
    }
  }

  bool _isNewerVersion(String remote, String local) {
    List<int> parse(String v) => v
        .replaceAll(RegExp(r'[^0-9.]'), '')
        .split('.')
        .where((e) => e.isNotEmpty)
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final r = parse(remote);
    final l = parse(local);
    final len = r.length > l.length ? r.length : l.length;
    for (var i = 0; i < len; i++) {
      final rv = i < r.length ? r[i] : 0;
      final lv = i < l.length ? l[i] : 0;
      if (rv != lv) return rv > lv;
    }
    return false;
  }

  Future<void> _autoCheckModals() async {
    if (!mounted) return;
    if (_isNewerVersion(widget.store.latestVersion, AppConst.appVersion)) {
      _updateDialogShown = true;
      _showUpdateAvailable(widget.store.activeTheme);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    const key = 'seen_changelog_v${AppConst.appVersion}';
    if (prefs.getBool(key) != true && mounted) {
      await prefs.setBool(key, true);
      _showWhatsNew(widget.store.activeTheme);
    }
  }

  Future<void> _openExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {
      try {
        await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      } catch (_) {}
    }
  }

  void _showUpdateAvailable(FacultyThemeData t) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.system_update_rounded, color: t.accent),
            const SizedBox(width: 8),
            Text('يتوفر تحديث جديد', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: t.ink)),
          ],
        ),
        content: Text(
          'تم إصدار نسخة أحدث (v${widget.store.latestVersion}) من تطبيق مكتبتي بميزات وتحسينات جديدة. نسختك الحالية: v${AppConst.appVersion}.',
          style: TextStyle(fontSize: 13, height: 1.5, color: t.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('لاحقاً', style: TextStyle(color: t.muted, fontWeight: FontWeight.w800)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: t.primaryDark, foregroundColor: t.accentLight),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('تحديث الآن', style: TextStyle(fontWeight: FontWeight.w900)),
            onPressed: () {
              Navigator.pop(ctx);
              _openExternalUrl(widget.store.updateUrl);
            },
          ),
        ],
      ),
    );
  }

  void _showWhatsNew(FacultyThemeData t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: t.accent),
            const SizedBox(width: 8),
            Text('ما الجديد', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: t.ink)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: t.primaryDark, borderRadius: BorderRadius.circular(99)),
              child: Text('v${AppConst.appVersion}', style: TextStyle(color: t.accentLight, fontSize: 11, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• قسم جديد: الأطلس والرسوم التشريحية (9 أجهزة جسمية) بمسميات عربية وإنجليزية وتكبير حتى 4×.', style: TextStyle(fontSize: 12.5, height: 1.5, color: t.ink)),
            const SizedBox(height: 6),
            Text('• استعادة كافة أدوات الفروع التفاعلية مع المخطط السني الكامل لكلية طب الأسنان.', style: TextStyle(fontSize: 12.5, height: 1.5, color: t.ink)),
            const SizedBox(height: 6),
            Text('• إصلاح زر أدوية الطوارئ (513 دواء) وإصلاح عرض الروابط وتفعيل الأكواد.', style: TextStyle(fontSize: 12.5, height: 1.5, color: t.ink)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => _openExternalUrl(AppConst.telegramUrl),
            child: Text('القناة الرسمية', style: TextStyle(color: t.primary, fontWeight: FontWeight.w800)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: t.primaryDark, foregroundColor: t.accentLight),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('رائع', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['مكتبتي', 'الكليات والمواد', 'الاختبارات المؤقتة', 'المجتمعات الطلابية', 'حسابي'];
    return AnimatedBuilder(
      animation: widget.store,
      builder: (_, __) {
        final t = widget.store.activeTheme;
        final pages = [
          HomeTab(store: widget.store, onNavigateTab: (i) => setState(() => _tab = i)),
          FacultiesTab(store: widget.store),
          ExamsTab(store: widget.store),
          CommunitiesTab(store: widget.store),
          ProfileTab(store: widget.store),
        ];
        return Scaffold(
          backgroundColor: t.canvas,
          extendBody: true,
          appBar: AppBar(
            backgroundColor: t.canvas,
            foregroundColor: t.ink,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(titles[_tab], style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: t.ink)),
            actions: [
              IconButton(
                tooltip: 'المساعد الذكي',
                icon: Icon(Icons.psychology_rounded, color: t.accent, size: 22),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalAiScreen(store: widget.store))),
              ),
              IconButton(
                tooltip: t.dark ? 'الوضع النهاري' : 'الوضع الليلي',
                icon: Icon(t.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, color: t.accent, size: 21),
                onPressed: widget.store.toggleDarkMode,
              ),
              IconButton(
                tooltip: 'ما الجديد',
                icon: Icon(Icons.auto_awesome_rounded, color: t.ink, size: 20),
                onPressed: () => _showWhatsNew(t),
              ),
              IconButton(
                tooltip: 'تحديث البيانات',
                icon: Icon(Icons.refresh_rounded, color: t.ink, size: 21),
                onPressed: widget.store.syncFromCloud,
              ),
            ],
          ),
          body: IndexedStack(index: _tab, children: pages),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Container(
                height: 62,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: t.card.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: t.border),
                  boxShadow: [
                    BoxShadow(
                      color: t.primaryDark.withOpacity(t.dark ? 0.55 : 0.14),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _navItem(t, 0, Icons.home_rounded, 'الرئيسية'),
                    _navItem(t, 1, Icons.school_rounded, 'الكليات'),
                    _navItem(t, 2, Icons.timer_rounded, 'الاختبارات'),
                    _navItem(t, 3, Icons.forum_rounded, 'المجتمعات'),
                    _navItem(t, 4, Icons.person_rounded, 'حسابي'),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _navItem(FacultyThemeData t, int idx, IconData icon, String label) {
    final active = _tab == idx;
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: () => setState(() => _tab = idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: active ? 14 : 10, vertical: 8),
        decoration: BoxDecoration(
          color: active ? t.primaryDark : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: active ? t.accentLight : t.muted),
            if (active) ...[
              const SizedBox(width: 5),
              Text(label, style: TextStyle(color: t.accentLight, fontSize: 11, fontWeight: FontWeight.w900)),
            ],
          ],
        ),
      ),
    );
  }
}
