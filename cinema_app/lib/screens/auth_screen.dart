import 'package:flutter/material.dart';
import '../api/api.dart';
import '../state/session.dart';
import '../ui/theme.dart';
import '../ui/widgets/common.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _register = false;
  bool _loading = false;
  bool _obscure = true;
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController(text: 'demo@cinema.test');
  final _phone = TextEditingController();
  final _password = TextEditingController(text: 'password123');
  Map<String, String> _serverErrors = {};

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverErrors = {});
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final s = SessionScope.read(context);
    try {
      if (_register) {
        await s.register(_name.text.trim(), _email.text.trim(), _phone.text.trim(), _password.text);
      } else {
        await s.login(_email.text.trim(), _password.text);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _serverErrors = e.fieldErrors.map((k, v) => MapEntry(k, v.first)));
      if (e.fieldErrors.isEmpty) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toggle() {
    setState(() {
      _register = !_register;
      _serverErrors = {};
      if (_register) {
        _email.clear();
        _password.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -120,
            right: -100,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [C.accent.withValues(alpha: 0.25), Colors.transparent])),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.movie_filter_rounded, size: 44, color: C.accent),
                      const SizedBox(height: 22),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Text(_register ? 'Create your\naccount' : 'Your seat\nis waiting.', key: ValueKey(_register), style: T.h1.copyWith(fontSize: 38)),
                      ),
                      const SizedBox(height: 10),
                      Text(_register ? 'Book tickets in seconds and keep them all in one place.' : 'Log in to book tickets at Layar cinemas.', style: T.body.copyWith(color: C.mute)),
                      const SizedBox(height: 30),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        child: Column(
                          children: [
                            if (_register) ...[
                              _field(_name, 'Full name', Icons.person_outline_rounded, 'name', validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your name' : null),
                              const SizedBox(height: 12),
                              _field(_phone, 'Phone (optional)', Icons.phone_outlined, 'phone', keyboard: TextInputType.phone),
                              const SizedBox(height: 12),
                            ],
                          ],
                        ),
                      ),
                      _field(_email, 'Email', Icons.alternate_email_rounded, 'email',
                          keyboard: TextInputType.emailAddress, validator: (v) => (v ?? '').contains('@') ? null : 'Enter a valid email'),
                      const SizedBox(height: 12),
                      _field(
                        _password,
                        'Password',
                        Icons.lock_outline_rounded,
                        'password',
                        obscure: _obscure,
                        suffix: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: C.mute),
                        ),
                        validator: (v) => (v ?? '').length < (_register ? 8 : 1) ? (_register ? 'At least 8 characters' : 'Enter your password') : null,
                      ),
                      const SizedBox(height: 26),
                      PrimaryButton(label: _register ? 'Create account' : 'Log in', loading: _loading, onTap: _submit),
                      const SizedBox(height: 18),
                      Center(
                        child: TextButton(
                          onPressed: _loading ? null : _toggle,
                          child: Text.rich(TextSpan(
                            text: _register ? 'Already have an account? ' : 'New to Layar? ',
                            style: const TextStyle(color: C.mute),
                            children: [TextSpan(text: _register ? 'Log in' : 'Sign up', style: const TextStyle(color: C.accent, fontWeight: FontWeight.w700))],
                          )),
                        ),
                      ),
                      if (!_register) Center(child: Text('Demo: demo@cinema.test · password123', style: T.label.copyWith(fontSize: 11))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label, IconData icon, String key,
      {bool obscure = false, Widget? suffix, TextInputType? keyboard, String? Function(String?)? validator}) {
    return TextFormField(
      controller: c,
      obscureText: obscure,
      keyboardType: keyboard,
      style: const TextStyle(color: C.ink),
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: C.mute, size: 20),
        suffixIcon: suffix,
        errorText: _serverErrors[key],
      ),
    );
  }
}
