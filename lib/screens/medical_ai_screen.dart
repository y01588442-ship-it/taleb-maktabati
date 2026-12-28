import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/faculty_theme.dart';
import '../services/app_store.dart';

/// شاشة «المساعد الطبي الذكي» داخل تطبيق مكتبتي
/// - يبحث محلياً أولاً داخل ملفات المراجع الطبية (RAG على الجهاز: الأدوية، التحاليل، الاختصارات، المصطلحات، NANDA-I)
/// - يرسل السؤال مع المراجع المطابقة إلى Cloudflare Worker الآمن (بدون أي مفتاح API داخل التطبيق)
/// - في حال عدم تفعيل المسار على الـ Worker أو عدم وجود إنترنت يعرض نتائج البحث المحلي مباشرة
class MedicalAiScreen extends StatefulWidget {
  final AppStore store;
  const MedicalAiScreen({super.key, required this.store});

  @override
  State<MedicalAiScreen> createState() => _MedicalAiScreenState();
}

class _MedicalAiScreenState extends State<MedicalAiScreen> {
  static const String _workerUrl = 'https://maktabati-push.y01588442.workers.dev/medical-ai';
  static const int _freeDailyLimit = 10;

  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  bool _loadingRefs = true;
  bool _sending = false;
  int _usedToday = 0;

  List<Map<String, dynamic>> _drugs = [];
  List<List<dynamic>> _labs = [];
  List<List<dynamic>> _abbrs = [];
  List<List<dynamic>> _glossary = [];
  List<dynamic> _dxData = [];

  final List<_AiMsg> _messages = [
    _AiMsg(
      isUser: false,
      text: 'أهلاً بك في المساعد الطبي الذكي 🩺\n\n'
          'اسألني عن أي دواء، تحليل مخبري، اختصار طبي، مصطلح أو تشخيص NANDA-I.\n'
          'أبحث أولاً داخل مراجع مكتبتي المحلية ثم أقدّم لك شرحاً تعليمياً منظماً.',
      sources: const [],
    ),
  ];

  static const List<String> _quickPrompts = [
    'ما استخدامات الأدرينالين؟',
    'القيمة الطبيعية للهيموغلوبين',
    'معنى اختصار ECG و SpO2',
    'تشخيص ألم الصدر NANDA',
  ];

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String _todayKey() {
    final n = DateTime.now();
    return 'med_ai_count_${n.year}_${n.month}_${n.day}';
  }

  Future<void> _initData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final used = prefs.getInt(_todayKey()) ?? 0;

      Future<dynamic> loadJson(String name) async =>
          jsonDecode(await rootBundle.loadString('assets/data/$name'));

      final res = await Future.wait([
        loadJson('drugs.json'),
        loadJson('lab_items.json'),
        loadJson('abbr.json'),
        loadJson('glossary.json'),
        loadJson('dx_data.json'),
      ]);
      if (!mounted) return;
      setState(() {
        _usedToday = used;
        _drugs = (res[0] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _labs = (res[1] as List).whereType<List>().toList();
        _abbrs = (res[2] as List).whereType<List>().toList();
        _glossary = (res[3] as List).whereType<List>().toList();
        _dxData = (res[4] as List);
        _loadingRefs = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingRefs = false);
    }
  }

  List<String> _extractLocalContext(String query) {
    final q = query.trim().toLowerCase();
    final tokens = q
        .split(RegExp(r'[\s،,.؟?]+'))
        .where((w) => w.length >= 2 && !const {'ما', 'هي', 'هو', 'عن', 'في', 'من', 'مع', 'على', 'شرح', 'اشرح', 'معنى', 'قيمة', 'قيم', 'ماهو', 'ماهي'}.contains(w))
        .toList();
    if (tokens.isEmpty) return [];

    int score(String text) {
      final lower = text.toLowerCase();
      int s = 0;
      for (final tok in tokens) {
        if (lower.contains(tok)) s++;
      }
      return s;
    }

    final scored = <MapEntry<int, String>>[];

    for (final d in _drugs) {
      final line = 'دواء: ${d['ar'] ?? ''} (${d['en'] ?? ''}) — التصنيف: ${d['cls'] ?? ''} — الاستخدام: ${d['ind'] ?? d['use'] ?? ''} — التحذير: ${d['warn'] ?? ''}';
      final sc = score(line);
      if (sc > 0) scored.add(MapEntry(sc, line));
    }
    for (final l in _labs) {
      if (l.length < 4) continue;
      final line = 'تحليل: ${l[2]} (${l[1]}) — الطبيعي: ${l[3]}';
      final sc = score(line);
      if (sc > 0) scored.add(MapEntry(sc, line));
    }
    for (final a in _abbrs) {
      if (a.length < 3) continue;
      final line = 'اختصار: ${a[0]} = ${a[1]} (${a[2]})';
      final sc = score(line);
      if (sc > 0) scored.add(MapEntry(sc, line));
    }
    for (final g in _glossary) {
      if (g.length < 2) continue;
      final line = 'مصطلح: ${g[0]} — ${g[1]}';
      final sc = score(line);
      if (sc > 0) scored.add(MapEntry(sc, line));
    }
    for (final dx in _dxData) {
      final line = 'NANDA-I: ${dx is Map ? "${dx['name'] ?? ''} — ${dx['def'] ?? ''}" : dx.toString()}';
      final sc = score(line);
      if (sc > 0) scored.add(MapEntry(sc, line));
    }

    scored.sort((a, b) => b.key.compareTo(a.key));
    return scored.take(5).map((e) => e.value).toList();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _inputCtrl.text).trim();
    if (text.isEmpty || _sending) return;

    if (!widget.store.isActivated && _usedToday >= _freeDailyLimit) {
      setState(() {
        _messages.add(_AiMsg(
          isUser: false,
          text: 'وصلت إلى الحد اليومي المجاني ($_freeDailyLimit أسئلة). فعّل حسابك بكود مكتبتي لفتح أسئلة غير محدودة، أو أعد المحاولة غداً.',
          sources: const [],
        ));
      });
      _scrollDown();
      return;
    }

    _inputCtrl.clear();
    final localHits = _extractLocalContext(text);

    setState(() {
      _messages.add(_AiMsg(isUser: true, text: text, sources: const []));
      _sending = true;
    });
    _scrollDown();

    String reply;
    try {
      final resp = await http
          .post(
            Uri.parse(_workerUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'question': text,
              'context': localHits,
              'faculty': widget.store.selectedFaculty,
            }),
          )
          .timeout(const Duration(seconds: 22));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map;
        reply = (data['answer'] ?? data['reply'] ?? '').toString().trim();
        if (reply.isEmpty) {
          reply = _localFallbackReply(localHits);
        }
        final prefs = await SharedPreferences.getInstance();
        _usedToday++;
        await prefs.setInt(_todayKey(), _usedToday);
      } else {
        reply = _localFallbackReply(localHits, workerOffline: true);
      }
    } catch (_) {
      reply = _localFallbackReply(localHits, workerOffline: true);
    }

    if (!mounted) return;
    setState(() {
      _sending = false;
      _messages.add(_AiMsg(isUser: false, text: reply, sources: localHits));
    });
    _scrollDown();
  }

  String _localFallbackReply(List<String> hits, {bool workerOffline = false}) {
    final prefix = workerOffline
        ? 'تم البحث مباشرة داخل مراجع مكتبتي المحلية (الذكاء الاصطناعي السحابي غير متصل حالياً أو قيد التفعيل):\n\n'
        : '';
    if (hits.isEmpty) {
      return '${prefix}لم أجد نتيجة مطابقة حرفياً داخل المراجع المحلية. جرّب كتابة كلمة مفتاحية أوضح (اسم دواء، اختصار، أو تحليل بالعربي أو الإنجليزي).';
    }
    return '$prefix${hits.map((h) => '• $h').join('\n\n')}';
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = FacultyThemeData.forFaculty(widget.store.selectedFaculty, dark: widget.store.darkMode);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: t.canvas,
        appBar: AppBar(
          backgroundColor: t.primaryDark,
          foregroundColor: t.accentLight,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المساعد الطبي الذكي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
              Text('مرتبط بمراجع مكتبتي المحلية', style: TextStyle(fontSize: 10.5, color: Colors.white70)),
            ],
          ),
          actions: [
            if (!widget.store.isActivated)
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                    child: Text('${(_freeDailyLimit - _usedToday).clamp(0, _freeDailyLimit)}/$_freeDailyLimit اليوم',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Colors.white)),
                  ),
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              color: const Color(0xFFFFFBEB),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFFB45309)),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'إجابات تعليمية ومراجعة دراسية للطلاب فقط، وليست بديلاً عن استشارة الطبيب المختص.',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                    ),
                  ),
                ],
              ),
            ),
            if (!_loadingRefs)
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  children: _quickPrompts
                      .map((p) => Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ActionChip(
                              backgroundColor: t.card,
                              side: BorderSide(color: t.border),
                              label: Text(p, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: t.ink)),
                              onPressed: () => _send(p),
                            ),
                          ))
                      .toList(),
                ),
              ),
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                itemCount: _messages.length + (_sending ? 1 : 0),
                itemBuilder: (_, i) {
                  if (_sending && i == _messages.length) {
                    return Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: t.border)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: t.primary)),
                            const SizedBox(width: 8),
                            Text('جاري البحث في المراجع وتحضير الإجابة...', style: TextStyle(fontSize: 11.5, color: t.muted, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    );
                  }
                  final m = _messages[i];
                  return Align(
                    alignment: m.isUser ? Alignment.centerLeft : Alignment.centerRight,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.84),
                      margin: const EdgeInsets.only(bottom: 9),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: m.isUser ? t.primaryDark : t.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: m.isUser ? t.primaryDark : t.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.text,
                            style: TextStyle(
                              fontSize: 12.8,
                              height: 1.5,
                              color: m.isUser ? Colors.white : t.ink,
                              fontWeight: m.isUser ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                          if (!m.isUser && m.sources.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'مستند إلى ${m.sources.length} مرجع محلي داخل مكتبتي',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: t.primary),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: 'اكتب سؤالك الطبي هنا...',
                          filled: true,
                          fillColor: t.card,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.border)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.border)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FloatingActionButton.small(
                      backgroundColor: t.primaryDark,
                      foregroundColor: t.accentLight,
                      onPressed: _sending ? null : _send,
                      child: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiMsg {
  final bool isUser;
  final String text;
  final List<String> sources;
  _AiMsg({required this.isUser, required this.text, required this.sources});
}
