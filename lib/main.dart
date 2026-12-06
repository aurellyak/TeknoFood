import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme.dart';
import 'data/customer_repository.dart';
import 'screens/auth_screen.dart';
import 'screens/customer_shell.dart';
import 'screens/courier_shell.dart';
import 'screens/kantin_shell.dart';
import 'widgets/common.dart';

const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_url.isEmpty || _key.isEmpty) {
    runApp(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Koneksi belum dikonfigurasi. Lihat README.md: jalankan dengan --dart-define-from-file=env.json.',
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }
  await Supabase.initialize(url: _url, publishableKey: _key);
  runApp(const TeknoFoodApp());
}

final _customerTheme = buildAppTheme();
final _kantinTheme = buildKantinTheme();
final themeNotifier = ValueNotifier<ThemeData>(_customerTheme);

void _applyTheme(String role) {
  final next = (role == 'kantin' || role == 'kurir')
      ? _kantinTheme
      : _customerTheme;
  if (identical(themeNotifier.value, next)) return;
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => themeNotifier.value = next,
  );
}

class TeknoFoodApp extends StatelessWidget {
  const TeknoFoodApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeData>(
    valueListenable: themeNotifier,
    builder: (context, theme, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TeknoFood',
      theme: theme,
      builder: (context, child) => ColoredBox(
        color: const Color(0xFFDDE3E8),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ClipRect(child: child),
          ),
        ),
      ),
      home: const SessionGate(),
    ),
  );
}

/// Single auth / role entry point; role never chosen from client registration.
class SessionGate extends StatefulWidget {
  const SessionGate({super.key});
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  late final StreamSubscription<AuthState> _authSub;
  Future<Map<String, dynamic>>? _profile;
  String? _profileForUid;

  void _resolveProfile() {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      _profile = null;
      _profileForUid = null;
    } else if (_profileForUid != user.id) {
      _profileForUid = user.id;
      _profile = CustomerRepository().getProfile();
    }
  }

  @override
  void initState() {
    super.initState();
    _resolveProfile();
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((event) {
      if (!mounted) return;
      setState(() {
        if (event.event == AuthChangeEvent.signedIn) {
          _profileForUid = null;
        }
        _resolveProfile();
      });
    });
  }

  @override
  void dispose() {
    _authSub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_profile == null) {
      _applyTheme('customer');
      return const AuthScreen();
    }
    return FutureBuilder<Map<String, dynamic>>(
      future: _profile,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Akun')),
            body: ScreenError(
              message: '${snapshot.error}',
              retry: () {
                setState(() {
                  _profileForUid = null;
                  _resolveProfile();
                });
              },
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final role = snapshot.data!['role']?.toString() ?? '';
        _applyTheme(role);
        if (role == 'kantin') {
          return KantinApp(
            key: ValueKey(_profileForUid),
            profile: snapshot.data!,
          );
        }
        if (role == 'kurir') {
          return CourierApp(
            key: ValueKey(_profileForUid),
            profile: snapshot.data!,
          );
        }
        if (role != 'customer') {
          return Scaffold(
            appBar: AppBar(title: const Text('TeknoFood')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.admin_panel_settings_outlined, size: 48),
                    const SizedBox(height: 10),
                    Text(
                      'Role akun: $role',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Halaman untuk role ini belum tersedia di aplikasi.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => Supabase.instance.client.auth.signOut(),
                      child: const Text('Keluar'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return CustomerShell(
          key: ValueKey(_profileForUid),
          profile: snapshot.data!,
        );
      },
    );
  }
}
