import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../widgets/common.dart';

const kantinLabels = <String, String>{
  'pending': 'Menunggu',
  'accepted': 'Diterima',
  'preparing': 'Disiapkan',
  'ready': 'Siap diambil',
  'picked_up': 'Diambil kurir',
  'rejected': 'Ditolak',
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
  late final Future<(Map<String, String>, List<OrderLineInfo>, List<Building>)>
  extra;
  String? _quoteKey;
  Future<FeeQuote>? _quote;
  bool processing = false;

  Future<(Map<String, String>, List<OrderLineInfo>, List<Building>)>
  _loadExtra() async {
    final r = await Future.wait<Object>([
      repo.namesForOrder(widget.orderId),
      repo.itemsForOrder(widget.orderId),
      repo.getBuildings(),
    ]);
    return (
      r[0] as Map<String, String>,
      r[1] as List<OrderLineInfo>,
      r[2] as List<Building>,
    );
  }

  Future<FeeQuote> _quoteFor(
    int portions,
    String buildingId,
    int floor,
    int food,
  ) {
    final key = '$portions|$buildingId|$floor|$food';
    if (_quoteKey != key || _quote == null) {
      _quoteKey = key;
      _quote = repo.getQuote(
        portions: portions,
        buildingId: buildingId,
        floor: floor,
        food: food,
      );
    }
    return _quote!;
  }

  @override
  void initState() {
    super.initState();
    orderStream = repo.watchOrder(widget.orderId);
    kantinStream = repo.watchOrderKantins(widget.orderId).asBroadcastStream();
    deliveryStream = repo.watchDeliveries(widget.orderId);
    extra = _loadExtra();
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => processing = true);
    try {
      await action();
      if (mounted) showMessage(context, success);
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => processing = false);
    }
  }

  Future<void> _cancel(Future<void> Function() action) async {
    final yes = await confirmDialog(
      context,
      title: 'Batalkan pesanan?',
      message: 'Saldo yang ditahan akan dikembalikan penuh.',
      confirmLabel: 'Ya, batalkan',
      danger: true,
    );
    if (yes && mounted) await _run(action, 'Pesanan dibatalkan.');
  }

  Future<void> _confirmReceived() async {
    final yes = await confirmDialog(
      context,
      title: 'Pesanan sudah diterima?',
      message: 'Saldo akan dipotong dan pesanan dinyatakan selesai.',
      confirmLabel: 'Ya, sudah diterima',
    );
    if (yes && mounted) {
      await _run(
        () => repo.confirmDelivery(widget.orderId),
        'Terima kasih! Pesanan selesai.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lacak Pesanan')),
    body: StreamBuilder<List<Map<String, dynamic>>>(
      stream: orderStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ScreenError(message: friendlyError(snapshot.error!));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.isEmpty) {
          return const ScreenError(
            message: 'Pesanan tidak ditemukan atau tidak dapat diakses.',
          );
        }
        final order = snapshot.data!.first;
        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: kantinStream,
          builder: (context, parts) =>
              FutureBuilder<
                (Map<String, String>, List<OrderLineInfo>, List<Building>)
              >(
                future: extra,
                builder: (context, loaded) =>
                    _body(order, parts.data ?? const [], loaded.data),
              ),
        );
      },
    ),
  );

  List<Widget> _paymentLines(
    Map<String, dynamic> order,
    List<Map<String, dynamic>> parts,
    List<OrderLineInfo> lines,
  ) {
    final dropped = {
      for (final p in parts)
        if (const {'rejected', 'cancelled'}.contains(asText(p['status'])))
          asText(p['id']),
    };
    final food = lines
        .where((l) => !dropped.contains(l.orderKantinId))
        .fold(0, (sum, l) => sum + l.lineTotal);
    final total = asInt(order['total']);
    final delivery = asInt(order['delivery_fee']);
    final floorFee = asInt(order['floor_fee']);
    final platform = asInt(order['platform_fee']);
    final service = total - food - delivery - floorFee - platform;
    return [
      PriceLine('Harga Makanan', food),
      if (service > 0) PriceLine('Biaya Layanan', service),
      PriceLine('Ongkos Kirim', delivery),
      if (floorFee > 0) PriceLine('Biaya Lantai', floorFee),
      if (platform > 0) PriceLine('Biaya Operasional', platform),
      const Divider(height: 18, color: Brand.ink),
      PriceLine('Total Pembayaran', total, emphasis: true),
    ];
  }

  Widget _body(
    Map<String, dynamic> order,
    List<Map<String, dynamic>> parts,
    (Map<String, String>, List<OrderLineInfo>, List<Building>)? extra,
  ) {
    final status = asText(order['status']);
    final pending = status == 'pending_confirmation';
    final completed = status == 'completed';    
    final needsChoice = status == 'awaiting_decision';
    final cancelled = status == 'cancelled';
    final delivering = status == 'delivering';
    final kantinNames = extra?.$1 ?? const <String, String>{};
    final lines = extra?.$2 ?? const <OrderLineInfo>[];
    final rejected = parts
        .where((p) => asText(p['status']) == 'rejected')
        .toList();
    final accepted = parts.where((p) {
      final s = asText(p['status']);
      return s != 'rejected' && s != 'cancelled';
    }).toList();
    String nameOf(Map<String, dynamic> p) =>
        kantinNames[asText(p['kantin_id'])] ?? 'Kantin';

    final (icon, color, title) = needsChoice
        ? (Icons.warning_amber_rounded, Brand.red, 'Salah satu kantin menolak')
        : cancelled
        ? (Icons.close_rounded, Brand.red, 'Pesanan dibatalkan')
        : pending
        ? (Icons.access_time_filled, Brand.orange, 'Menunggu konfirmasi kantin')
        : completed
        ? (Icons.check_rounded, Brand.navy, 'Pesanan selesai')
        : delivering
        ? (Icons.delivery_dining, Brand.purple, 'Pesanan sedang diantar')
        : (
            Icons.soup_kitchen_outlined,
            Brand.blue,
            orderStatusLabels[status] ?? status,
          );

    final subtitle = needsChoice
        ? '${rejected.map(nameOf).join(', ')} belum bisa memproses pesananmu'
              '${rejected.isNotEmpty && asText(rejected.first['reject_reason']).isNotEmpty ? ' karena ${asText(rejected.first['reject_reason']).toLowerCase()}' : ''}.'
        : cancelled
        ? '${asText(order['cancel_reason'])}. Saldo yang ditahan sudah dikembalikan.'
        : pending
        ? (parts.length > 1
              ? 'Pesananmu dari ${parts.length} kantin sedang dicek. Kami menunggu semua kantin menerima sebelum kurir berangkat.'
              : 'Pesananmu sedang dicek kantin. Kami menunggu kantin menerima pesananmu.')
        : completed
        ? 'Terima kasih sudah memesan di TeknoFood.'
        : delivering
        ? 'Kurir sedang menuju tujuanmu. Konfirmasi setelah makanan kamu terima.'
        : 'Pesananmu sedang disiapkan.';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        WhitePanel(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: Column(
            children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: color,
                child: Icon(icon, color: Colors.white, size: 44),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Brand.muted, fontSize: 13),
              ),
              if (pending) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Brand.orange,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: _Countdown(
                    deadline: asTime(order['confirm_deadline']),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (const {
          'accepted',
          'preparing',
          'delivering',
          'completed',
        }.contains(status)) ...[
          _timeline(order, status),
          const SizedBox(height: 12),
        ],
        if (delivering || completed) _courierCard(),
        _kantinStatusCard(parts, kantinNames, lines),
        if (needsChoice) _decisionCard(order, accepted, kantinNames, lines),
        const SizedBox(height: 12),
        _detailCard(order, lines, extra?.$3),
        const SizedBox(height: 12),
        WhitePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rincian pembayaran',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 6),
              ..._paymentLines(order, parts, lines),
              const SizedBox(height: 6),
              Text(
                completed
                    ? 'Pembayaran selesai dan saldo sudah dipotong.'
                    : cancelled
                    ? 'Pesanan dibatalkan. Saldo e-money yang ditahan sudah dikembalikan.'
                    : 'Saldo e-money ditahan sementara dan baru dipotong saat kamu konfirmasi pesanan diterima.',
                style: const TextStyle(color: Brand.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (delivering)
          FilledButton(
            onPressed: processing ? null : _confirmReceived,
            child: Text(processing ? 'Memproses...' : 'Pesanan sudah diterima'),
          ),
        if (pending)
          OutlinedButton(
            style: dangerOutlinedStyle(pill: true, height: 50),
            onPressed: processing
                ? null
                : () => _cancel(() => repo.cancelOrder(widget.orderId)),
            child: const Text('Batalkan pesanan'),
          ),
        if (needsChoice) ...[
          FilledButton(
            onPressed: processing || accepted.isEmpty
                ? null
                : () => _run(
                    () => repo.decidePartial(widget.orderId, true),
                    'Pesanan dilanjutkan.',
                  ),
            child: Text('Lanjutkan dengan ${accepted.map(nameOf).join(' & ')}'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            style: dangerOutlinedStyle(pill: true, height: 50),
            onPressed: processing
                ? null
                : () =>
                      _cancel(() => repo.decidePartial(widget.orderId, false)),
            child: const Text('Batalkan semua pesanan'),
          ),
        ],
      ],
    );
  }

  Widget _kantinStatusCard(
    List<Map<String, dynamic>> parts,
    Map<String, String> kantinNames,
    List<OrderLineInfo> lines,
  ) {
    if (parts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: WhitePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Status per kantin',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < parts.length; i++) ...[
              if (i > 0) const Divider(height: 22),
              _kantinRow(parts[i], kantinNames, lines),
            ],
          ],
        ),
      ),
    );
  }

  Widget _kantinRow(
    Map<String, dynamic> part,
    Map<String, String> kantinNames,
    List<OrderLineInfo> lines,
  ) {
    final status = asText(part['status']);
    final mine = lines
        .where((l) => l.orderKantinId == asText(part['id']))
        .toList();
    final pill = status == 'rejected' || status == 'cancelled'
        ? Brand.red
        : status == 'pending'
        ? Brand.orange
        : Brand.blue;
    final portions = mine.fold<int>(0, (sum, l) => sum + l.quantity);
    return Row(
      children: [
        const CircleAvatar(
          radius: 19,
          backgroundColor: Brand.purple,
          child: Icon(Icons.storefront_outlined, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kantinNames[asText(part['kantin_id'])] ?? 'Kantin',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              if (mine.isNotEmpty)
                Text(
                  '${joinNames(mine.map((l) => l.name), max: 2)} - $portions item',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Brand.muted, fontSize: 12),
                ),
              if (status == 'rejected' &&
                  asText(part['reject_reason']).isNotEmpty)
                Text(
                  asText(part['reject_reason']),
                  style: const TextStyle(color: Brand.red, fontSize: 12),
                ),
            ],
          ),
        ),
        StatusPill(kantinLabels[status] ?? status, color: pill),
      ],
    );
  }

  Widget _decisionCard(
    Map<String, dynamic> order,
    List<Map<String, dynamic>> accepted,
    Map<String, String> kantinNames,
    List<OrderLineInfo> lines,
  ) {
    final acceptedIds = accepted.map((p) => asText(p['id'])).toSet();
    final mine = lines.where((l) => acceptedIds.contains(l.orderKantinId));
    final food = mine.fold<int>(0, (sum, l) => sum + l.lineTotal);
    final portions = mine.fold<int>(0, (sum, l) => sum + l.quantity);
    final acceptedNames = accepted
        .map((p) => kantinNames[asText(p['kantin_id'])] ?? 'Kantin')
        .join(' & ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Brand.yellow,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Kalau salah satu kantin menolak, kamu bisa memilih lanjut dengan kantin lain atau membatalkan semua pesanan.',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        WhitePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Mau lanjutkan bagaimana?',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Brand.blue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lanjut dengan $acceptedNames saja',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FutureBuilder<FeeQuote>(
                      future: _quoteFor(
                        portions == 0 ? 1 : portions,
                        asText(order['building_id']),
                        asInt(order['floor']),
                        food,
                      ),
                      builder: (context, quote) => Text(
                        quote.hasData
                            ? 'Total jadi ${formatRupiah(food + quote.data!.totalFees)}. Ongkir dan biaya layanan disesuaikan.'
                            : 'Menghitung total baru...',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(color: Brand.line),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Batalkan semua pesanan',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Saldo ${formatRupiah(asInt(order['total']))} dikembalikan penuh.',
                      style: const TextStyle(color: Brand.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _detailCard(
    Map<String, dynamic> order,
    List<OrderLineInfo> lines,
    List<Building>? buildings,
  ) {
    final buildingName =
        buildings
            ?.where((b) => b.id == asText(order['building_id']))
            .map((b) => b.name)
            .firstOrNull ??
        '';
    final instruction = asText(order['instruction']);
    return WhitePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detail pesanan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 13,
                backgroundColor: Brand.blue,
                child: Icon(Icons.location_on, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      asText(order['room']),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Lt. ${asInt(order['floor'])}${buildingName.isEmpty ? '' : ', $buildingName'}',
                      style: const TextStyle(color: Brand.muted, fontSize: 12),
                    ),
                    if (instruction.isNotEmpty)
                      Text(
                        'Instruksi: $instruction',
                        style: const TextStyle(
                          color: Brand.muted,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          if (lines.isEmpty)
            const Text('Memuat item...', style: TextStyle(color: Brand.muted)),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${l.quantity}x ',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.name),
                        if (l.options.isNotEmpty)
                          Text(
                            l.options.join(', '),
                            style: const TextStyle(
                              color: Brand.muted,
                              fontSize: 12,
                            ),
                          ),
                        if ((l.note ?? '').isNotEmpty)
                          Text(
                            'Catatan: ${l.note}',
                            style: const TextStyle(
                              color: Brand.muted,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(formatRupiah(l.lineTotal)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _courierCard() => StreamBuilder<List<Map<String, dynamic>>>(
    stream: deliveryStream,
    builder: (context, courier) {
      if (!courier.hasData || courier.data!.isEmpty) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: WhitePanel(
          child: Column(
            children: [
              for (final d in courier.data!)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 20,
                        backgroundColor: Brand.orange,
                        child: Icon(Icons.delivery_dining, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          asText(d['courier_name']),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  Widget _timeline(Map<String, dynamic> order, String status) {
    final stage = switch (status) {
      'accepted' => 0,
      'preparing' => 1,
      'delivering' => 2,
      'completed' => 3,
      _ => -1,
    };
    const labels = ['Diterima', 'Diproses', 'Diantar', 'Selesai'];
    const descriptions = [
      'Kantin menerima pesananmu',
      'Pesananmu sedang disiapkan di kantin',
      'Kurir membawa pesanan ke tujuanmu',
      'Pesanan sampai di tujuan',
    ];
    final times = [
      asTime(order['accepted_at']),
      asTime(order['preparing_at']),
      asTime(order['delivering_at']),
      asTime(order['completed_at']),
    ];
    return WhitePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status pesanan #${asText(order['order_code'])}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < labels.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 30,
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: stage > i || (stage == i && i == 3)
                              ? Brand.blue
                              : stage == i
                              ? Brand.purple
                              : const Color(0xFFE4E6EA),
                          child: Icon(
                            stage > i || (stage == i && i == 3)
                                ? Icons.check
                                : stage == i
                                ? Icons.directions_walk
                                : Icons.circle_outlined,
                            size: 16,
                            color: stage >= i ? Colors.white : Brand.muted,
                          ),
                        ),
                        if (i < labels.length - 1)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: stage > i
                                  ? Brand.blue
                                  : const Color(0xFFE4E6EA),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            labels[i],
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: stage == i && i < 3
                                  ? Brand.purple
                                  : stage >= i
                                  ? Brand.ink
                                  : Brand.muted,
                            ),
                          ),
                          Text(
                            descriptions[i],
                            style: TextStyle(
                              fontSize: 12,
                              color: stage >= i ? Brand.ink : Brand.muted,
                            ),
                          ),
                          if (stage >= i && times[i] != null)
                            Text(
                              formatClock(times[i]!),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Brand.muted,
                              ),
                            ),
                        ],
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
}

class _Countdown extends StatefulWidget {
  final DateTime? deadline;
  const _Countdown({required this.deadline});
  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deadline = widget.deadline;
    final seconds = deadline == null
        ? 0
        : deadline.difference(DateTime.now()).inSeconds.clamp(0, 86400);
    final text = deadline == null
        ? '--:--'
        : '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Text(
      'Sisa waktu konfirmasi $text',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}