import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../state/cart.dart';
import '../widgets/common.dart';
import '../widgets/topup_sheet.dart';
import 'building_kantins_screen.dart';
import 'customer_shell.dart';

class _HomeData {
  final WalletInfo wallet;
  final List<Building> buildings;
  final List<Kantin> kantins;
  final Map<String, Set<String>> categories;
  const _HomeData(this.wallet, this.buildings, this.kantins, this.categories);
}

String buildingAsset(String name) {
  final slug = name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
  return 'assets/images/buildings/$slug.png';
}

class CustomerHome extends StatefulWidget {
  final Cart cart;
  final Map<String, dynamic> profile;
  final VoidCallback onCheckout;
  final bool active;
  const CustomerHome({
    super.key,
    required this.cart,
    required this.profile,
    required this.onCheckout,
    required this.active,
  });
  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  final repo = CustomerRepository();
  final search = TextEditingController();
  late Future<_HomeData> data;
  String? category;

  Future<_HomeData> _load() async {
    final result = await Future.wait<Object>([
      repo.getWallet(),
      repo.getBuildings(),
      repo.getKantins(),
      repo.getKantinCategories(),
    ]);
    return _HomeData(
      result[0] as WalletInfo,
      result[1] as List<Building>,
      result[2] as List<Kantin>,
      result[3] as Map<String, Set<String>>,
    );
  }

  @override
  void initState() {
    super.initState();
    data = _load();
  }

  @override
  void didUpdateWidget(covariant CustomerHome old) {
    super.didUpdateWidget(old);
    if (!old.active && widget.active) data = _load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => data = next);
    await next;
  }

  Future<void> _topUp() async {
    if (await showTopUpSheet(context, repo) && mounted) {
      showMessage(context, 'Saldo berhasil ditambah.');
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: FutureBuilder<_HomeData>(
        future: data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ScreenError(
              message: friendlyError(snapshot.error!),
              retry: () => _refresh(),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final home = snapshot.data!;
          final query = search.text.trim().toLowerCase();
          final filtered = home.buildings.where((b) {
            final inBuilding = home.kantins.where((k) => k.buildingId == b.id);
            final matchesQuery =
                query.isEmpty ||
                b.name.toLowerCase().contains(query) ||
                inBuilding.any((k) => k.name.toLowerCase().contains(query));
            final matchesCategory =
                category == null ||
                inBuilding.any(
                  (k) => home.categories[k.id]?.contains(category) ?? false,
                );
            return matchesQuery && matchesCategory;
          }).toList();
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                TopSearchBar(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  onAvatarTap: () => openAccountTab(context),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.fromLTRB(22, 16, 18, 18),
                  decoration: BoxDecoration(
                    color: Brand.blue,
                    borderRadius: BorderRadius.circular(30),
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
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formatRupiah(home.wallet.available),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (home.wallet.held > 0)
                              Text(
                                '${formatRupiah(home.wallet.held)} sedang ditahan untuk pesanan',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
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
                              child: Icon(
                                Icons.add,
                                color: Brand.blue,
                                size: 24,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Top Up',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                CategoryCards(
                  value: category,
                  onChanged: (v) => setState(() => category = v),
                ),
                const SizedBox(height: 18),
                if (filtered.isEmpty)
                  const EmptyNote(
                    'Belum ada gedung atau kantin yang sesuai.',
                    icon: Icons.search_off,
                  ),
                for (final b in filtered) ...[
                  _buildingCard(b, home),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          );
        },
      ),
    ),
  );

  Widget _buildingCard(Building b, _HomeData data) {
    final fallback = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFD0ECFF), Color(0xFFFAF4DC)],
        ),
      ),
      child: const Center(
        child: Icon(Icons.apartment_rounded, color: Brand.navy, size: 56),
      ),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BuildingKantinsScreen(
              building: b,
              kantins: data.kantins.where((k) => k.buildingId == b.id).toList(),
              categories: data.categories,
              initialCategory: category,
              cart: widget.cart,
              onCheckout: widget.onCheckout,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 190,
              child: Image.asset(
                buildingAsset(b.name),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => fallback,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
              child: Text(
                'Kantin ${b.name}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
