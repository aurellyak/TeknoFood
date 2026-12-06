import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../domain/courier_models.dart';
import '../domain/models.dart';
import '../state/courier_store.dart';
import '../widgets/common.dart';
import '../widgets/courier_widgets.dart';
import 'courier_batch.dart';

class CourierHome extends StatefulWidget {
  final CourierStore store;
  final VoidCallback onOpenOrders;
  const CourierHome({super.key, required this.store, required this.onOpenOrders});
  @override
  State<CourierHome> createState() => _CourierHomeState();
}

class _CourierHomeState extends State<CourierHome> {
  bool busy = false;

  Future<void> _toggle(bool value) async {
    setState(() => busy = true);
    try {
      await widget.store.setAvailable(value);
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _stat(IconData icon, String label, String value) => Expanded(
    child: WhitePanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Brand.navy),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(color: Brand.muted, fontSize: 14)),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );

  Widget _activeCard(BuildContext context, CourierDashboard d) {
    final first = d.active.first;
    final picking = d.active.any((o) => !o.isPickedUp);
    final kantins = joinNames(
      d.active.expand((o) => o.kantins.map((k) => k.name)).toSet(),
      max: 3,
    );
    return WhitePanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Order aktif',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                ),
              ),
              StatusPill(
                picking ? 'Ambil di kios' : 'Sedang antar',
                color: Brand.purple,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${first.building} · ${d.activePortions} porsi',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            picking ? 'Ambil di $kantins' : 'Antar ke ${d.active.length} tujuan',
            style: const TextStyle(color: Brand.muted, fontSize: 15),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => BatchScreen(store: widget.store)),
            ),
            icon: const Icon(Icons.arrow_forward),
            iconAlignment: IconAlignment.end,
            label: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final d = widget.store.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CourierHeader(label: 'Kurir TeknoFood'),
            Expanded(
              child: RefreshIndicator(
                onRefresh: widget.store.reload,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    Text(
                      'Halo, ${d.name}',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    WhitePanel(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Status kamu',
                                  style: TextStyle(color: Brand.muted, fontSize: 15),
                                ),
                                Text(
                                  d.isAvailable ? 'Tersedia' : 'Tidak tersedia',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: d.isAvailable,
                            activeThumbColor: Colors.white,
                            activeTrackColor: Brand.navy,
                            onChanged: busy ? null : _toggle,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    IntrinsicHeight(child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _stat(
                          Icons.inventory_2_outlined,
                          'Antaran hari ini',
                          '${d.todayCount} antaran',
                        ),
                        const SizedBox(width: 12),
                        _stat(
                          Icons.payments_outlined,
                          'Pendapatan',
                          formatRupiah(d.todayEarning),
                        ),
                      ],
                    )),
                    const SizedBox(height: 14),
                    if (d.active.isNotEmpty)
                      _activeCard(context, d)
                    else if (!d.isAvailable)
                      const WhitePanel(
                        child: Text(
                          'Aktifkan status Tersedia untuk melihat dan menerima order.',
                          style: TextStyle(color: Brand.muted, fontSize: 15),
                        ),
                      )
                    else
                      WhitePanel(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.available.isEmpty
                                  ? 'Belum ada order tersedia'
                                  : '${d.available.length} order menunggu kamu',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Daftar diperbarui otomatis.',
                              style: TextStyle(color: Brand.muted),
                            ),
                            if (d.available.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              FilledButton(
                                onPressed: widget.onOpenOrders,
                                child: const Text('Lihat Order'),
                              ),
                            ],
                          ],
                        ),
                      ),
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
