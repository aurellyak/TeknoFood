import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../domain/kantin_models.dart';
import '../domain/models.dart';
import '../state/kantin_store.dart';
import '../widgets/common.dart';
import '../widgets/kantin_widgets.dart';

class KantinHistoryTab extends StatefulWidget {
  final KantinStore store;
  final VoidCallback onBack;
  const KantinHistoryTab({
    super.key,
    required this.store,
    required this.onBack,
  });
  @override
  State<KantinHistoryTab> createState() => _KantinHistoryTabState();
}

class _KantinHistoryTabState extends State<KantinHistoryTab> {
  static const periods = ['Hari ini', 'Kemarin', 'Minggu ini'];
  String period = 'Hari ini';

  bool _inPeriod(KantinOrder o) {
    final at = o.at;
    if (at == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final diff = today.difference(day).inDays;
    return switch (period) {
      'Hari ini' => diff == 0,
      'Kemarin' => diff == 1,
      _ => diff >= 0 && diff < 7,
    };
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final list = widget.store.history.where(_inPeriod).toList();
      final done = list.where((o) => o.isCompleted).toList();
      final income = done.fold<int>(0, (sum, o) => sum + o.subtotal);
      return SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KantinHeader(onBack: widget.onBack),
            const KantinTitle('Riwayat Pesanan'),
            SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: periods.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) => KantinChip(
                  label: periods[i],
                  selected: period == periods[i],
                  onTap: () => setState(() => period = periods[i]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Brand.navy,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            period,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${done.length} pesanan selesai',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Uang masuk',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatRupiah(income),
                          style: const TextStyle(
                            color: Brand.yellow,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: widget.store.reload,
                child: widget.store.loading
                    ? const Center(child: CircularProgressIndicator())
                    : list.isEmpty
                    ? ListView(
                        children: const [
                          EmptyNote(
                            'Belum ada riwayat pesanan di periode ini.',
                            icon: Icons.history,
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, i) => _card(list[i]),
                      ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _card(KantinOrder o) => WhitePanel(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '#${o.orderCode}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            KantinPill(
              o.historyLabel,
              color: o.isCompleted ? Brand.navy : Brand.red,
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          formatStamp(o.at),
          style: const TextStyle(color: Brand.muted, fontSize: 13),
        ),
        if (o.isCombined)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Brand.yellow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Gabungan ${o.siblings.length + 1} kantin',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: Brand.navy,
                ),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Text(
          joinNames(o.items.map((l) => '${l.quantity}x ${l.name}'), max: 3),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        if (o.status == 'rejected' && (o.rejectReason ?? '').isNotEmpty)
          Text(
            'Alasan: ${o.rejectReason}',
            style: const TextStyle(color: Brand.red, fontSize: 13),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Total',
                style: TextStyle(
                  color: Brand.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              formatRupiah(o.subtotal),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ],
        ),
      ],
    ),
  );
}
