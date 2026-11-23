import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../state/cart.dart';
import '../widgets/common.dart';
import 'customer_home.dart';
import 'orders_screen.dart';
import 'checkout_screen.dart';

class CustomerShell extends StatefulWidget {
  final Map<String, dynamic> profile;
  const CustomerShell({super.key, required this.profile});
  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  final cart = Cart();
  final repo = CustomerRepository();
  int tab = 0;

  @override
  void dispose() { cart.dispose(); super.dispose(); }

  Future<void> openCheckout() async {
    if (cart.isEmpty) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CheckoutScreen(cart: cart)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: tab, children: [
      CustomerHome(cart: cart, profile: widget.profile, onCheckout: openCheckout),
      const OrdersScreen(),
      const _NotificationsPlaceholder(),
      _AccountScreen(profile: widget.profile),
    ]),
    bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
      if (tab == 0) AnimatedBuilder(animation: cart, builder: (context, _) {
        if (cart.isEmpty) return const SizedBox.shrink();
        return Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 9, 16, 8),
          child: SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: openCheckout,
            icon: const Icon(Icons.shopping_bag_outlined),
            label: Text('${cart.totalPortions} porsi  •  ${formatRupiah(cart.foodTotal)}   ·   Checkout'),
          )),
        );
      }),
      NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: tab,
        indicatorColor: const Color(0xFFDFF3FF),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: Brand.blue), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long, color: Brand.blue), label: 'Riwayat'),
          NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications, color: Brand.blue), label: 'Notifikasi'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: Brand.blue), label: 'Akun'),
        ],
      ),
    ]),
  );
}

class _NotificationsPlaceholder extends StatelessWidget {
  const _NotificationsPlaceholder();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notifikasi')),
    body: const Center(child: Padding(padding: EdgeInsets.all(24),
      child: Text('Notifikasi otomatis belum tersedia pada skema database saat ini. Status pesanan tetap bisa dipantau di Riwayat.',
        textAlign: TextAlign.center))),
  );
}

class _AccountScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  const _AccountScreen({required this.profile});
  @override
  State<_AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<_AccountScreen> {
  final repo = CustomerRepository();
  late Future<WalletInfo> wallet;
  @override
  void initState() { super.initState(); wallet = repo.getWallet(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Akun')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      WhitePanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const CircleAvatar(backgroundColor: Color(0xFFDFF3FF), radius: 28,
          child: Icon(Icons.person, color: Brand.blue, size: 30)),
        const SizedBox(height: 12),
        Text(widget.profile['username']?.toString() ?? 'Customer',
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
        Text(Supabase.instance.client.auth.currentUser?.email ?? '',
          style: const TextStyle(color: Brand.muted)),
      ])),
      const SizedBox(height: 14),
      WhitePanel(child: FutureBuilder<WalletInfo>(future: wallet,
        builder: (context, snapshot) => Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Saldo e-money', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(snapshot.hasData ? formatRupiah(snapshot.data!.balance) : 'Memuat...',
              style: const TextStyle(fontSize: 25, color: Brand.blue, fontWeight: FontWeight.w800)),
            if (snapshot.hasData) Text('Tertahan: ${formatRupiah(snapshot.data!.held)}',
              style: const TextStyle(color: Brand.muted)),
            if (snapshot.hasError) Text('Tidak dapat memuat saldo: ${snapshot.error}'),
            TextButton(onPressed: () => setState(() => wallet = repo.getWallet()),
              child: const Text('Perbarui saldo')),
          ],
        ))),
      const SizedBox(height: 22),
      OutlinedButton.icon(onPressed: () => Supabase.instance.client.auth.signOut(),
        icon: const Icon(Icons.logout), label: const Text('Keluar')),
    ]),
  );
}
