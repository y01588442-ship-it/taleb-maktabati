import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'alerts.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

Future<void> _initServicesInBackground() async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    } catch (_) {}
    try {
      await AlertsService.init();
    } catch (_) {}
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF0B3B38),
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const MaktabatiApp());
  // Initialize Firebase & notifications in background so UI never hangs on slow internet
  unawaited(_initServicesInBackground());
}

class MaktabatiApp extends StatelessWidget {
  const MaktabatiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'مكتبتي',
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B3B38)),
        scaffoldBackgroundColor: const Color(0xFFF6F3EC),
      ),
      home: const MaktabatiShell(),
    );
  }
}

class MaktabatiShell extends StatefulWidget {
  const MaktabatiShell({super.key});

  @override
  State<MaktabatiShell> createState() => _MaktabatiShellState();
}

class _MaktabatiShellState extends State<MaktabatiShell> {
  WebViewController? _ctrl;
  bool _loading = true;
  String? _mainError;
  Timer? _hideLoaderTimer;

  @override
  void initState() {
    super.initState();
    _initWebView();
    // Failsafe: never keep the loading overlay stuck forever on slow internet
    _hideLoaderTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _loading) {
        setState(() => _loading = false);
      }
    });
  }

  @override
  void dispose() {
    _hideLoaderTimer?.cancel();
    super.dispose();
  }

  void _hideLoading() {
    _hideLoaderTimer?.cancel();
    if (mounted && _loading) {
      setState(() => _loading = false);
    }
  }

  void _initWebView() {
    try {
      final ctrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..enableZoom(false)
        ..setBackgroundColor(const Color(0xFFF6F3EC))
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (int progress) {
              if (progress >= 45) _hideLoading();
            },
            onPageFinished: (_) {
              _hideLoading();
            },
            onWebResourceError: (WebResourceError err) {
              // Ignore sub-resource errors (e.g. fonts/CDNs on slow network)
              if (err.isForMainFrame == true && mounted) {
                setState(() {
                  _mainError = err.description;
                  _loading = false;
                });
              }
            },
            onNavigationRequest: (NavigationRequest req) {
              if (!req.isMainFrame) return NavigationDecision.navigate;
              final url = req.url;
              if (url.startsWith('http://') ||
                  url.startsWith('https://') ||
                  url.startsWith('tg://') ||
                  url.startsWith('whatsapp://') ||
                  url.startsWith('mailto:') ||
                  url.startsWith('tel:')) {
                if (!url.contains('firebaseapp.com') &&
                    !url.contains('accounts.google.com') &&
                    !url.contains('googleusercontent.com')) {
                  launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                  return NavigationDecision.prevent;
                }
              }
              return NavigationDecision.navigate;
            },
          ),
        )
        ..loadFlutterAsset('assets/www/index.html');
      _ctrl = ctrl;
    } catch (e) {
      _loading = false;
      _mainError = e.toString();
    }
  }

  void _retry() {
    setState(() {
      _mainError = null;
      _loading = true;
    });
    _hideLoaderTimer?.cancel();
    _hideLoaderTimer = Timer(const Duration(seconds: 3), _hideLoading);
    _ctrl?.loadFlutterAsset('assets/www/index.html');
  }

  @override
  Widget build(BuildContext context) {
    final c = _ctrl;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (c != null && await c.canGoBack()) {
          await c.goBack();
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B3B38),
        body: SafeArea(
          child: Stack(
            children: [
              if (c != null && _mainError == null)
                WebViewWidget(controller: c)
              else
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'تعذّر تحميل واجهة التطبيق',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        if (_mainError != null)
                          Text(
                            _mainError!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _retry,
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_loading)
                const ColoredBox(
                  color: Color(0xFFF6F3EC),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: Color(0xFF0B3B38)),
                        SizedBox(height: 14),
                        Text(
                          'مكتبتي',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0B3B38)),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'تصميم وتطوير التطبيق من قبل فريق مختص',
                          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
