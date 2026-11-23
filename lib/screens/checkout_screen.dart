import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../state/cart.dart';
import '../widgets/common.dart';
import 'tracking_screen.dart';

class _CheckoutData {
  final List<Building> buildings;
  final WalletInfo wallet;
  const _CheckoutData(this.buildings, this.wallet);
}

class CheckoutScreen extends StatefulWidget {
  final Cart cart;
  const CheckoutScreen({super.key, required this.cart});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final repo = CustomerRepository();
  final form = GlobalKey<FormState>();
  final room = TextEditingController();
  final instruction = TextEditingController();
  final note = TextEditingController();
  late Future<_CheckoutData> data;
  Future<FeeQuote>? quote;
  Building? destination;
  int? floor;
  bool submitting = false;

  Future<_CheckoutData> _load() async {
    final results = await Future.wait<Object>([repo.getBuildings(), repo.getWallet()]);
    return _CheckoutData(results[0] as List<Building>, results[1] as WalletInfo);
  }

  @override
  void initState() { super.initState(); data = _load(); }
  @override
  void dispose() { room.dispose(); instruction.dispose(); note.dispose(); super.dispose(); }

  void _recalculate() => setState(() {
    quote = (destination != null && floor != null && !widget.cart.isEmpty)
        ? repo.getQuote(portions: widget.cart.totalPortions,
            buildingId: destination!.id, floor: floor!)
        : null;
  });

  Future<void> _submit(FeeQuote fees, WalletInfo wallet) async {
    if (!form.currentState!.validate() || destination == null || floor == null || widget.cart.isEmpty) return;
    if (wallet.available < widget.cart.foodTotal + fees.totalFees) {
      showMessage(context, 'Saldo tersedia tidak mencukupi.');
      return;
    }
    setState(() => submitting = true);
    try {
      final id = await repo.createOrder(destination: destination!, floor: floor!,
        room: room.text.trim(), instruction: instruction.text.trim(), note: note.text.trim(),
        lines: widget.cart.lines);
      widget.cart.clear();
      if (!mounted) return;
      // Return to the shell before opening tracking; back goes to the home tab.
      final navigator = Navigator.of(context);
      navigator.popUntil((route) => route.isFirst);
      navigator.push(MaterialPageRoute(builder: (_) => TrackingScreen(orderId: id)));
    } catch (error) {
      if (mounted) {
        final text = error.toString();
        if (text.contains('INSUFFICIENT_BALANCE')) {
          showMessage(context, 'Saldo tidak mencukupi atau sudah dipakai transaksi lain.');
        } else if (text.contains('MENU_UNAVAILABLE') || text.contains('KANTIN_CLOSED')) {
          showMessage(context, 'Ada menu habis atau kantin sudah tutup. Periksa keranjang.');
        } else if (text.contains('KANTIN_LIMIT')) {
          showMessage(context, 'Pesanan maksimal 2 kantin dari gedung asal yang sama.');
        } else {
          showMessage(context, 'Pesanan gagal: $error');
        }
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Checkout')),
    body: FutureBuilder<_CheckoutData>(future: data, builder: (context, snapshot) {
      if (snapshot.hasError) return ScreenError(message: '${snapshot.error}',
        retry: () => setState(() => data = _load()));
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final checkout = snapshot.data!;
      return Form(key: form, child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 35), children: [
          const Text('Tujuan Pengantaran', style: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          WhitePanel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<Building>(
                isExpanded: true, value: destination,
                decoration: const InputDecoration(labelText: 'Gedung tujuan'),
                items: checkout.buildings.map((b) => DropdownMenuItem(
                  value: b, child: Text(b.name, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: submitting ? null : (v) {
                  destination = v; floor = null; _recalculate();
                },
                validator: (v) => v == null ? 'Pilih gedung tujuan' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                key: ValueKey(destination?.id),
                value: floor,
                decoration: const InputDecoration(labelText: 'Lantai tujuan'),
                items: destination == null ? [] : List.generate(
                  destination!.maxFloor, (i) => DropdownMenuItem(
                    value: i + 1, child: Text('Lantai ${i + 1}'))),
                onChanged: destination == null || submitting ? null : (v) {
                  floor = v; _recalculate();
                },
                validator: (v) => v == null ? 'Pilih lantai' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(controller: room,
                decoration: const InputDecoration(labelText: 'Nomor / nama ruangan',
                  hintText: 'Contoh: Lab Pemrograman Dasar'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Ruangan wajib diisi' : null),
              const SizedBox(height: 12),
              TextField(controller: instruction, maxLines: 2,
                decoration: const InputDecoration(labelText: 'Instruksi antar (opsional)',
                  hintText: 'Contoh: titip ke meja depan')),
              const SizedBox(height: 12),
              TextField(controller: note, maxLines: 2,
                decoration: const InputDecoration(labelText: 'Catatan pesanan (opsional)')),
            ],
          )),
          const SizedBox(height: 22),
          Row(children: [
            const Expanded(child: Text('Item yang dipesan',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
            Text('${widget.cart.totalPortions} porsi'),
          ]),
          const SizedBox(height: 10),
          if (widget.cart.isEmpty) const WhitePanel(child: Text('Keranjang kosong.')),
          for (var i = 0; i < widget.cart.lines.length; i++) ...[
            _itemCard(i),
            const SizedBox(height: 9),
          ],
          const SizedBox(height: 13),
          const Text('Ringkasan Pembayaran', style: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          WhitePanel(child: Column(children: [
            PriceLine('Harga makanan', widget.cart.foodTotal),
            if (quote == null) const Padding(padding: EdgeInsets.all(10),
              child: Text('Pilih gedung dan lantai tujuan untuk menghitung ongkir.',
                style: TextStyle(color: Brand.muted))),
            if (quote != null) FutureBuilder<FeeQuote>(future: quote,
              builder: (context, fees) {
                if (fees.hasError) return Text('Perhitungan biaya gagal: ${fees.error}',
                  style: const TextStyle(color: Brand.red));
                if (!fees.hasData) return const LinearProgressIndicator();
                final f = fees.data!;
                final estimated = widget.cart.foodTotal + f.totalFees;
                return Column(children: [
                  PriceLine('Biaya layanan', f.serviceFee),
                  PriceLine('Ongkos kirim (${f.courierCount} kurir)', f.deliveryFee),
                  PriceLine('Biaya lantai', f.floorFee),
                  const Divider(),
                  PriceLine('Total pembayaran', estimated, emphasis: true),
                  const SizedBox(height: 10),
                  const Divider(),
                  PriceLine('Saldo tersedia', checkout.wallet.available),
                  PriceLine('Saldo tersedia setelah ditahan',
                    checkout.wallet.available - estimated, emphasis: true),
                  const SizedBox(height: 14),
                  SizedBox(width: double.infinity,
                    child: FilledButton(onPressed: widget.cart.isEmpty || submitting ||
                        checkout.wallet.available < estimated
                      ? null : () => _submit(f, checkout.wallet),
                      child: Text(submitting ? 'Membuat pesanan...' : 'Pesan dan antar sekarang'))),
                ]);
              },
            ),
          ])),
          const SizedBox(height: 10),
          const Text('Nominal final dihitung ulang di database. Saldo akan ditahan saat order dibuat dan baru dipotong saat pesanan selesai.',
            style: TextStyle(fontSize: 12, color: Brand.muted)),
        ],
      ));
    }),
  );

  Widget _itemCard(int index) {
    final line = widget.cart.lines[index];
    return WhitePanel(child: Column(children: [
      Row(children: [
        ProductImage(url: line.menu.photoUrl, width: 70, height: 65),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(line.menu.name, style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(formatRupiah(line.lineTotal),
            style: const TextStyle(color: Brand.blue, fontWeight: FontWeight.w700)),
          if (line.options.isNotEmpty) Text(line.options.map((o) => o.name).join(', '),
            style: const TextStyle(color: Brand.muted, fontSize: 12)),
          if (line.note.isNotEmpty) Text('Catatan: ${line.note}',
            style: const TextStyle(color: Brand.muted, fontSize: 12)),
        ])),
        IconButton(onPressed: submitting ? null : () {
          widget.cart.removeAt(index); _recalculate();
        }, icon: const Icon(Icons.delete_outline, color: Brand.red)),
      ]),
      const Divider(),
      Row(children: [
        const Text('Jumlah', style: TextStyle(fontWeight: FontWeight.w600)),
        const Spacer(),
        IconButton(onPressed: submitting ? null : () {
          widget.cart.changeQuantity(index, line.quantity - 1); _recalculate();
        }, icon: const Icon(Icons.remove_circle_outline, color: Brand.blue)),
        Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.w700)),
        IconButton(onPressed: submitting ? null : () {
          widget.cart.changeQuantity(index, line.quantity + 1); _recalculate();
        }, icon: const Icon(Icons.add_circle_outline, color: Brand.blue)),
      ]),
    ]));
  }
}
