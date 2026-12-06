import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../domain/courier_models.dart';
import '../domain/models.dart';
import '../state/courier_store.dart';
import '../widgets/common.dart';
import '../widgets/courier_widgets.dart';

class BatchScreen extends StatelessWidget {
  final CourierStore store;
  const BatchScreen({super.key, required this.store});

  Future<void> _release(BuildContext context, CourierOrder order) async {
    final yes = await confirmDialog(
      context,
      title: 'Lepas order ${order.code}?',
      message: 'Order akan kembali tersedia untuk kurir lain.',
      confirmLabel: 'Ya, lepas',
      danger: true,
    );
    if (!yes || !context.mounted) return;
    try {
      await store.releaseOrder(order.orderId);
    } catch (error) {
      if (context.mounted) showMessage(context, friendlyError(error));
    }
  }

  (String, Color, Color) _status(CourierOrder o) {
    if (o.isPickedUp) return ('Diambil', Brand.navy, Colors.white);
    if (o.allReady) return ('Siap', Brand.blue, Colors.white);
    return ('Belum siap', Brand.yellow, Brand.navy);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final orders = [...?store.data?.active]
            ..sort((a, b) => a.floor.compareTo(b.floor));
          if (orders.isEmpty) {
            return Column(
              children: [
                CourierHeader(onBack: () => Navigator.of(context).pop()),
                const Expanded(
                  child: EmptyNote(
                    'Tidak ada order aktif.',
                    icon: Icons.inventory_2_outlined,
                  ),
                ),
              ],
            );
          }
          final pickingUp = orders.any((o) => !o.isPickedUp);
          final used = orders.fold(0, (sum, o) => sum + o.portions);
          return Column(
            children: [
              CourierHeader(onBack: () => Navigator.of(context).pop()),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  children: [
                    Text(
                      'Batch ${orders.first.building}',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    WhitePanel(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kapasitas terpakai',
                            style: TextStyle(color: Brand.muted, fontSize: 16),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$used dari 6 porsi',
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          CapacityBar(used: used),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Urutan antar per lantai',
                      style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    WhitePanel(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < orders.length; i++) ...[
                            if (i == 0 || orders[i].floor != orders[i - 1].floor)
                              Padding(
                                padding: EdgeInsets.only(top: i == 0 ? 0 : 8, bottom: 6),
                                child: Row(
                                  children: [
                                    const Icon(Icons.layers_outlined, size: 18, color: Brand.navy),
                                    const SizedBox(width: 6),
                                    Text(
                                      'LANTAI ${orders[i].floor}',
                                      style: const TextStyle(
                                        color: Brand.navy,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            _orderRow(context, i + 1, orders[i]),
                            if (i < orders.length - 1) const Divider(height: 18),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              CourierBottomBar(
                children: [
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => pickingUp
                            ? PickupScreen(store: store)
                            : DeliverScreen(store: store),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward),
                    iconAlignment: IconAlignment.end,
                    label: Text(pickingUp ? 'Mulai Ambil di Kios' : 'Antar Sekarang'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _orderRow(BuildContext context, int number, CourierOrder o) {
    final (label, color, fg) = _status(o);
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: Brand.navy,
          child: Text(
            '$number',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ruang ${o.room} · ${o.code}',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              Text(
                o.itemSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Brand.muted, fontSize: 14),
              ),
              if (!o.isPickedUp)
                GestureDetector(
                  onTap: () => _release(context, o),
                  child: const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Lepas order',
                      style: TextStyle(
                        color: Brand.red,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        StatusPill(label, color: color, foreground: fg),
      ],
    );
  }
}

class PickupScreen extends StatefulWidget {
  final CourierStore store;
  const PickupScreen({super.key, required this.store});
  @override
  State<PickupScreen> createState() => _PickupScreenState();
}

class _PickupScreenState extends State<PickupScreen> {
  final checked = <String>{};
  bool busy = false;

  String _key(CourierOrder o, CourierKantin k, int i) =>
      '${o.orderId}|${k.id}|$i';

  Future<void> _confirm(List<CourierOrder> orders) async {
    setState(() => busy = true);
    try {
      await widget.store.confirmPickup(orders.map((o) => o.orderId));
      if (!mounted) return;
      showMessage(context, 'Pesanan diambil. Lanjut antar.');
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        setState(() => busy = false);
        showMessage(context, friendlyError(error));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) {
          final orders = (widget.store.data?.active ?? const <CourierOrder>[])
              .where((o) => !o.isPickedUp)
              .toList();
          if (orders.isEmpty) {
            return Column(
              children: [
                CourierHeader(onBack: () => Navigator.of(context).pop()),
                const Expanded(
                  child: EmptyNote(
                    'Semua pesanan sudah diambil.',
                    icon: Icons.check_circle_outline,
                  ),
                ),
              ],
            );
          }
          final names = <String>{
            for (final o in orders) for (final k in o.kantins) k.name,
          }.toList();
          final allKeys = <String>[
            for (final o in orders)
              for (final k in o.kantins)
                for (var i = 0; i < k.items.length; i++) _key(o, k, i),
          ];
          final allReady = orders.every((o) => o.allReady);
          final allChecked = allKeys.every(checked.contains);
          return Column(
            children: [
              CourierHeader(onBack: () => Navigator.of(context).pop()),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  children: [
                    const Text(
                      'Ambil di Kios',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 14),
                    for (final name in names) ...[
                      _kantinCard(name, orders),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
              CourierBottomBar(
                children: [
                  FilledButton.icon(
                    onPressed: allReady && allChecked && !busy
                        ? () => _confirm(orders)
                        : null,
                    icon: const Icon(Icons.check),
                    label: const Text('Konfirmasi Ambil Semua'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _kantinCard(String name, List<CourierOrder> orders) {
    final entries = <(CourierOrder, CourierKantin)>[
      for (final o in orders)
        for (final k in o.kantins)
          if (k.name == name) (o, k),
    ];
    final ready = entries.every((e) => e.$2.isReady);
    final total = entries.fold(0, (sum, e) => sum + e.$2.items.length);
    final done = entries.fold(
      0,
      (sum, e) =>
          sum +
          [
            for (var i = 0; i < e.$2.items.length; i++) _key(e.$1, e.$2, i),
          ].where(checked.contains).length,
    );
    return WhitePanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.restaurant, color: Brand.navy),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                ),
              ),
              ready
                  ? const StatusPill('Siap', color: Brand.blue)
                  : const StatusPill('Belum siap', color: Brand.yellow, foreground: Brand.navy),
            ],
          ),
          const SizedBox(height: 10),
          if (!ready)
            const Text(
              'Menunggu kios menyiapkan pesanan. Status diperbarui otomatis.',
              style: TextStyle(color: Brand.muted),
            )
          else ...[
            Text(
              'Checklist item ($done dari $total sudah dicek)',
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 6),
            for (final e in entries)
              for (var i = 0; i < e.$2.items.length; i++)
                _itemRow(e.$1, e.$2, i),
          ],
          if (!ready)
            for (final e in entries)
              for (final item in e.$2.items)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${item.quantity}x ${item.name} · ${e.$1.code}',
                    style: const TextStyle(color: Brand.muted),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _itemRow(CourierOrder o, CourierKantin k, int i) {
    final item = k.items[i];
    final key = _key(o, k, i);
    final on = checked.contains(key);
    return InkWell(
      onTap: () => setState(() => on ? checked.remove(key) : checked.add(key)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              on ? Icons.check_box : Icons.check_box_outline_blank,
              color: Brand.navy,
              size: 30,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item.quantity}x ${item.name}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  if (item.options.isNotEmpty)
                    Text(item.options, style: const TextStyle(color: Brand.muted, fontSize: 13)),
                  if (item.note.isNotEmpty)
                    Text('Catatan: ${item.note}', style: const TextStyle(color: Brand.muted, fontSize: 13)),
                  Text(
                    '${o.code} · Lantai ${o.floor}',
                    style: const TextStyle(color: Brand.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DeliverScreen extends StatefulWidget {
  final CourierStore store;
  const DeliverScreen({super.key, required this.store});
  @override
  State<DeliverScreen> createState() => _DeliverScreenState();
}

class _DeliverScreenState extends State<DeliverScreen> {
  bool busy = false;

  Future<void> _arrive(CourierOrder o) async {
    setState(() => busy = true);
    try {
      if (o.arrivedAt == null) await widget.store.arrive(o.orderId);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => HandoverScreen(store: widget.store, orderId: o.orderId),
        ),
      );
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) {
          final orders = [
            ...?widget.store.data?.active.where((o) => o.isPickedUp),
          ]..sort((a, b) => a.floor.compareTo(b.floor));
          if (orders.isEmpty) {
            return Column(
              children: [
                CourierHeader(onBack: () => Navigator.of(context).pop()),
                const Expanded(
                  child: EmptyNote(
                    'Semua pesanan sudah diantar. Kerja bagus!',
                    icon: Icons.check_circle_outline,
                  ),
                ),
              ],
            );
          }
          final o = orders.first;
          final next = orders.length > 1 ? orders[1] : null;
          return Column(
            children: [
              CourierHeader(onBack: () => Navigator.of(context).pop()),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  children: [
                    const Text(
                      'Antar Sekarang',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        StatusPill('${orders.length} tujuan tersisa', color: Brand.navy),
                        const SizedBox(width: 10),
                        Text(o.building, style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    WhitePanel(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Tujuan berikutnya', style: TextStyle(color: Brand.muted)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.place_outlined, color: Brand.navy, size: 30),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  o.destination,
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Text(
                            'Pesanan ${o.code} · ${o.customer}',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(o.itemSummary, style: const TextStyle(color: Brand.muted)),
                          if (o.instruction.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text('Instruksi: ${o.instruction}'),
                          ],
                          if (next != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Brand.canvas,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.layers_outlined, color: Brand.navy),
                                  const SizedBox(width: 8),
                                  Text('Setelah ini: ${next.destination}'),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Pesan ini terkirim otomatis ke pelanggan saat kamu menekan "Sudah sampai":',
                      style: TextStyle(color: Brand.muted),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Brand.blue, width: 1.6),
                      ),
                      child: Text(
                        'Halo ${o.customer}, kurirmu sudah sampai di Lantai ${o.floor} Ruang ${o.room}. Mohon diambil dalam 5 menit ya.',
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
              CourierBottomBar(
                children: [
                  FilledButton.icon(
                    onPressed: busy ? null : () => _arrive(o),
                    icon: const Icon(Icons.check),
                    label: Text(
                      o.arrivedAt == null ? 'Sudah sampai' : 'Lanjut serah terima',
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );
}

class HandoverScreen extends StatefulWidget {
  final CourierStore store;
  final String orderId;
  const HandoverScreen({super.key, required this.store, required this.orderId});
  @override
  State<HandoverScreen> createState() => _HandoverScreenState();
}

class _HandoverScreenState extends State<HandoverScreen> {
  static const wait = Duration(minutes: 5);
  final note = TextEditingController();
  Timer? ticker;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    ticker?.cancel();
    note.dispose();
    super.dispose();
  }

  Future<void> _finish(CourierOrder o, {required bool left}) async {
    if (left) {
      final yes = await confirmDialog(
        context,
        title: 'Titipkan pesanan?',
        message:
            'Pesanan dinyatakan selesai dan kamu tidak perlu kembali. Pastikan lokasi titip sudah dicatat.',
        confirmLabel: 'Ya, titipkan',
        danger: true,
      );
      if (!yes || !mounted) return;
    }
    setState(() => busy = true);
    try {
      await widget.store.handover(
        o.orderId,
        left: left,
        note: left ? note.text.trim() : null,
      );
      if (!mounted) return;
      showMessage(
        context,
        left ? 'Pesanan dititipkan. Pendapatan masuk.' : 'Serah terima selesai. Pendapatan masuk.',
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        setState(() => busy = false);
        showMessage(context, friendlyError(error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.store.activeById(widget.orderId);
    if (o == null || o.arrivedAt == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              CourierHeader(onBack: () => Navigator.of(context).pop()),
              const Expanded(
                child: EmptyNote('Antaran ini sudah selesai.', icon: Icons.check_circle_outline),
              ),
            ],
          ),
        ),
      );
    }
    final left = o.arrivedAt!.add(wait).difference(DateTime.now());
    final over = left <= Duration.zero;
    final progress = over
        ? 1.0
        : 1 - left.inMilliseconds / wait.inMilliseconds;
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
                    'Serah Terima',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined, color: Brand.navy),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${o.code} · ${o.customer} · ${o.destination}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  WhitePanel(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.schedule, color: Brand.red),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Menunggu pelanggan',
                                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                              ),
                            ),
                            Text(
                              courierCountdown(left),
                              style: const TextStyle(
                                color: Brand.red,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          color: Brand.red,
                          backgroundColor: const Color(0xFFE3E7EB),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          over
                              ? 'Timer habis. Jika pelanggan tidak ada, titipkan pesanan dan catat lokasinya.'
                              : 'Serahkan pesanan ke pelanggan. Jika belum muncul, tunggu sampai timer habis.',
                          style: const TextStyle(color: Brand.muted),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Catatan lokasi titip',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: note,
                          enabled: over && !busy,
                          maxLength: 200,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Contoh: dititip di meja depan Ruang ${o.room}',
                            counterText: '',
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
                    const Icon(Icons.lock_outline, color: Brand.navy, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pendapatan ${formatRupiah(o.earning)} dilepas ke saldomu setelah konfirmasi.',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: busy ? null : () => _finish(o, left: false),
                  icon: const Icon(Icons.check),
                  label: const Text('Konfirmasi Serah Terima'),
                ),
                OutlinedButton.icon(
                  onPressed: over && !busy && note.text.trim().isNotEmpty
                      ? () => _finish(o, left: true)
                      : null,
                  style: dangerOutlinedStyle(height: 58),
                  icon: const Icon(Icons.phone_disabled),
                  label: const Text('Pelanggan tidak ada'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
