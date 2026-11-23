import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../widgets/common.dart';

const orderLabels = <String, String>{
  'pending_confirmation': 'Menunggu konfirmasi kantin',
  'awaiting_decision': 'Salah satu kantin menolak',
  'accepted': 'Diterima',
  'preparing': 'Diproses',
  'delivering': 'Diantar',
  'completed': 'Selesai',
  'cancelled': 'Dibatalkan',
};
const kantinLabels = <String, String>{
  'pending': 'Menunggu', 'accepted': 'Diterima',
  'preparing': 'Dimasak', 'ready': 'Siap diambil',
  'picked_up': 'Diambil kurir', 'rejected': 'Ditolak',
  'cancelled': 'Dibatalkan',
};

class TrackingScreen extends StatefulWidget {
  final String orderId;
  const TrackingScreen({super.key, required this.orderId});
  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final repo = CustomerRepository();
  late final Stream<List<Map<String, dynamic>>> orderStream;
  late final Stream<List<Map<String, dynamic>>> kantinStream;
  late final Stream<List<Map<String, dynamic>>> deliveryStream;
  late final Future<Map<String, String>> names;
  bool processing = false;

  @override
  void initState() {
    super.initState();
    orderStream = repo.watchOrder(widget.orderId);
    kantinStream = repo.watchOrderKantins(widget.orderId);
    deliveryStream = repo.watchDeliveries(widget.orderId);
    names = repo.namesForOrder(widget.orderId);
  }

  Future<void> _act(Future<void> Function() callback) async {
    setState(() => processing = true);
    try {
      await callback();
      if (mounted) showMessage(context, 'Keputusan berhasil disimpan.');
    } catch (error) {
      if (mounted) showMessage(context, 'Aksi gagal: $error');
    } finally {
      if (mounted) setState(() => processing = false);
    }
  }

  Future<void> _cancel(Future<void> Function() action) async {
    final yes = await showDialog<bool>(context: context,
      builder: (_) => AlertDialog(title: const Text('Batalkan pesanan?'),
        content: const Text('Konfirmasi pembatalan pesanan ini.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali')),
          FilledButton(onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, batalkan')),
        ]));
    if (yes == true && mounted) await _act(action);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lacak Pesanan')),
    body: StreamBuilder<List<Map<String, dynamic>>>(stream: orderStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return ScreenError(message: '${snapshot.error}');
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.isEmpty) return const ScreenError(
          message: 'Pesanan tidak ditemukan atau tidak dapat diakses.');
        final order = snapshot.data!.first;
        final status = asText(order['status']);
        final isPending = status == 'pending_confirmation';
        final needsChoice = status == 'awaiting_decision';
        final code = asText(order['order_code']);
        return ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 35),
          children: [
            WhitePanel(child: Column(children: [
              CircleAvatar(radius: 30,
                backgroundColor: needsChoice ? Brand.red :
                    isPending ? Brand.orange : Brand.blue,
                child: Icon(needsChoice ? Icons.warning_amber :
                    isPending ? Icons.access_time_filled : Icons.delivery_dining,
                  color: Colors.white, size: 31)),
              const SizedBox(height: 10),
              Text(orderLabels[status] ?? status,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text('Pesanan $code', style: const TextStyle(color: Brand.muted)),
              if (isPending) ...[
                const SizedBox(height: 7),
                const Text('Kami menunggu semua kantin memberikan jawaban.',
                  textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text('Batas respons: ${_displayTime(asText(order['confirm_deadline']))}',
                  style: const TextStyle(color: Brand.orange, fontWeight: FontWeight.w700)),
              ],
              if (needsChoice) const Padding(padding: EdgeInsets.only(top: 7),
                child: Text('Pilih lanjut dengan kantin yang menerima atau batalkan semua.',
                  textAlign: TextAlign.center)),
            ])),
            const SizedBox(height: 14),
            const Text('Status per kantin', style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 9),
            WhitePanel(child: FutureBuilder<Map<String, String>>(future: names,
              builder: (context, nameSnapshot) =>
                StreamBuilder<List<Map<String, dynamic>>>(stream: kantinStream,
                  builder: (context, parts) {
                    if (parts.hasError) return Text('Gagal memuat status: ${parts.error}');
                    if (!parts.hasData || !nameSnapshot.hasData) {
                      return const LinearProgressIndicator();
                    }
                    if (parts.data!.isEmpty) return const Text('Menunggu data kantin...');
                    return Column(children: [
                      for (var i = 0; i < parts.data!.length; i++) ...[
                        if (i > 0) const Divider(),
                        Row(children: [
                          const CircleAvatar(backgroundColor: Color(0xFFE4E6FF),
                            child: Icon(Icons.store, color: Brand.navy)),
                          const SizedBox(width: 10),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(nameSnapshot.data![asText(parts.data![i]['kantin_id'])] ?? 'Kantin',
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                              if (parts.data![i]['reject_reason'] != null)
                                Text(asText(parts.data![i]['reject_reason']),
                                  style: const TextStyle(color: Brand.red, fontSize: 12)),
                            ])),
                          _statusPill(asText(parts.data![i]['status'])),
                        ]),
                      ],
                    ]);
                  }))),
            if (needsChoice) ...[
              const SizedBox(height: 14),
              Container(padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFFFF2B2),
                  borderRadius: BorderRadius.circular(14)),
                child: const Text('Total pesanan akan dihitung ulang jika kamu lanjut tanpa kantin yang menolak.')),
              const SizedBox(height: 14),
              FilledButton(onPressed: processing ? null : () =>
                _act(() => repo.decidePartial(widget.orderId, true)),
                child: const Text('Lanjut dengan kantin yang menerima')),
              const SizedBox(height: 7),
              OutlinedButton(onPressed: processing ? null : () =>
                _cancel(() => repo.decidePartial(widget.orderId, false)),
                child: const Text('Batalkan semua pesanan')),
            ],
            if (isPending) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: processing ? null : () =>
                _cancel(() => repo.cancelOrder(widget.orderId)),
                child: const Text('Batalkan pesanan')),
            ],
            if (!isPending && !needsChoice && status != 'cancelled') ...[
              const SizedBox(height: 18),
              const Text('Perjalanan pesanan', style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              WhitePanel(child: _timeline(status)),
            ],
            const SizedBox(height: 14),
            WhitePanel(child: Column(children: [
              PriceLine('Total pembayaran', asInt(order['total']), emphasis: true),
              const SizedBox(height: 6),
              Text(status == 'completed' ? 'Pembayaran selesai.' :
                status == 'cancelled' ? 'Pesanan dibatalkan. Saldo yang ditahan dilepas sesuai database.' :
                'Saldo ditahan sementara dan dipotong saat pesanan selesai.',
                style: const TextStyle(color: Brand.muted, fontSize: 12)),
            ])),
            if (status == 'delivering' || status == 'completed') ...[
              const SizedBox(height: 14),
              StreamBuilder<List<Map<String, dynamic>>>(stream: deliveryStream,
                builder: (context, courier) {
                  if (!courier.hasData || courier.data!.isEmpty) return const SizedBox.shrink();
                  return WhitePanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Kurir pesanan', style: TextStyle(fontWeight: FontWeight.w800)),
                      for (final d in courier.data!) ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.delivery_dining, color: Brand.blue),
                        title: Text(asText(d['courier_name'])),
                      ),
                    ]));
                }),
            ],
            const SizedBox(height: 10),
            const Text('Posisi GPS, estimasi tiba, dan chat belum ditampilkan karena tidak tersedia pada skema backend saat ini.',
              style: TextStyle(color: Brand.muted, fontSize: 12)),
          ],
        );
      }),
  );

  Widget _statusPill(String status) {
    final color = status == 'rejected' || status == 'cancelled'
        ? Brand.red : status == 'pending' ? Brand.orange : Brand.blue;
    return Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(25)),
      child: Text(kantinLabels[status] ?? status,
        style: const TextStyle(color: Colors.white, fontSize: 11,
          fontWeight: FontWeight.w700)));
  }

  Widget _timeline(String status) {
    final stage = switch (status) {
      'accepted' => 0, 'preparing' => 1, 'delivering' => 2, 'completed' => 3,
      _ => -1,
    };
    final names = ['Diterima', 'Diproses', 'Diantar', 'Selesai'];
    final descriptions = [
      'Kantin menerima pesananmu', 'Makanan sedang disiapkan',
      'Kurir mengantar pesanan', 'Pesanan sampai di tujuan',
    ];
    return Column(children: [
      for (var i = 0; i < names.length; i++) ...[
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(radius: 15,
            backgroundColor: stage >= i ? Brand.blue : const Color(0xFFE4E6EA),
            child: Icon(stage >= i ? Icons.check : Icons.circle_outlined,
              color: stage >= i ? Colors.white : Brand.muted, size: 16)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(names[i], style: TextStyle(fontWeight: FontWeight.w700,
              color: stage >= i ? Brand.ink : Brand.muted)),
            const SizedBox(height: 2),
            Text(descriptions[i], style: const TextStyle(fontSize: 12, color: Brand.muted)),
          ])),
        ]),
        if (i < names.length - 1) const Padding(padding: EdgeInsets.only(left: 14),
          child: Align(alignment: Alignment.centerLeft,
            child: SizedBox(height: 21, child: VerticalDivider(thickness: 2, width: 2)))),
      ],
    ]);
  }

  String _displayTime(String raw) {
    final date = DateTime.tryParse(raw)?.toLocal();
    if (date == null) return 'Tidak tersedia';
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
