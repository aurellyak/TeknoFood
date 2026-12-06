import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme.dart';
import '../data/courier_repository.dart';
import '../state/courier_store.dart';
import '../widgets/common.dart';
import '../widgets/courier_widgets.dart';
import 'courier_account.dart';
import 'courier_history.dart';
import 'courier_home.dart';
import 'courier_orders.dart';

class CourierApp extends StatefulWidget {
  final Map<String, dynamic> profile;
  const CourierApp({super.key, required this.profile});
  @override
  State<CourierApp> createState() => _CourierAppState();
}

class _CourierAppState extends State<CourierApp> {
  late final CourierStore store = CourierStore(CourierRepository());

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final data = store.data;
      if (data == null) {
        if (store.loading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return Scaffold(
          body: SafeArea(
            child: ScreenError(
              message: friendlyError(store.error ?? 'Gagal memuat data kurir.'),
              retry: store.reload,
            ),
          ),
        );
      }
      if (!data.sopAccepted) return CourierSopScreen(store: store);
      return CourierTabs(store: store);
    },
  );
}

class CourierSopScreen extends StatefulWidget {
  final CourierStore store;
  const CourierSopScreen({super.key, required this.store});
  @override
  State<CourierSopScreen> createState() => _CourierSopScreenState();
}

class _CourierSopScreenState extends State<CourierSopScreen> {
  bool agreed = false;
  bool busy = false;

  Future<void> _start() async {
    setState(() => busy = true);
    try {
      await widget.store.acceptSop();
    } catch (error) {
      if (mounted) {
        setState(() => busy = false);
        showMessage(context, friendlyError(error));
      }
    }
  }

  Widget _rule(IconData icon, String title, String text, {Color? color}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: color ?? Brand.navy,
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    text,
                    style: const TextStyle(color: Brand.muted, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const CourierHeader(label: 'Aktivasi kurir'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              children: [
                Text(
                  'Selamat datang, ${widget.store.data?.name ?? 'Kurir'}',
                  style: const TextStyle(
                    fontSize: 30,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Baca aturan ini dulu sebelum mulai mengantar.',
                  style: TextStyle(color: Brand.muted, fontSize: 16),
                ),
                const SizedBox(height: 18),
                WhitePanel(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Ringkasan SOP Kurir',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          StatusPill(
                            'Login pertama',
                            color: Brand.yellow,
                            foreground: Brand.navy,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _rule(
                        Icons.shield_outlined,
                        'Higienitas',
                        'Cuci tangan, pakai masker, dan jaga tas antar tetap bersih.',
                      ),
                      _rule(
                        Icons.checklist,
                        'Cek item pesanan',
                        'Cocokkan semua item di kios sebelum konfirmasi ambil.',
                      ),
                      _rule(
                        Icons.schedule,
                        'Tunggu maksimal 5 menit',
                        'Pelanggan belum muncul? Tunggu 5 menit, lalu titipkan pesanan dan catat lokasinya.',
                      ),
                      _rule(
                        Icons.warning_amber_rounded,
                        'Sanksi',
                        'Pelanggaran berulang bisa berujung teguran sampai akun dinonaktifkan.',
                        color: Brand.red,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => agreed = !agreed),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Brand.navy, width: 2),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          agreed
                              ? Icons.check_box
                              : Icons.check_box_outline_blank,
                          color: Brand.navy,
                          size: 30,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Saya sudah membaca dan setuju dengan SOP kurir',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          CourierBottomBar(
            children: [
              FilledButton.icon(
                onPressed: agreed && !busy ? _start : null,
                icon: const Icon(Icons.arrow_forward),
                iconAlignment: IconAlignment.end,
                label: const Text('Mulai Jadi Kurir'),
              ),
              TextButton(
                onPressed: () => Supabase.instance.client.auth.signOut(),
                child: const Text('Keluar'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class CourierTabs extends StatefulWidget {
  final CourierStore store;
  const CourierTabs({super.key, required this.store});
  @override
  State<CourierTabs> createState() => _CourierTabsState();
}

class _CourierTabsState extends State<CourierTabs> {
  int tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: tab,
      children: [
        CourierHome(store: widget.store, onOpenOrders: () => setState(() => tab = 1)),
        CourierOrdersTab(store: widget.store),
        CourierHistoryTab(store: widget.store),
        CourierAccountTab(store: widget.store),
      ],
    ),
    bottomNavigationBar: AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final offers = widget.store.data?.available.length ?? 0;
        return NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: offers > 0,
                label: Text('$offers'),
                child: const Icon(Icons.assignment_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: offers > 0,
                label: Text('$offers'),
                child: const Icon(Icons.assignment),
              ),
              label: 'Order',
            ),
            const NavigationDestination(
              icon: Icon(Icons.history),
              label: 'Riwayat',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Akun',
            ),
          ],
        );
      },
    ),
  );
}
