import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../state/cart.dart';
import '../widgets/cart_bar.dart';
import '../widgets/common.dart';
import 'customer_shell.dart';
import 'customize_screen.dart';

class MenuScreen extends StatefulWidget {
  final Kantin kantin;
  final Cart cart;
  final String? initialCategory;
  final VoidCallback onCheckout;
  const MenuScreen({
    super.key,
    required this.kantin,
    required this.cart,
    required this.initialCategory,
    required this.onCheckout,
  });
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final repo = CustomerRepository();
  final search = TextEditingController();
  late Future<List<MenuItem>> menus;
  String? category;
  bool loadingOptions = false;

  @override
  void initState() {
    super.initState();
    category = widget.initialCategory;
    menus = repo.getMenus(widget.kantin.id);
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _choose(MenuItem menu) async {
    if (!menu.isAvailable || loadingOptions) return;
    setState(() => loadingOptions = true);
    try {
      final groups = await repo.getOptionGroups(menu.id);
      if (!mounted) return;
      final line = await Navigator.of(context).push<CartLine>(
        MaterialPageRoute(
          builder: (_) => CustomizeScreen(
            menu: menu,
            buildingId: widget.kantin.buildingId,
            groups: groups,
          ),
        ),
      );
      if (!mounted || line == null) return;
      final problem = widget.cart.add(line);
      showMessage(context, problem ?? '${menu.name} ditambahkan ke keranjang.');
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Gagal memuat pilihan menu: ${friendlyError(e)}');
      }
    } finally {
      if (mounted) setState(() => loadingOptions = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: 0,
      title: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: TopSearchBar(
          controller: search,
          onChanged: (_) => setState(() {}),
          hint: 'Cari menu',
          onAvatarTap: () => openAccountTab(context),
        ),
      ),
    ),
    body: FutureBuilder<List<MenuItem>>(
      future: menus,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ScreenError(
            message: friendlyError(snapshot.error!),
            retry: () =>
                setState(() => menus = repo.getMenus(widget.kantin.id)),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final query = search.text.trim().toLowerCase();
        final shown = snapshot.data!
            .where(
              (m) =>
                  (category == null || m.category == category) &&
                  (query.isEmpty || m.name.toLowerCase().contains(query)),
            )
            .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
            Row(
              children: [
                ProductImage(
                  url: widget.kantin.photoUrl,
                  fallback: Icons.storefront,
                  width: 58,
                  height: 58,
                  radius: 12,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.kantin.name,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Brand.orange,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.thumb_up,
                              color: Colors.white,
                              size: 11,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.kantin.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Brand.muted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            CategoryCards(
              value: category,
              onChanged: (v) => setState(() => category = v),
            ),
            const SizedBox(height: 18),
            if (shown.isEmpty)
              const EmptyNote(
                'Belum ada menu yang sesuai.',
                icon: Icons.no_meals_outlined,
              ),
            for (var i = 0; i < shown.length; i++) ...[
              if (i > 0) const Divider(height: 28),
              _menuRow(shown[i]),
            ],
          ],
        );
      },
    ),
    bottomNavigationBar: CartBar(cart: widget.cart, onTap: widget.onCheckout),
  );

  Widget _menuRow(MenuItem m) => Opacity(
    opacity: m.isAvailable ? 1 : .55,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SizedBox(
            height: 118,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  m.description.isEmpty
                      ? 'Belum ada deskripsi.'
                      : m.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Brand.muted, fontSize: 13),
                ),
                const Spacer(),
                Text(
                  formatRupiah(m.price),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 122,
          height: 128,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ProductImage(
                url: m.photoUrl,
                width: 122,
                height: 112,
                radius: 14,
              ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 0,
                child: SizedBox(
                  height: 34,
                  child: OutlinedButton(
                    onPressed: m.isAvailable && !loadingOptions
                        ? () => _choose(m)
                        : null,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    child: Text(m.isAvailable ? 'Tambah' : 'Habis'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
