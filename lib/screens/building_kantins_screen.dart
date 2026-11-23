import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/cart.dart';
import '../widgets/common.dart';
import 'menu_screen.dart';

class BuildingKantinsScreen extends StatefulWidget {
  final Building building;
  final List<Kantin> kantins;
  final Map<String, Set<String>> categories;
  final String? initialCategory;
  final Cart cart;
  final VoidCallback onCheckout;
  const BuildingKantinsScreen({super.key, required this.building,
    required this.kantins, required this.categories,
    required this.initialCategory, required this.cart,
    required this.onCheckout});
  @override
  State<BuildingKantinsScreen> createState() => _BuildingKantinsScreenState();
}

class _BuildingKantinsScreenState extends State<BuildingKantinsScreen> {
  String? category;
  @override
  void initState() { super.initState(); category = widget.initialCategory; }

  @override
  Widget build(BuildContext context) {
    final shown = widget.kantins.where((k) =>
      category == null || (widget.categories[k.id]?.contains(category) ?? false)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.building.name)),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 32), children: [
        const Text('Kantin di gedung ini', style: TextStyle(fontSize: 22,
          fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('Pilih kios untuk melihat menu dan memesan makanan.',
          style: TextStyle(color: Brand.muted)),
        const SizedBox(height: 15),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _chip(null, 'Semua'), _chip('makanan', 'Makanan'),
          _chip('minuman', 'Minuman'), _chip('snack', 'Snack'),
        ])),
        const SizedBox(height: 16),
        if (shown.isEmpty) const WhitePanel(child: Text('Belum ada kantin pada kategori ini.')),
        for (final k in shown) ...[
          Card(child: InkWell(borderRadius: BorderRadius.circular(18),
            onTap: k.isOpen ? () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => MenuScreen(kantin: k, cart: widget.cart,
                initialCategory: category, onCheckout: widget.onCheckout))) : null,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ProductImage(url: k.photoUrl, fallback: Icons.storefront_outlined,
                width: double.infinity, height: 125),
              Padding(padding: const EdgeInsets.all(15), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(k.name,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                    Text(k.isOpen ? 'Buka' : 'Tutup', style: TextStyle(
                      color: k.isOpen ? Brand.blue : Brand.red,
                      fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 5),
                  Text(k.description.isNotEmpty ? k.description : 'Belum ada deskripsi kantin.',
                    style: const TextStyle(color: Brand.muted)),
                  const SizedBox(height: 10),
                  Text(k.isOpen ? 'Lihat menu' : 'Kantin sedang tutup',
                    style: const TextStyle(color: Brand.navy, fontWeight: FontWeight.w700)),
                ],
              )),
            ]),
          )),
          const SizedBox(height: 12),
        ],
      ]),
      bottomNavigationBar: AnimatedBuilder(animation: widget.cart,
        builder: (context, _) => widget.cart.isEmpty ? const SizedBox.shrink() :
          SafeArea(child: Padding(padding: const EdgeInsets.all(12),
            child: FilledButton(onPressed: widget.onCheckout,
              child: Text('Checkout · ${widget.cart.totalPortions} porsi · ${formatRupiah(widget.cart.foodTotal)}'))))),
    );
  }

  Widget _chip(String? value, String name) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(label: Text(name), selected: category == value,
      showCheckmark: false,
      selectedColor: Brand.blue,
      labelStyle: TextStyle(color: category == value ? Colors.white : Brand.ink),
      onSelected: (_) => setState(() => category = value)),
  );
}
