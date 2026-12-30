import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_store.dart';

/// شاشة إنشاء حساب نظامي وتسجيل الدخول عند أول فتح لتطبيق مكتبتي
/// (مرتبطة تلقائياً بـ student_profiles و public_profiles على Firebase nurs-study)
class AuthScreen extends StatefulWidget {
  final AppStore store;
  const AuthScreen({super.key, required this.store});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = false;
  bool _busy = false;
  bool _obscurePwd = true;
  String? _error;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _loginIdCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  late String _faculty;
  int _year = 1;

  @override
  void initState() {
    super.initState();
    _faculty = widget.store.faculties.contains(widget.store.selectedFaculty)
        ? widget.store.selectedFaculty
        : widget.store.faculties.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _loginIdCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _busy = true;
    });
    String? err;
    if (_isLogin) {
      err = await widget.store.loginStudent(_loginIdCtrl.text.trim(), _pwdCtrl.text);
    } else {
      err = await widget.store.registerStudent(
        name: _nameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        password: _pwdCtrl.text,
        faculty: _faculty,
        year: _year,
      );
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  Future<void> _openForgotPasswordDialog() async {
    final initial = _loginIdCtrl.text.trim();
    final emailCtrl = TextEditingController(text: initial.contains('@') ? initial : '');
    final t = widget.store.activeTheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('استعادة كلمة المرور عبر البريد', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'أدخل بريدك الإلكتروني المسجّل في التطبيق، وسيصلك رابط مباشر لإعادة تعيين كلمة المرور فوراً (تفقّد البريد الوارد أو الرسائل غير المرغوب فيها Spam).',
                style: TextStyle(fontSize: 12, height: 1.45),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  prefixIcon: Icon(Icons.email_rounded),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: t.primaryDark, foregroundColor: t.accentLight),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إرسال رابط الاستعادة'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      final email = emailCtrl.text.trim();
      final msg = email.contains('@')
          ? (await widget.store.sendPasswordResetEmailLink(email) ?? 'تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني.')
          : 'يرجى إدخال بريد إلكتروني صحيح.';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    }
    emailCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.store.activeTheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: t.canvas,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  children: [
                    // شعار التطبيق
                    Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [BoxShadow(color: t.primaryDark.withOpacity(0.22), blurRadius: 20, offset: const Offset(0, 8))],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Image.asset('assets/icon.png', fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      AppConst.appName,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: t.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isLogin ? 'سجّل دخولك للوصول إلى حسابك وموادك' : 'أنشئ حسابك الدراسي الرسمي للمتابعة',
                      style: TextStyle(fontSize: 12.5, color: t.muted, fontWeight: FontWeight.w700),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),

                    // زر التبديل بين إنشاء حساب / تسجيل دخول
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: t.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: t.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _modeBtn(t, label: 'إنشاء حساب جديد', active: !_isLogin, onTap: () => setState(() {
                              _isLogin = false;
                              _error = null;
                            })),
                          ),
                          Expanded(
                            child: _modeBtn(t, label: 'تسجيل الدخول', active: _isLogin, onTap: () => setState(() {
                              _isLogin = true;
                              _error = null;
                            })),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: t.card,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: t.border),
                        boxShadow: [BoxShadow(color: t.primaryDark.withOpacity(0.06), blurRadius: 18, offset: const Offset(0, 6))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!_isLogin) ...[
                            TextField(
                              controller: _nameCtrl,
                              decoration: _dec(t, 'الاسم الثلاثي النظامي', Icons.person_rounded),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              decoration: _dec(t, 'البريد الإلكتروني الرسمي', Icons.email_rounded),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: _dec(t, 'رقم الهاتف', Icons.phone_rounded),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              value: _faculty,
                              decoration: _dec(t, 'الكلية / الفرع', Icons.school_rounded),
                              items: widget.store.faculties.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _faculty = v);
                              },
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<int>(
                              value: _year,
                              decoration: _dec(t, 'السنة الدراسية', Icons.calendar_today_rounded),
                              items: [1, 2, 3, 4, 5, 6].map((y) => DropdownMenuItem(value: y, child: Text('السنة $y'))).toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _year = v);
                              },
                            ),
                          ] else ...[
                            TextField(
                              controller: _loginIdCtrl,
                              decoration: _dec(t, 'البريد الإلكتروني أو رقم الهاتف أو المعرّف', Icons.email_rounded),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'سيتم البحث عن حسابك في قاعدة البيانات السحابية لاسترجاع اسمك وفرعك وسنتك تلقائياً.',
                              style: TextStyle(fontSize: 11.5, color: t.muted, height: 1.45),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextField(
                            controller: _pwdCtrl,
                            obscureText: _obscurePwd,
                            decoration: _dec(t, 'كلمة المرور (6 أحرف على الأقل)', Icons.lock_rounded).copyWith(
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePwd ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: t.muted),
                                onPressed: () => setState(() => _obscurePwd = !_obscurePwd),
                              ),
                            ),
                          ),
                          if (_isLogin)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: _openForgotPasswordDialog,
                                child: Text('نسيت كلمة المرور؟', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: t.primary)),
                              ),
                            ),
                          if (_error != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                              ),
                              child: Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.w800)),
                            ),
                          ],
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: t.primaryDark,
                              foregroundColor: t.accentLight,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: t.accentLight))
                                : Text(_isLogin ? 'دخول إلى حسابي' : 'إنشاء الحساب والمتابعة', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppConst.footerCredit,
                      style: TextStyle(fontSize: 11, color: t.muted, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeBtn(dynamic t, {required String label, required bool active, required VoidCallback onTap}) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? t.primaryDark : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: active ? t.accentLight : t.muted,
            ),
          ),
        ),
      );

  InputDecoration _dec(dynamic t, String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: t.primary, size: 20),
        filled: true,
        fillColor: t.canvas,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: t.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: t.border)),
      );
}
