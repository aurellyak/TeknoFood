import 'package:flutter/material.dart';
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
  final repo = CustomerRepository();
  late final Stream<List<Map<String, dynamic>>> orders;
  String filter = 'Semua';

  @override
  void initState() { super.initState(); orders = repo.watchMyOrders(); }

  bool _matches(String status) => switch (filter) {
    'Berlangsung' => status != 'completed' && status != 'cancelled',
    'Selesai' => status == 'completed',
    'Dibatalkan' => status == 'cancelled',
    _ => true,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Riwayat Pesanan')),
    body: StreamBuilder<List<Map<String, dynamic>>>(stream: orders,
      builder: (context, snapshot) {
        if (snapshot.hasError) return ScreenError(message: '${snapshot.error}');
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final visible = snapshot.data!.where((o) => _matches(asText(o['status']))).toList();
        return ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 24), children: [
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(
            children: ['Semua', 'Berlangsung', 'Selesai', 'Dibatalkan'].map((s) =>
              Padding(padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(s), selected: filter == s,
                  showCheckmark: false, selectedColor: Brand.blue,
                  labelStyle: TextStyle(color: filter == s ? Colors.white : Brand.ink),
                  onSelected: (_) => setState(() => filter = s)))).toList(),
          )),
          const SizedBox(height: 17),
          if (visible.isEmpty) const WhitePanel(child: Text('Belum ada pesanan pada kategori ini.')),
          for (final o in visible) ...[
            WhitePanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('#${asText(o['order_code'])}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                Text(orderLabels[asText(o['status'])] ?? asText(o['status']),
                  style: const TextStyle(color: Brand.blue, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 6),
              Text(_date(asText(o['created_at'])),
                style: const TextStyle(color: Brand.muted, fontSize: 12)),
              const Divider(height: 21),
              PriceLine('Total', asInt(o['total']), emphasis: true),
              const SizedBox(height: 7),
              SizedBox(width: double.infinity, child: FilledButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => TrackingScreen(orderId: asText(o['id'])))),
                child: Text(asText(o['status']) == 'completed' ? 'Lihat detail' : 'Lacak pesanan'))),
            ])),
            const SizedBox(height: 12),
          ],
        ]);
      }),
  );

  String _date(String value) {
    final d = DateTime.tryParse(value)?.toLocal();
    if (d == null) return '';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
