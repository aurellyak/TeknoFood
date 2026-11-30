import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/common.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _username = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final auth = Supabase.instance.client.auth;
      if (_register) {
        final result = await auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          data: {'username': _username.text.trim()},
        );
        if (!mounted) return;
        if (result.session == null) {
          showMessage(
            context,
            'Pendaftaran dikirim. Jika verifikasi email aktif, buka emailmu sebelum login.',
          );
          setState(() => _register = false);
        }
      } else {
        await auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      // SessionGate reacts to the authenticated session automatically.
    } on AuthException catch (error) {
      if (mounted) showMessage(context, 'Autentikasi gagal: ${error.message}');
    } catch (error) {
      if (mounted) showMessage(context, 'Tidak dapat terhubung: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6, left: 4),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              28,
              MediaQuery.of(context).size.height * .12,
              28,
              28,
            ),
            children: [
              Text(
                _register ? 'Sign in' : 'Log In',
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 30),
              Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_register) ...[
                      _label('Username'),
                      TextFormField(
                        controller: _username,
                        decoration: const InputDecoration(
                          hintText: 'Masukkan username',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Username wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 18),
                    ],
                    _label('Email'),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        hintText: 'Masukkan email-mu',
                      ),
                      validator: (v) => v != null && v.trim().contains('@')
                          ? null
                          : 'Email tidak valid',
                    ),
                    const SizedBox(height: 18),
                    _label('Password'),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        hintText: 'Masukkan password',
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (v) => v != null && v.length >= 6
                          ? null
                          : 'Minimal 6 karakter',
                    ),
                    if (_register) ...[
                      const SizedBox(height: 18),
                      _label('Konfirmasi Password'),
                      TextFormField(
                        controller: _confirm,
                        obscureText: _obscure,
                        decoration: const InputDecoration(
                          hintText: 'Konfirmasi password',
                        ),
                        validator: (v) =>
                            v == _password.text ? null : 'Password tidak sama',
                      ),
                    ],
                    const SizedBox(height: 40),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(
                        _busy
                            ? 'Memproses...'
                            : _register
                            ? 'Daftar'
                            : 'Masuk',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() => _register = !_register),
                child: Text(
                  _register
                      ? 'Sudah punya akun? Masuk'
                      : 'Belum punya akun? Daftar',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
