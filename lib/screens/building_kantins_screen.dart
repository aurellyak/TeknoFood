import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/cart.dart';
import '../widgets/cart_bar.dart';
import '../widgets/common.dart';
import 'customer_shell.dart';
import 'menu_screen.dart';

class BuildingKantinsScreen extends StatefulWidget {
  final Building building;
  final List<Kantin> kantins;
  final Map<String, Set<String>> categories;
  final String? initialCategory;
  final Cart cart;
  final VoidCallback onCheckout;
  const BuildingKantinsScreen({
    super.key,
    required this.building,
    required this.kantins,
    required this.categories,
    required this.initialCategory,
    required this.cart,
    required this.onCheckout,
  });
  @override
  State<BuildingKantinsScreen> createState() => _BuildingKantinsScreenState();
}

class _BuildingKantinsScreenState extends State<BuildingKantinsScreen> {
  final search = TextEditingController();
  String? category;

  @override
  void initState() {
    super.initState();
    category = widget.initialCategory;
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = search.text.trim().toLowerCase();
    final shown = widget.kantins
        .where(
          (k) =>
              (category == null ||
                  (widget.categories[k.id]?.contains(category) ?? false)) &&
              (query.isEmpty || k.name.toLowerCase().contains(query)),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TopSearchBar(
            controller: search,
            onChanged: (_) => setState(() {}),
            hint: 'Cari kantin',
            onAvatarTap: () => openAccountTab(context),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          Text(
            'Kantin ${widget.building.name}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          CategoryCards(
            value: category,
            onChanged: (v) => setState(() => category = v),
          ),
          const SizedBox(height: 16),
          if (shown.isEmpty)
            const EmptyNote(
              'Belum ada kantin yang sesuai.',
              icon: Icons.storefront_outlined,
            ),
          for (final k in shown) ...[
            _kantinCard(k),
            const SizedBox(height: 14),
          ],
        ],
      ),
      bottomNavigationBar: CartBar(cart: widget.cart, onTap: widget.onCheckout),
    );
  }

  Widget _kantinCard(Kantin k) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: k.isOpen
          ? () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MenuScreen(
                  kantin: k,
                  cart: widget.cart,
                  initialCategory: category,
                  onCheckout: widget.onCheckout,
                ),
              ),
            )
          : null,
      child: Opacity(
        opacity: k.isOpen ? 1 : .6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ProductImage(
              url: k.photoUrl,
              fallback: Icons.storefront_outlined,
              width: double.infinity,
              height: 120,
              radius: 0,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    k.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    k.description.isNotEmpty
                        ? k.description
                        : 'Belum ada deskripsi kantin.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Brand.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          k.priceRange ?? 'Belum ada menu',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (!k.isOpen)
                        const Text(
                          'Tutup',
                          style: TextStyle(
                            color: Brand.red,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
