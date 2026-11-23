import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme.dart';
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
    _email.dispose(); _password.dispose(); _confirm.dispose(); _username.dispose();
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
          showMessage(context, 'Pendaftaran dikirim. Jika verifikasi email aktif, buka emailmu sebelum login.');
          setState(() => _register = false);
        }
      } else {
        await auth.signInWithPassword(email: _email.text.trim(), password: _password.text);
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

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 450),
      child: ListView(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        children: [
          const SizedBox(height: 30),
          Align(alignment: Alignment.centerLeft, child: Container(
            width: 58, height: 58,
            decoration: BoxDecoration(color: Brand.blue, borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.lunch_dining, color: Colors.white, size: 32),
          )),
          const SizedBox(height: 24),
          Text(_register ? 'Buat akun TeknoFood' : 'Selamat datang!',
            style: const TextStyle(color: Brand.ink, fontSize: 27, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(_register ? 'Daftar sebagai customer menggunakan email.' : 'Masuk untuk memesan makanan dari kantin kampus.',
            style: const TextStyle(color: Brand.muted)),
          const SizedBox(height: 28),
          WhitePanel(child: Form(key: _form, child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_register) ...[
                const Text('Username', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 7),
                TextFormField(controller: _username,
                  decoration: const InputDecoration(hintText: 'Masukkan username'),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Username wajib diisi' : null),
                const SizedBox(height: 16),
              ],
              const Text('Email', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 7),
              TextFormField(controller: _email, keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(hintText: 'Masukkan email-mu'),
                validator: (v) => v != null && v.trim().contains('@') ? null : 'Email tidak valid'),
              const SizedBox(height: 16),
              const Text('Password', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 7),
              TextFormField(controller: _password, obscureText: _obscure,
                decoration: InputDecoration(hintText: 'Masukkan password',
                  suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
                validator: (v) => v != null && v.length >= 6 ? null : 'Minimal 6 karakter'),
              if (_register) ...[
                const SizedBox(height: 16),
                const Text('Konfirmasi Password', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 7),
                TextFormField(controller: _confirm, obscureText: _obscure,
                  decoration: const InputDecoration(hintText: 'Konfirmasi password'),
                  validator: (v) => v == _password.text ? null : 'Password tidak sama'),
              ],
              const SizedBox(height: 24),
              FilledButton(onPressed: _busy ? null : _submit,
                child: Text(_busy ? 'Memproses...' : _register ? 'Daftar' : 'Masuk')),
            ],
          ))),
          const SizedBox(height: 18),
          TextButton(onPressed: _busy ? null : () {
              setState(() => _register = !_register);
            }, child: Text(_register ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar')),
        ],
      ),
    ))),
  );
}
