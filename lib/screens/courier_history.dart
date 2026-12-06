import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../domain/courier_models.dart';
import '../domain/models.dart';
import '../state/courier_store.dart';
import '../widgets/common.dart';
import '../widgets/courier_widgets.dart';

class CourierHistoryTab extends StatefulWidget {
  final CourierStore store;
  const CourierHistoryTab({super.key, required this.store});
  @override
  State<CourierHistoryTab> createState() => _CourierHistoryTabState();
}

class _CourierHistoryTabState extends State<CourierHistoryTab> {
  String filter = 'all';

  Widget _chip(String value, String label) => ChoiceChip(
    label: Text(label),
    selected: filter == value,
    onSelected: (_) => setState(() => filter = value),
    labelStyle: TextStyle(
      fontWeight: FontWeight.w800,
      color: filter == value ? Colors.white : Brand.ink,
    ),
    selectedColor: Brand.navy,
    showCheckmark: false,
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    child: AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final d = widget.store.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        final items = d.history
            .where(
              (h) =>
                  filter == 'all' ||
                  (filter == 'done' && !h.isLeft) ||
                  (filter == 'left' && h.isLeft),
            )
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CourierHeader(label: 'Riwayat'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  const Text(
                    'Riwayat Antaran',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      _chip('all', 'Semua'),
                      _chip('done', 'Selesai'),
                      _chip('left', 'Dititip'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (items.isEmpty)
                    const EmptyNote(
                      'Belum ada antaran.',
                      icon: Icons.history,
                    ),
                  for (final h in items) ...[
                    WhitePanel(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CourierHistoryDetail(item: h),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${h.code} · ${h.building}',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              h.isLeft
                                  ? const StatusPill('Dititip', color: Brand.yellow, foreground: Brand.navy)
                                  : const StatusPill('Selesai', color: Brand.navy),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${h.deliveredAt == null ? '-' : formatStamp(h.deliveredAt)} · ${h.portions} porsi',
                                  style: const TextStyle(color: Brand.muted),
                                ),
                              ),
                              Text(
                                formatRupiah(h.earning),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class CourierHistoryDetail extends StatelessWidget {
  final CourierHistoryItem item;
  const CourierHistoryDetail({super.key, required this.item});

  Widget _log(String time, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Text(
            time,
            style: const TextStyle(
              color: Brand.navy,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          CourierHeader(onBack: () => Navigator.of(context).pop()),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                Text(
                  'Antaran ${item.code}',
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                WhitePanel(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          item.isLeft
                              ? const StatusPill('Dititip', color: Brand.yellow, foreground: Brand.navy)
                              : const StatusPill('Selesai', color: Brand.navy),
                          const Spacer(),
                          Text(
                            formatRupiah(item.earning),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${item.building} · Lantai ${item.floor} Ruang ${item.room}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.customer} · ${item.portions} porsi',
                        style: const TextStyle(color: Brand.muted),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Ongkir ${formatRupiah(item.deliveryFee)} + biaya lantai ${formatRupiah(item.floorFee)}',
                        style: const TextStyle(color: Brand.muted, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                if (item.handoverNote.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  WhitePanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Catatan lokasi titip',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(item.handoverNote),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                WhitePanel(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Log aktivitas',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      if (item.arrivedAt != null)
                        _log(
                          formatClock(item.arrivedAt!),
                          'Sampai di Lantai ${item.floor} Ruang ${item.room}',
                        ),
                      if (item.arrivedAt != null)
                        _log(formatClock(item.arrivedAt!), 'Timer tunggu 5 menit dimulai'),
                      if (item.deliveredAt != null)
                        _log(
                          formatClock(item.deliveredAt!),
                          item.isLeft
                              ? 'Pelanggan tidak ada · pesanan dititip'
                              : 'Serah terima dikonfirmasi',
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
