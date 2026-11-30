import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme.dart';
import '../data/kantin_repository.dart';
import '../domain/models.dart';
import '../state/kantin_store.dart';
import '../widgets/common.dart';
import '../widgets/kantin_widgets.dart';
import 'kantin_history.dart';
import 'kantin_menu.dart';
import 'kantin_orders.dart';

class KantinApp extends StatefulWidget {
  final Map<String, dynamic> profile;
  const KantinApp({super.key, required this.profile});
  @override
  State<KantinApp> createState() => _KantinAppState();
}

class _KantinAppState extends State<KantinApp> {
  final repo = KantinRepository();
  late Future<Kantin?> kantin;
  KantinStore? store;

  @override
  void initState() {
    super.initState();
    kantin = repo.getMyKantin();
  }

  @override
  void dispose() {
    store?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Kantin?>(
    future: kantin,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          body: SafeArea(
            child: ScreenError(
              message: friendlyError(snapshot.error!),
              retry: () => setState(() => kantin = repo.getMyKantin()),
            ),
          ),
        );
      }
      if (!snapshot.hasData &&
          snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final k = snapshot.data;
      if (k == null) {
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.storefront_outlined,
                      size: 48,
                      color: Brand.navy,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Akunmu belum terhubung ke kantin',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Minta admin menghubungkan akun ini ke data kantin, lalu masuk lagi.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Brand.muted),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton(
                      onPressed: () => Supabase.instance.client.auth.signOut(),
                      child: const Text('Keluar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      store ??= KantinStore(repo, k);
      return KantinHome(store: store!, profile: widget.profile);
    },
  );
}

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 11) return 'Selamat pagi';
  if (h < 15) return 'Selamat siang';
  if (h < 18) return 'Selamat sore';
  return 'Selamat malam';
}

class KantinHome extends StatelessWidget {
  final KantinStore store;
  final Map<String, dynamic> profile;
  const KantinHome({super.key, required this.store, required this.profile});

  void _open(BuildContext context, int tab) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => KantinTabs(store: store, initialTab: tab),
    ),
  );

  Future<void> _toggle(BuildContext context, bool open) async {
    try {
      await store.setOpen(open);
    } catch (error) {
      if (context.mounted) showMessage(context, friendlyError(error));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final incoming = store.incoming.length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KantinHeader(leading: store.kantin.name),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    Text(
                      '${_greeting()},\n${profile['username'] ?? 'Mitra'}',
                      style: const TextStyle(
                        fontSize: 30,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: Brand.navy,
                      ),
                    ),
                    const SizedBox(height: 18),
                    WhitePanel(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              KantinPill(
                                store.isOpen
                                    ? 'Kantin sedang BUKA'
                                    : 'Kantin sedang TUTUP',
                                color: store.isOpen ? Brand.navy : Brand.red,
                              ),
                              const Spacer(),
                              Switch(
                                value: store.isOpen,
                                activeThumbColor: Colors.white,
                                activeTrackColor: Brand.navy,
                                onChanged: (v) => _toggle(context, v),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            incoming == 0
                                ? 'Belum ada pesanan baru.'
                                : 'Ada $incoming pesanan baru yang menunggu jawabanmu.',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: () => _open(context, 0),
                            child: const Text('Lihat Pesanan Baru'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _tile(
                      context,
                      Icons.restaurant_menu,
                      'Kelola Menu',
                      'Tambah, ubah, hapus menu',
                      1,
                    ),
                    const SizedBox(height: 12),
                    _tile(
                      context,
                      Icons.inventory_2_outlined,
                      'Stok Menu',
                      'Tandai menu yang habis',
                      2,
                    ),
                    const SizedBox(height: 12),
                    _tile(
                      context,
                      Icons.history,
                      'Riwayat Pesanan',
                      'Lihat pesanan dan uang masuk',
                      3,
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Brand.yellow,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.help_outline, color: Brand.navy),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Bingung? Tekan tombol Bantuan di kanan atas.',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Brand.navy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => Supabase.instance.client.auth.signOut(),
                      style: TextButton.styleFrom(foregroundColor: Brand.red),
                      child: const Text(
                        'Keluar',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _tile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    int tab,
  ) => WhitePanel(
    padding: const EdgeInsets.all(16),
    onTap: () => _open(context, tab),
    child: Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Brand.navy,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Colors.white, size: 28),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: Brand.muted, fontSize: 14),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: Brand.muted),
      ],
    ),
  );
}

class KantinTabs extends StatefulWidget {
  final KantinStore store;
  final int initialTab;
  const KantinTabs({super.key, required this.store, required this.initialTab});
  @override
  State<KantinTabs> createState() => _KantinTabsState();
}

class _KantinTabsState extends State<KantinTabs> {
  late int tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    void back() => Navigator.of(context).pop();
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: [
          KantinOrdersTab(store: widget.store, onBack: back),
          KantinMenuTab(store: widget.store, onBack: back),
          KantinStockTab(store: widget.store, onBack: back),
          KantinHistoryTab(store: widget.store, onBack: back),
        ],
      ),
      bottomNavigationBar: AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) {
          final incoming = widget.store.incoming.length;
          return NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: [
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: incoming > 0,
                  label: Text('$incoming'),
                  child: const Icon(Icons.receipt_long_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: incoming > 0,
                  label: Text('$incoming'),
                  child: const Icon(Icons.receipt_long),
                ),
                label: 'Pesanan',
              ),
              const NavigationDestination(
                icon: Icon(Icons.restaurant_menu),
                label: 'Menu',
              ),
              const NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: 'Stok',
              ),
              const NavigationDestination(
                icon: Icon(Icons.history),
                label: 'Riwayat',
              ),
            ],
          );
        },
      ),
    );
  }
}
