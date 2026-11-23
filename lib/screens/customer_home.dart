import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../state/cart.dart';
import '../widgets/common.dart';
import 'building_kantins_screen.dart';

class _HomeData {
  final WalletInfo wallet;
  final List<Building> buildings;
  final List<Kantin> kantins;
  final Map<String, Set<String>> categories;
  const _HomeData(this.wallet, this.buildings, this.kantins, this.categories);
}

class CustomerHome extends StatefulWidget {
  final Cart cart;
  final Map<String, dynamic> profile;
  final VoidCallback onCheckout;
  const CustomerHome({super.key, required this.cart, required this.profile,
    required this.onCheckout});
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
      repo.getWallet(), repo.getBuildings(), repo.getKantins(), repo.getKantinCategories(),
    ]);
    return _HomeData(result[0] as WalletInfo, result[1] as List<Building>,
      result[2] as List<Kantin>, result[3] as Map<String, Set<String>>);
  }

  @override
  void initState() { super.initState(); data = _load(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }
  Future<void> _refresh() async {
    final next = _load();
    setState(() => data = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('TeknoFood'), actions: [
      IconButton(tooltip: 'Refresh beranda', onPressed: () => _refresh(),
        icon: const Icon(Icons.refresh)),
    ]),
    body: FutureBuilder<_HomeData>(future: data, builder: (context, snapshot) {
      if (snapshot.hasError) return ScreenError(message: '${snapshot.error}',
        retry: () => _refresh());
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final home = snapshot.data!;
      final kantinCount = <String, int>{};
      for (final k in home.kantins) {
        if (!k.isOpen) continue;
        if (category != null && !(home.categories[k.id]?.contains(category) ?? false)) continue;
        kantinCount.update(k.buildingId, (old) => old + 1, ifAbsent: () => 1);
      }
      final query = search.text.trim().toLowerCase();
      final filtered = home.buildings.where((b) =>
          b.name.toLowerCase().contains(query) ||
          home.kantins.any((k) => k.buildingId == b.id && k.name.toLowerCase().contains(query)))
          .where((b) => category == null || (kantinCount[b.id] ?? 0) > 0).toList();
      return RefreshIndicator(onRefresh: _refresh, child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30), children: [
          Text('Halo, ${widget.profile['username'] ?? 'Customer'} 👋',
            style: const TextStyle(fontSize: 22, color: Brand.ink, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Lagi mau makan apa hari ini?', style: TextStyle(color: Brand.muted)),
          const SizedBox(height: 18),
          TextField(controller: search, onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Cari gedung atau kantin...',
              prefixIcon: Icon(Icons.search, color: Brand.blue))),
          const SizedBox(height: 15),
          Container(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(color: Brand.blue,
              borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Saldo e-money', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 6),
                  Text(formatRupiah(home.wallet.available), style: const TextStyle(
                    color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800)),
                  if (home.wallet.held > 0) Text(
                    '${formatRupiah(home.wallet.held)} sedang ditahan untuk pesanan',
                    style: const TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              )),
              IconButton.filledTonal(
                tooltip: 'Informasi top up', onPressed: () => showDialog<void>(context: context,
                  builder: (_) => AlertDialog(title: const Text('Top up'),
                    content: const Text('Pembayaran/top up riil belum terhubung ke backend. Untuk uji coba, saldo akun customer bisa disiapkan lewat SQL khusus testing.'),
                    actions: [TextButton(onPressed: () => Navigator.pop(context),
                      child: const Text('Mengerti'))])),
                icon: const Icon(Icons.add_card),
              ),
            ]),
          ),
          const SizedBox(height: 22),
          const Text('Kategori', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 9),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _categoryChip(null, 'Semua', Icons.grid_view_rounded),
            _categoryChip('makanan', 'Makanan', Icons.restaurant),
            _categoryChip('minuman', 'Minuman', Icons.local_drink),
            _categoryChip('snack', 'Snack', Icons.cookie_outlined),
          ]),
          const SizedBox(height: 24),
          const Text('Pilih lokasi kantin',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Jelajahi kantin berdasarkan gedung di kampus.',
            style: TextStyle(color: Brand.muted, fontSize: 13)),
          const SizedBox(height: 12),
          if (filtered.isEmpty) const WhitePanel(child: Text('Belum ada gedung/kantin yang sesuai pencarian.')),
          for (final b in filtered) ...[
            _buildingCard(b, kantinCount[b.id] ?? 0, home),
            const SizedBox(height: 12),
          ],
        ],
      ));
    }),
  );

  Widget _categoryChip(String? value, String text, IconData icon) {
    final active = category == value;
    return ChoiceChip(label: Text(text), avatar: Icon(icon, size: 17,
      color: active ? Colors.white : Brand.blue),
      selected: active,
      showCheckmark: false,
      selectedColor: Brand.blue,
      labelStyle: TextStyle(fontWeight: FontWeight.w600,
        color: active ? Colors.white : Brand.ink),
      backgroundColor: Colors.white,
      side: BorderSide(color: active ? Brand.blue : const Color(0xFFEAEDF0)),
      onSelected: (_) => setState(() => category = value),
    );
  }

  Widget _buildingCard(Building b, int openKantins, _HomeData data) =>
    Card(child: InkWell(borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
        BuildingKantinsScreen(building: b,
          kantins: data.kantins.where((k) => k.buildingId == b.id).toList(),
          categories: data.categories,
          initialCategory: category, cart: widget.cart, onCheckout: widget.onCheckout))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(height: 106,
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFFD0ECFF), Color(0xFFFAF4DC)]),
            borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
          child: const Icon(Icons.apartment_rounded, color: Brand.navy, size: 54)),
        Padding(padding: const EdgeInsets.all(14), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(b.name, style: const TextStyle(fontSize: 15,
              fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text('$openKantins kantin buka · maksimal lantai ${b.maxFloor}',
              style: const TextStyle(fontSize: 12, color: Brand.muted)),
          ])),
          const Icon(Icons.chevron_right, color: Brand.blue),
        ])),
      ]),
    ));
}
