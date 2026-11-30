import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../state/cart.dart';
import '../widgets/common.dart';
import '../widgets/topup_sheet.dart';
import 'checkout_screen.dart';
import 'customer_home.dart';
import 'notifications_screen.dart';
import 'orders_screen.dart';

final customerTab = ValueNotifier<int>(0);

void openAccountTab(BuildContext context) {
  customerTab.value = 3;
  Navigator.of(context).popUntil((route) => route.isFirst);
}

class CustomerShell extends StatefulWidget {
  final Map<String, dynamic> profile;
  const CustomerShell({super.key, required this.profile});
  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  final cart = Cart();
  final repo = CustomerRepository();
  late final Stream<List<AppNotification>> notifications;

  @override
  void initState() {
    super.initState();
    customerTab.value = 0;
    notifications = repo.watchNotifications().asBroadcastStream();
  }

  @override
  void dispose() {
    cart.dispose();
    super.dispose();
  }

  Future<void> openCheckout() async {
    if (cart.isEmpty) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CheckoutScreen(cart: cart)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: customerTab,
    builder: (context, tab, _) => Scaffold(
      body: IndexedStack(
        index: tab,
        children: [
          CustomerHome(
            cart: cart,
            profile: widget.profile,
            onCheckout: openCheckout,
            active: tab == 0,
          ),
          const OrdersScreen(),
          NotificationsScreen(stream: notifications, active: tab == 2),
          _AccountScreen(profile: widget.profile, active: tab == 3),
        ],
      ),
      bottomNavigationBar: StreamBuilder<List<AppNotification>>(
        stream: notifications,
        builder: (context, snapshot) {
          final unread = snapshot.data?.where((n) => !n.isRead).length ?? 0;
          return NavigationBar(
            selectedIndex: tab,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (index) => customerTab.value = index,
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Beranda',
              ),
              const NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'Riwayat',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.notifications_none_rounded),
                ),
                selectedIcon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.notifications_rounded),
                ),
                label: 'Notifikasi',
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
    ),
  );
}

class _AccountScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  final bool active;
  const _AccountScreen({required this.profile, required this.active});
  @override
  State<_AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<_AccountScreen> {
  final repo = CustomerRepository();
  late Future<WalletInfo> wallet;

  @override
  void initState() {
    super.initState();
    wallet = repo.getWallet();
  }

  @override
  void didUpdateWidget(covariant _AccountScreen old) {
    super.didUpdateWidget(old);
    if (!old.active && widget.active) wallet = repo.getWallet();
  }

  Future<void> _topUp() async {
    if (await showTopUpSheet(context, repo) && mounted) {
      setState(() => wallet = repo.getWallet());
      showMessage(context, 'Saldo berhasil ditambah.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Akun')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        WhitePanel(
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Brand.purpleSoft,
                radius: 28,
                child: Icon(Icons.person, color: Brand.purple, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.profile['username']?.toString() ?? 'Customer',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      Supabase.instance.client.auth.currentUser?.email ?? '',
                      style: const TextStyle(color: Brand.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FutureBuilder<WalletInfo>(
          future: wallet,
          builder: (context, snapshot) => Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Brand.blue,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Saldo e-money',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        snapshot.hasData
                            ? formatRupiah(snapshot.data!.available)
                            : snapshot.hasError
                            ? 'Gagal memuat'
                            : 'Memuat...',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (snapshot.hasData && snapshot.data!.held > 0)
                        Text(
                          '${formatRupiah(snapshot.data!.held)} sedang ditahan untuk pesanan',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: _topUp,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.add, color: Brand.blue),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Top Up',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        OutlinedButton.icon(
          style: dangerOutlinedStyle(pill: true, height: 48),
          onPressed: () => Supabase.instance.client.auth.signOut(),
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
        ),
      ],
    ),
  );
}
