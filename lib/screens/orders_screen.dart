import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../widgets/common.dart';
import 'tracking_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  static const filters = ['Semua', 'Berlangsung', 'Selesai', 'Dibatalkan'];
  final repo = CustomerRepository();
  late Stream<List<OrderSummary>> orders;
  String filter = 'Semua';

  @override
  void initState() {
    super.initState();
    orders = repo.watchMyOrderSummaries();
  }

  bool _matches(OrderSummary o) => switch (filter) {
    'Berlangsung' => o.isActive,
    'Selesai' => o.status == 'completed',
    'Dibatalkan' => o.status == 'cancelled',
    _ => true,
  };

  Color _statusColor(String status) => switch (status) {
    'completed' => Brand.navy,
    'cancelled' || 'awaiting_decision' => Brand.red,
    'pending_confirmation' => Brand.orange,
    _ => Brand.blue,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Riwayat Pesanan')),
    body: Column(
      children: [
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            itemCount: filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) => ChoiceChip(
              label: Text(filters[i]),
              selected: filter == filters[i],
              labelStyle: TextStyle(
                fontWeight: FontWeight.w700,
                color: filter == filters[i] ? Colors.white : Brand.ink,
              ),
              onSelected: (_) => setState(() => filter = filters[i]),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<OrderSummary>>(
            stream: orders,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return ScreenError(
                  message: friendlyError(snapshot.error!),
                  retry: () =>
                      setState(() => orders = repo.watchMyOrderSummaries()),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final list = snapshot.data!.where(_matches).toList();
              if (list.isEmpty) {
                return const EmptyNote(
                  'Belum ada pesanan di kategori ini.',
                  icon: Icons.receipt_long_outlined,
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) => _card(list[i]),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _card(OrderSummary o) {
    void open() => Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => TrackingScreen(orderId: o.id)));
    final kantins = o.kantinNames.toSet().join(' & ');
    return WhitePanel(
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${o.code} • ${formatStamp(o.createdAt)}',
                  style: const TextStyle(
                    color: Brand.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              StatusPill(
                orderStatusLabels[o.status] ?? o.status,
                color: _statusColor(o.status),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            o.itemNames.isEmpty ? 'Pesanan' : o.itemNames.join(' + '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 3),
          Text(
            [
              if (kantins.isNotEmpty) kantins,
              '${o.portions} porsi',
              o.destination,
            ].join(' • '),
            style: const TextStyle(color: Brand.muted, fontSize: 12),
          ),
          if (o.status == 'cancelled' && (o.cancelReason ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                o.cancelReason!,
                style: const TextStyle(color: Brand.red, fontSize: 12),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            formatRupiah(o.total),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: o.isActive
                ? FilledButton(
                    onPressed: open,
                    child: const Text('Lacak pesanan'),
                  )
                : OutlinedButton(
                    onPressed: open,
                    child: const Text('Lihat detail'),
                  ),
          ),
        ],
      ),
    );
  }
}
