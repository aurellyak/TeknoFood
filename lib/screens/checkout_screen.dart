import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../state/cart.dart';
import '../widgets/common.dart';
import 'tracking_screen.dart';

class _Destination {
  final Building building;
  final int floor;
  final String room;
  final String instruction;
  final String note;
  const _Destination(
    this.building,
    this.floor,
    this.room,
    this.instruction,
    this.note,
  );
}

class CheckoutScreen extends StatefulWidget {
  final Cart cart;
  const CheckoutScreen({super.key, required this.cart});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final repo = CustomerRepository();
  late Future<(List<Building>, WalletInfo)> data;
  _Destination? destination;
  FeeQuote? fees;
  String? feeError;
  int _quoteToken = 0;
  bool expanded = false;
  bool submitting = false;

  Future<(List<Building>, WalletInfo)> _load() async {
    final results = await Future.wait<Object>([
      repo.getBuildings(),
      repo.getWallet(),
    ]);
    return (results[0] as List<Building>, results[1] as WalletInfo);
  }

  @override
  void initState() {
    super.initState();
    data = _load();
    widget.cart.addListener(_onCartChanged);
    data.then((value) {
      if (!mounted || destination != null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && destination == null) _editDestination(value.$1);
      });
    }, onError: (_) {});
  }

  @override
  void dispose() {
    widget.cart.removeListener(_onCartChanged);
    super.dispose();
  }

  void _onCartChanged() {
    if (!mounted) return;
    _recalculate();
  }

  Future<void> _recalculate() async {
    final d = destination;
    if (d == null || widget.cart.isEmpty) {
      setState(() {
        fees = null;
        feeError = null;
      });
      return;
    }
    final token = ++_quoteToken;
    try {
      final quote = await repo.getQuote(
        portions: widget.cart.totalPortions,
        buildingId: d.building.id,
        floor: d.floor,
        food: widget.cart.foodTotal,
      );
      if (mounted && token == _quoteToken) {
        setState(() {
          fees = quote;
          feeError = null;
        });
      }
    } catch (error) {
      if (mounted && token == _quoteToken) {
        setState(() {
          fees = null;
          feeError = friendlyError(error);
        });
      }
    }
  }

  int get total => widget.cart.foodTotal + (fees?.totalFees ?? 0);

  Future<void> _editDestination(List<Building> buildings) async {
    final result = await showModalBottomSheet<_Destination>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) =>
          _DestinationSheet(buildings: buildings, initial: destination),
    );
    if (result == null || !mounted) return;
    setState(() => destination = result);
    _recalculate();
  }

  Future<void> _editNote(int index) async {
    final controller = TextEditingController(
      text: widget.cart.lines[index].note,
    );
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Catatan',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLength: 200,
              maxLines: 2,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Masukkan permintaan khusus di sini',
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => Navigator.pop(sheetContext, controller.text),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (value != null && mounted) widget.cart.updateNote(index, value);
  }

  Future<void> _submit(WalletInfo wallet) async {
    final d = destination;
    final f = fees;
    if (d == null || f == null || widget.cart.isEmpty) {
      showMessage(context, 'Lengkapi tujuan pengantaran dulu.');
      return;
    }
    if (wallet.available < total) {
      showMessage(context, 'Saldo tersedia tidak mencukupi.');
      return;
    }
    setState(() => submitting = true);
    try {
      final id = await repo.createOrder(
        destination: d.building,
        floor: d.floor,
        room: d.room,
        instruction: d.instruction,
        note: d.note,
        lines: widget.cart.lines,
      );
      widget.cart.removeListener(_onCartChanged);
      widget.cart.clear();
      if (!mounted) return;
      final navigator = Navigator.of(context);
      navigator.popUntil((route) => route.isFirst);
      navigator.push(
        MaterialPageRoute(builder: (_) => TrackingScreen(orderId: id)),
      );
    } catch (error) {
      if (mounted) {
        setState(() => submitting = false);
        showMessage(context, friendlyError(error));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Checkout')),
    body: FutureBuilder<(List<Building>, WalletInfo)>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ScreenError(
            message: friendlyError(snapshot.error!),
            retry: () => setState(() => data = _load()),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final (buildings, wallet) = snapshot.data!;
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                children: [
                  _destinationCard(buildings),
                  const SizedBox(height: 14),
                  _itemsCard(),
                  const SizedBox(height: 14),
                  _summaryCard(),
                  if (feeError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              feeError!,
                              style: const TextStyle(color: Brand.red),
                            ),
                          ),
                          TextButton(
                            onPressed: _recalculate,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  const Text(
                    'Nominal final dihitung ulang di server. Saldo ditahan saat pesanan dibuat dan baru dipotong setelah kamu mengonfirmasi pesanan diterima.',
                    style: TextStyle(fontSize: 12, color: Brand.muted),
                  ),
                ],
              ),
            ),
            _bottomPanel(wallet),
          ],
        );
      },
    ),
  );

  Widget _destinationCard(List<Building> buildings) {
    final d = destination;
    return WhitePanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 14,
                backgroundColor: Brand.blue,
                child: Icon(Icons.location_on, color: Colors.white, size: 17),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d == null ? 'Pilih tujuan pengantaran' : d.room,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      d == null
                          ? 'Gedung, lantai, dan ruangan'
                          : 'Lt. ${d.floor}, ${d.building.name}',
                      style: const TextStyle(color: Brand.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                style: dangerOutlinedStyle(pill: true, height: 36),
                onPressed: submitting
                    ? null
                    : () => _editDestination(buildings),
                child: Text(d == null ? 'Pilih' : 'Ganti'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: submitting ? null : () => _editDestination(buildings),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEFE4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      d != null && d.instruction.isNotEmpty
                          ? d.instruction
                          : 'Isi detail tujuan & instruksi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Brand.muted, fontSize: 12),
                    ),
                  ),
                  const Icon(Icons.edit_outlined, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemsCard() => AnimatedBuilder(
    animation: widget.cart,
    builder: (context, _) {
      if (widget.cart.isEmpty) {
        return const WhitePanel(
          child: EmptyNote(
            'Keranjang kosong.',
            icon: Icons.shopping_basket_outlined,
          ),
        );
      }
      return WhitePanel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < widget.cart.lines.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              _itemRow(i),
            ],
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Ada lagi yang mau dibeli?',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: submitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Tambah'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _itemRow(int index) {
    final line = widget.cart.lines[index];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SizedBox(
              height: 108,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.menu.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    formatRupiah(line.lineTotal),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (line.options.isNotEmpty)
                    Text(
                      line.options.map((o) => o.name).join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Brand.muted, fontSize: 12),
                    ),
                  const Spacer(),
                  Row(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: submitting ? null : () => _editNote(index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F1F3),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Brand.line),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.notes_rounded, size: 14),
                              const SizedBox(width: 5),
                              Text(
                                line.note.isEmpty ? 'Catatan' : 'Catatan ✓',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      _stepper(
                        Icons.remove,
                        submitting
                            ? null
                            : () => widget.cart.changeQuantity(
                                index,
                                line.quantity - 1,
                              ),
                      ),
                      SizedBox(
                        width: 30,
                        child: Text(
                          '${line.quantity}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      _stepper(
                        Icons.add,
                        submitting || line.quantity >= 99
                            ? null
                            : () => widget.cart.changeQuantity(
                                index,
                                line.quantity + 1,
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          ProductImage(
            url: line.menu.photoUrl,
            width: 112,
            height: 108,
            radius: 12,
          ),
        ],
      ),
    );
  }

  Widget _stepper(IconData icon, VoidCallback? onTap) => InkResponse(
    onTap: onTap,
    child: Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: onTap == null ? Brand.line : Brand.blue,
          width: 1.6,
        ),
      ),
      child: Icon(
        icon,
        size: 16,
        color: onTap == null ? Brand.muted : Brand.blue,
      ),
    ),
  );

  Widget _summaryCard() => AnimatedBuilder(
    animation: widget.cart,
    builder: (context, _) {
      final f = fees;
      return WhitePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ringkasan Pembayaran',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                children: [
                  PriceLine('Harga Makanan', widget.cart.foodTotal),
                  PriceLine(
                    'Biaya Layanan',
                    f?.serviceFee ?? 0,
                    valueText: f == null ? '-' : null,
                  ),
                  PriceLine(
                    f != null && f.courierCount > 1
                        ? 'Ongkos Kirim (${f.courierCount} kurir)'
                        : 'Ongkos Kirim',
                    f?.deliveryFee ?? 0,
                    valueText: f == null ? '-' : null,
                  ),
                  if (f == null || f.floorFee > 0)
                    PriceLine(
                      'Biaya Lantai',
                      f?.floorFee ?? 0,
                      valueText: f == null ? '-' : null,
                    ),
                  if (f == null || f.platformFee > 0)
                    PriceLine(
                      'Biaya Operasional',
                      f?.platformFee ?? 0,
                      valueText: f == null ? '-' : null,
                    ),
                  if (f != null)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Ongkir dan biaya lantai dibagi rata jika kurir mengantar pesanan lain ke gedung yang sama. Selisihnya dikembalikan ke saldomu.',
                        style: TextStyle(color: Brand.muted, fontSize: 12),
                      ),
                    ),
                  if (f == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Pilih tujuan pengantaran untuk menghitung biaya layanan dan ongkir.',
                        style: TextStyle(color: Brand.muted, fontSize: 12),
                      ),
                    ),
                  const Divider(height: 18, color: Brand.ink),
                  PriceLine('Total Pembayaran', total, emphasis: true),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _bottomPanel(WalletInfo wallet) {
    final f = fees;
    final enough = wallet.available >= total;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => setState(() => expanded = !expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Total Pembayaran',
                            style: TextStyle(color: Brand.muted, fontSize: 13),
                          ),
                        ),
                        Icon(
                          expanded
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          size: 22,
                        ),
                      ],
                    ),
                    if (!expanded)
                      Text(
                        formatNumber(total),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (expanded)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  children: [
                    PriceLine('Saldo', wallet.available, emphasis: true),
                    PriceLine('Total Pembayaran', -total, emphasis: true),
                    const Divider(height: 10, color: Brand.ink),
                    PriceLine(
                      'Sisa Saldo',
                      wallet.available - total,
                      emphasis: true,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed:
                    widget.cart.isEmpty || submitting || f == null || !enough
                    ? null
                    : () => _submit(wallet),
                child: Text(
                  submitting
                      ? 'Membuat pesanan...'
                      : f != null && !enough
                      ? 'Saldo tidak cukup'
                      : 'Pesan dan antar sekarang',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DestinationSheet extends StatefulWidget {
  final List<Building> buildings;
  final _Destination? initial;
  const _DestinationSheet({required this.buildings, required this.initial});
  @override
  State<_DestinationSheet> createState() => _DestinationSheetState();
}

class _DestinationSheetState extends State<_DestinationSheet> {
  final form = GlobalKey<FormState>();
  late final TextEditingController room;
  late final TextEditingController instruction;
  late final TextEditingController note;
  Building? building;
  int? floor;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    room = TextEditingController(text: i?.room ?? '');
    instruction = TextEditingController(text: i?.instruction ?? '');
    note = TextEditingController(text: i?.note ?? '');
    building = i?.building;
    floor = i?.floor;
  }

  @override
  void dispose() {
    room.dispose();
    instruction.dispose();
    note.dispose();
    super.dispose();
  }

  void _save() {
    if (!form.currentState!.validate()) return;
    Navigator.pop(
      context,
      _Destination(
        building!,
        floor!,
        room.text.trim(),
        instruction.text.trim(),
        note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      MediaQuery.of(context).viewInsets.bottom + 20,
    ),
    child: Form(
      key: form,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Tujuan Pengantaran',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<Building>(
              isExpanded: true,
              initialValue: building,
              decoration: const InputDecoration(labelText: 'Gedung tujuan'),
              items: widget.buildings
                  .map(
                    (b) => DropdownMenuItem(
                      value: b,
                      child: Text(b.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() {
                building = v;
                floor = null;
              }),
              validator: (v) => v == null ? 'Pilih gedung tujuan' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: ValueKey(building?.id),
              initialValue: floor,
              decoration: const InputDecoration(labelText: 'Lantai tujuan'),
              items: building == null
                  ? const []
                  : List.generate(
                      building!.maxFloor,
                      (i) => DropdownMenuItem(
                        value: i + 1,
                        child: Text('Lantai ${i + 1}'),
                      ),
                    ),
              onChanged: building == null
                  ? null
                  : (v) => setState(() => floor = v),
              validator: (v) => v == null ? 'Pilih lantai' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: room,
              decoration: const InputDecoration(
                labelText: 'Nomor / nama ruangan',
                hintText: 'Contoh: Ruang Lab. Pemrograman Dasar',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Ruangan wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: instruction,
              decoration: const InputDecoration(
                labelText: 'Instruksi antar (opsional)',
                hintText: 'Contoh: titip ke meja depan',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: note,
              decoration: const InputDecoration(
                labelText: 'Catatan pesanan (opsional)',
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(onPressed: _save, child: const Text('Simpan Tujuan')),
          ],
        ),
      ),
    ),
  );
}