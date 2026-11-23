import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../state/cart.dart';
import '../widgets/common.dart';

class MenuScreen extends StatefulWidget {
  final Kantin kantin;
  final Cart cart;
  final String? initialCategory;
  final VoidCallback onCheckout;
  const MenuScreen({super.key, required this.kantin,
    required this.cart, required this.initialCategory, required this.onCheckout});
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final repo = CustomerRepository();
  late Future<List<MenuItem>> menus;
  String? category;
  bool loadingOptions = false;

  @override
  void initState() {
    super.initState();
    category = widget.initialCategory;
    menus = repo.getMenus(widget.kantin.id);
  }

  Future<void> _choose(MenuItem menu) async {
    if (!menu.isAvailable || loadingOptions) return;
    setState(() => loadingOptions = true);
    try {
      final groups = await repo.getOptionGroups(menu.id);
      if (!mounted) return;
      final line = await showModalBottomSheet<CartLine>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: Colors.white,
        builder: (_) => _CustomizationSheet(menu: menu,
          buildingId: widget.kantin.buildingId, groups: groups),
      );
      if (!mounted || line == null) return;
      final problem = widget.cart.add(line);
      showMessage(context, problem ?? '${menu.name} ditambahkan ke keranjang.');
    } catch (e) {
      if (mounted) showMessage(context, 'Gagal memuat pilihan menu: $e');
    } finally {
      if (mounted) setState(() => loadingOptions = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Menu Kantin')),
    body: FutureBuilder<List<MenuItem>>(future: menus, builder: (context, snapshot) {
      if (snapshot.hasError) return ScreenError(message: '${snapshot.error}',
        retry: () => setState(() => menus = repo.getMenus(widget.kantin.id)));
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final all = snapshot.data!;
      final shown = all.where((m) => category == null || m.category == category).toList();
      return ListView(padding: const EdgeInsets.fromLTRB(18, 6, 18, 24), children: [
        WhitePanel(child: Row(children: [
          const ProductImage(fallback: Icons.storefront, width: 65, height: 65),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.kantin.name, style: const TextStyle(fontSize: 18,
              fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Text(widget.kantin.description, style: const TextStyle(color: Brand.muted)),
          ])),
        ])),
        const SizedBox(height: 17),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _chip(null, 'Semua'), _chip('makanan', 'Makanan'),
          _chip('minuman', 'Minuman'), _chip('snack', 'Snack'),
        ])),
        const SizedBox(height: 20),
        if (shown.isEmpty) const WhitePanel(child: Text('Belum ada menu pada kategori ini.')),
        for (final m in shown) ...[
          WhitePanel(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.name, style: const TextStyle(fontSize: 17,
                fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text(m.description.isEmpty ? 'Belum ada deskripsi.' : m.description,
                maxLines: 3, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Brand.muted, fontSize: 13)),
              const SizedBox(height: 12),
              Text(formatRupiah(m.price),
                style: const TextStyle(fontWeight: FontWeight.w800,
                  fontSize: 16, color: Brand.ink)),
            ])),
            const SizedBox(width: 10),
            Column(children: [
              ProductImage(url: m.photoUrl, width: 115, height: 90),
              const SizedBox(height: 7),
              SizedBox(width: 110, height: 35,
                child: OutlinedButton(onPressed: m.isAvailable && !loadingOptions
                  ? () => _choose(m) : null,
                  style: OutlinedButton.styleFrom(minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(horizontal: 6)),
                  child: Text(m.isAvailable ? 'Tambah' : 'Habis'))),
            ]),
          ])),
          const SizedBox(height: 12),
        ],
      ]);
    }),
    bottomNavigationBar: AnimatedBuilder(animation: widget.cart, builder: (context, _) =>
      widget.cart.isEmpty ? const SizedBox.shrink() : SafeArea(child: Container(
        color: Brand.blue,
        child: ListTile(
          onTap: widget.onCheckout,
          leading: const Icon(Icons.shopping_basket_outlined, color: Colors.white),
          title: Text('${widget.cart.totalPortions} porsi di keranjang',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          trailing: Text(formatRupiah(widget.cart.foodTotal),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        ),
      ))),
  );

  Widget _chip(String? value, String label) => Padding(padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(label: Text(label), selected: category == value,
      selectedColor: Brand.blue, showCheckmark: false,
      labelStyle: TextStyle(color: category == value ? Colors.white : Brand.ink),
      onSelected: (_) => setState(() => category = value)),
  );
}

class _CustomizationSheet extends StatefulWidget {
  final MenuItem menu;
  final String buildingId;
  final List<MenuOptionGroup> groups;
  const _CustomizationSheet({required this.menu, required this.buildingId,
    required this.groups});
  @override
  State<_CustomizationSheet> createState() => _CustomizationSheetState();
}

class _CustomizationSheetState extends State<_CustomizationSheet> {
  final note = TextEditingController();
  final selected = <String>{};
  int count = 1;

  @override
  void dispose() { note.dispose(); super.dispose(); }

  void _save() {
    final options = <MenuOption>[];
    for (final group in widget.groups) {
      final chosen = group.options.where((o) => selected.contains(o.id)).toList();
      if (chosen.length < group.minSelect || chosen.length > group.maxSelect) {
        showMessage(context,
          'Opsi ${group.name}: pilih ${group.minSelect} sampai ${group.maxSelect}.');
        return;
      }
      options.addAll(chosen);
    }
    Navigator.pop(context, CartLine(menu: widget.menu,
      buildingId: widget.buildingId, quantity: count,
      note: note.text.trim(), options: options));
  }

  int get unitPrice {
    var total = widget.menu.price;
    for (final group in widget.groups) {
      for (final option in group.options) {
        if (selected.contains(option.id)) total += option.extraPrice;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 0, 20,
      MediaQuery.of(context).viewInsets.bottom + 16),
    child: SizedBox(height: MediaQuery.of(context).size.height * .74,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Custom Pembelian', style: TextStyle(
          fontSize: 21, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Row(children: [
          ProductImage(url: widget.menu.photoUrl, width: 73, height: 65),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.menu.name, style: const TextStyle(fontWeight: FontWeight.w800,
              fontSize: 16)),
            Text(formatRupiah(widget.menu.price), style: const TextStyle(color: Brand.blue)),
          ])),
        ]),
        const Divider(height: 23),
        Expanded(child: ListView(children: [
          for (final group in widget.groups) ...[
            Text(group.name, style: const TextStyle(fontSize: 16,
              fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(group.minSelect > 0
                ? 'Harus dipilih · min ${group.minSelect} / maks ${group.maxSelect}'
                : 'Opsional · maksimal ${group.maxSelect}',
              style: const TextStyle(color: Brand.blue, fontSize: 12)),
            for (final option in group.options)
              CheckboxListTile(
                value: selected.contains(option.id),
                activeColor: Brand.blue,
                contentPadding: EdgeInsets.zero,
                title: Text(option.name),
                subtitle: Text(option.extraPrice == 0
                  ? 'Gratis' : '+${formatRupiah(option.extraPrice)}'),
                onChanged: (value) => setState(() {
                  if (value == true) {
                    final chosen = group.options.where((o) => selected.contains(o.id)).toList();
                    if (chosen.length >= group.maxSelect) {
                      // With max_select=1, replace the previous choice (radio behavior).
                      if (group.maxSelect == 1) {
                        for (final previous in chosen) { selected.remove(previous.id); }
                      } else { return; }
                    }
                    selected.add(option.id);
                  } else {
                    selected.remove(option.id);
                  }
                }),
              ),
            const SizedBox(height: 12),
          ],
          const Text('Catatan (opsional)', style: TextStyle(
            fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          TextField(controller: note, maxLength: 200, maxLines: 2,
            decoration: const InputDecoration(hintText: 'Misalnya: tanpa bawang goreng')),
        ])),
        const Divider(),
        Row(children: [
          const Text('Jumlah pembelian', style: TextStyle(fontWeight: FontWeight.w700)),
          const Spacer(),
          IconButton(onPressed: count > 1 ? () => setState(() => count--) : null,
            icon: const Icon(Icons.remove_circle_outline, color: Brand.blue)),
          Text('$count', style: const TextStyle(fontWeight: FontWeight.w800)),
          IconButton(onPressed: count < 99 ? () => setState(() => count++) : null,
            icon: const Icon(Icons.add_circle_outline, color: Brand.blue)),
        ]),
        FilledButton(onPressed: _save,
          child: Text('Tambah Pembelian · ${formatRupiah(unitPrice * count)}')),
      ])),
  );
}
