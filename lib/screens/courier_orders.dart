import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../domain/courier_models.dart';
import '../domain/models.dart';
import '../state/courier_store.dart';
import '../widgets/common.dart';
import '../widgets/courier_widgets.dart';
import 'courier_batch.dart';

class CourierOrdersTab extends StatelessWidget {
  final CourierStore store;
  const CourierOrdersTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) => SafeArea(
    child: AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final d = store.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CourierHeader(label: 'Order'),
            Expanded(
              child: RefreshIndicator(
                onRefresh: store.reload,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    const Text(
                      'Order',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 14),
                    if (d.active.isNotEmpty) ...[
                      const Text(
                        'Order aktif',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      WhitePanel(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => BatchScreen(store: store)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Batch ${d.active.first.building}',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '${d.active.length} order · ${d.activePortions} porsi',
                                    style: const TextStyle(color: Brand.muted),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right, color: Brand.muted),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    const Text(
                      'Order tersedia',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    if (!d.isAvailable)
                      const EmptyNote(
                        'Aktifkan status Tersedia di Beranda untuk melihat order.',
                        icon: Icons.toggle_off_outlined,
                      )
                    else if (d.available.isEmpty)
                      const EmptyNote(
                        'Belum ada order tersedia. Daftar diperbarui otomatis.',
                        icon: Icons.assignment_outlined,
                      ),
                    for (final order in d.available) ...[
                      _OfferCard(store: store, order: order),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _OfferCard extends StatelessWidget {
  final CourierStore store;
  final CourierOrder order;
  const _OfferCard({required this.store, required this.order});

  @override
  Widget build(BuildContext context) => WhitePanel(
    padding: const EdgeInsets.all(16),
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => OfferScreen(store: store, order: order)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                order.building,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
            ),
            StatusPill('${order.kantins.length} kios', color: Brand.yellow, foreground: Brand.navy),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${order.destination} · ${order.portions} porsi',
          style: const TextStyle(color: Brand.muted, fontSize: 15),
        ),
        const SizedBox(height: 4),
        Text(
          'Ambil di ${order.kantinNames}',
          style: const TextStyle(fontSize: 14),
        ),
        const SizedBox(height: 10),
        Text(
          'Estimasi ${formatRupiah(order.earning)}',
          style: const TextStyle(
            color: Brand.navy,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class OfferScreen extends StatefulWidget {
  final CourierStore store;
  final CourierOrder order;
  const OfferScreen({super.key, required this.store, required this.order});
  @override
  State<OfferScreen> createState() => _OfferScreenState();
}

class _OfferScreenState extends State<OfferScreen> {
  bool busy = false;

  Future<void> _accept() async {
    setState(() => busy = true);
    try {
      await widget.store.acceptOrder(widget.order.orderId);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => BatchScreen(store: widget.store)),
      );
    } catch (error) {
      if (mounted) {
        setState(() => busy = false);
        showMessage(context, friendlyError(error));
      }
    }
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Brand.muted, fontSize: 16)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CourierHeader(onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  const Text(
                    'Order baru masuk!',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  WhitePanel(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            StatusPill('${o.kantins.length} kios', color: Brand.yellow, foreground: Brand.navy),
                            const SizedBox(width: 8),
                            StatusPill(o.code, color: Brand.purple),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text('Antar ke', style: TextStyle(color: Brand.muted)),
                        Row(
                          children: [
                            const Icon(Icons.place_outlined, color: Brand.navy, size: 30),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                o.building,
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          o.destination,
                          style: const TextStyle(color: Brand.muted, fontSize: 16),
                        ),
                        const Divider(height: 24),
                        _row('Jumlah porsi', '${o.portions} porsi'),
                        _row('Kios asal', o.kantinNames),
                        _row('Pesanan', o.itemSummary),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Brand.navy,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Estimasi pendapatanmu',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatRupiah(o.earning),
                          style: const TextStyle(
                            color: Brand.yellow,
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            CourierBottomBar(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                        label: const Text('Lewati'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: busy ? null : _accept,
                        icon: const Icon(Icons.check),
                        label: const Text('Terima'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
