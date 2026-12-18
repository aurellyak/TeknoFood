import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../domain/kantin_models.dart';
import '../domain/models.dart';
import '../state/kantin_store.dart';
import '../widgets/common.dart';
import '../widgets/kantin_widgets.dart';

Future<void> _guard(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  try {
    await action();
    if (context.mounted && success != null) showMessage(context, success);
  } catch (error) {
    if (context.mounted) showMessage(context, friendlyError(error));
  }
}

class KantinOrdersTab extends StatefulWidget {
  final KantinStore store;
  final VoidCallback onBack;
  const KantinOrdersTab({super.key, required this.store, required this.onBack});
  @override
  State<KantinOrdersTab> createState() => _KantinOrdersTabState();
}

class _KantinOrdersTabState extends State<KantinOrdersTab> {
  bool showActive = false;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final store = widget.store;
      final incoming = store.incoming.toList();
      final active = store.active.toList();
      final shown = showActive ? active : incoming;
      return SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KantinHeader(onBack: widget.onBack),
            KantinTitle(
              showActive ? 'Status Pesanan' : 'Pesanan Masuk',
              subtitle: showActive
                  ? 'Pesanan yang sedang kamu siapkan.'
                  : 'Jawab pesanan baru secepat mungkin.',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  KantinChip(
                    label: 'Baru (${incoming.length})',
                    selected: !showActive,
                    onTap: () => setState(() => showActive = false),
                  ),
                  const SizedBox(width: 10),
                  KantinChip(
                    label: 'Diproses (${active.length})',
                    selected: showActive,
                    onTap: () => setState(() => showActive = true),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: store.reload,
                child: store.loading
                    ? const Center(child: CircularProgressIndicator())
                    : store.error != null && store.orders.isEmpty
                    ? ListView(
                        children: [
                          ScreenError(
                            message: friendlyError(store.error!),
                            retry: store.reload,
                          ),
                        ],
                      )
                    : shown.isEmpty
                    ? ListView(
                        children: [
                          EmptyNote(
                            showActive
                                ? 'Belum ada pesanan yang sedang diproses.'
                                : 'Belum ada pesanan baru. Halaman ini diperbarui otomatis.',
                            icon: Icons.inbox_outlined,
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, i) =>
                            _OrderCard(store: store, order: shown[i]),
                      ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _OrderCard extends StatelessWidget {
  final KantinStore store;
  final KantinOrder order;
  const _OrderCard({required this.store, required this.order});

  @override
  Widget build(BuildContext context) => WhitePanel(
    padding: const EdgeInsets.all(18),
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            KantinOrderDetailScreen(store: store, orderKantinId: order.id),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Pesanan #${order.orderCode}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            order.isIncoming
                ? const KantinPill('Baru', color: Brand.red)
                : KantinPill(
                    order.activeLabel,
                    color: switch (order.status) {
                      'preparing' => Brand.orange,
                      'ready' => Brand.navy,
                      'picked_up' => Brand.purple,
                      _ => Brand.blue,
                    },
                  ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${order.customerName} • ${formatStamp(order.createdAt)}',
          style: const TextStyle(color: Brand.muted, fontSize: 13),
        ),
        if (order.isCombined) ...[
          const SizedBox(height: 12),
          _CombinedBanner(order: order),
        ],
        if (!order.isIncoming) ...[
          const SizedBox(height: 14),
          _Steps(status: order.status),
        ],
        const SizedBox(height: 14),
        const Text(
          'Yang harus kamu siapkan',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: Brand.muted,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 6),
        OrderLines(order: order),
        const Divider(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Total pesananmu',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              formatRupiah(order.subtotal),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ],
        ),
        const SizedBox(height: 14),
        OrderActionBar(store: store, order: order),
      ],
    ),
  );
}

class _CombinedBanner extends StatelessWidget {
  final KantinOrder order;
  const _CombinedBanner({required this.order});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Brand.yellow,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.call_split, size: 20, color: Brand.navy),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'GABUNGAN ${order.siblings.length + 1} kantin. Kamu hanya menyiapkan bagian kantinmu sendiri.',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: Brand.navy,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Steps extends StatelessWidget {
  final String status;
  const _Steps({required this.status});
  @override
  Widget build(BuildContext context) {
    const labels = ['Diterima', 'Diproses', 'Siap diambil'];
    final stage = switch (status) {
      'accepted' => 0,
      'preparing' => 1,
      _ => 2,
    };
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: i <= stage
                      ? Brand.navy
                      : const Color(0xFFE4E6EA),
                  child: Icon(
                    i < stage || (i == 2 && stage == 2)
                        ? Icons.check
                        : Icons.circle,
                    size: i < stage || (i == 2 && stage == 2) ? 16 : 8,
                    color: i <= stage ? Colors.white : Brand.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: i <= stage ? Brand.navy : Brand.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class OrderLines extends StatelessWidget {
  final KantinOrder order;
  const OrderLines({super.key, required this.order});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final l in order.items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 34,
                child: Text(
                  '${l.quantity}x',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: Brand.navy,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    if (l.options.isNotEmpty)
                      Text(
                        l.options.join(', '),
                        style: const TextStyle(
                          color: Brand.muted,
                          fontSize: 13,
                        ),
                      ),
                    if ((l.note ?? '').isNotEmpty)
                      Text(
                        'Catatan: ${l.note}',
                        style: const TextStyle(
                          color: Brand.red,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      if ((order.note ?? '').isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Catatan pembeli: ${order.note}',
            style: const TextStyle(
              color: Brand.red,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
    ],
  );
}

class OrderActionBar extends StatefulWidget {
  final KantinStore store;
  final KantinOrder order;
  final bool popOnReject;
  const OrderActionBar({
    super.key,
    required this.store,
    required this.order,
    this.popOnReject = false,
  });
  @override
  State<OrderActionBar> createState() => _OrderActionBarState();
}

class _OrderActionBarState extends State<OrderActionBar> {
  bool busy = false;

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => busy = true);
    await _guard(context, action, success: success);
    if (mounted) setState(() => busy = false);
  }

  Future<void> _reject() async {
    final navigator = Navigator.of(context);
    final done = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            KantinRejectScreen(store: widget.store, order: widget.order),
      ),
    );
    if (done == true && widget.popOnReject) navigator.pop();
  }

  Widget _hint(String text, {IconData icon = Icons.hourglass_top}) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF0F3),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Icon(icon, size: 18, color: Brand.navy),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Brand.navy,
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final store = widget.store;
    if (o.isIncoming) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              style: dangerOutlinedStyle(height: 56),
              onPressed: busy ? null : _reject,
              icon: const Icon(Icons.close),
              label: const Text(
                'Tolak',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: busy
                  ? null
                  : () => _run(
                      () => store.changeStatus(o, 'accepted'),
                      'Pesanan diterima.',
                    ),
              icon: const Icon(Icons.check),
              label: Text(busy ? '...' : 'Terima'),
            ),
          ),
        ],
      );
    }
    return switch (o.status) {
      'accepted' when o.orderStatus == 'pending_confirmation' => _hint(
        'Menunggu kantin lain menjawab pesanan ini.',
      ),
      'accepted' when o.orderStatus == 'awaiting_decision' => _hint(
        'Menunggu pembeli memutuskan pesanan.',
      ),
      'accepted' => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: busy
              ? null
              : () => _run(
                  () => store.changeStatus(o, 'preparing'),
                  'Mulai disiapkan.',
                ),
          child: Text(busy ? 'Memproses...' : 'Mulai Disiapkan'),
        ),
      ),
      'preparing' => SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: busy
              ? null
              : () => _run(
                  () => store.changeStatus(o, 'ready'),
                  'Pesanan siap diambil kurir.',
                ),
          icon: const Icon(Icons.check_circle_outline),
          label: Text(busy ? 'Memproses...' : 'Pesanan Siap Diambil'),
        ),
      ),
      'ready' => _hint(
        'Menunggu kurir mengambil pesanan.',
        icon: Icons.delivery_dining,
      ),
      'picked_up' => _hint(
        'Pesanan sudah diambil kurir.',
        icon: Icons.check_circle_outline,
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

class KantinOrderDetailScreen extends StatelessWidget {
  final KantinStore store;
  final String orderKantinId;
  const KantinOrderDetailScreen({
    super.key,
    required this.store,
    required this.orderKantinId,
  });

  String _siblingLabel(String status) => switch (status) {
    'pending' => 'Belum menjawab',
    'accepted' => 'Sudah menerima',
    'preparing' => 'Sedang disiapkan',
    'ready' => 'Siap diambil',
    'picked_up' => 'Sudah diambil',
    'rejected' => 'Menolak',
    _ => 'Dibatalkan',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final order = store.orderById(orderKantinId);
          if (order == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KantinHeader(onBack: () => Navigator.pop(context)),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    Text(
                      order.isCombined
                          ? 'Pesanan Gabungan'
                          : 'Pesanan #${order.orderCode}',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Brand.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '#${order.orderCode} • ${order.customerName} • ${formatStamp(order.createdAt)}',
                      style: const TextStyle(color: Brand.muted),
                    ),
                    const SizedBox(height: 16),
                    if (order.isCombined) ...[
                      WhitePanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Status tiap kantin',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Kantinmu',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                KantinPill(
                                  order.isIncoming
                                      ? 'Belum dijawab'
                                      : _siblingLabel(order.status),
                                  color: order.isIncoming
                                      ? Brand.orange
                                      : Brand.navy,
                                ),
                              ],
                            ),
                            for (final s in order.siblings) ...[
                              const Divider(height: 22),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  KantinPill(
                                    _siblingLabel(s.status),
                                    color:
                                        s.status == 'rejected' ||
                                            s.status == 'cancelled'
                                        ? Brand.red
                                        : s.status == 'pending'
                                        ? Brand.orange
                                        : Brand.navy,
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 10),
                            const Text(
                              'Kurir baru berangkat kalau semua kantin sudah menerima.',
                              style: TextStyle(
                                color: Brand.muted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    WhitePanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Yang harus kamu siapkan',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 10),
                          OrderLines(order: order),
                          const Divider(height: 24),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Total pesananmu',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              Text(
                                formatRupiah(order.subtotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (order.status == 'rejected' &&
                        (order.rejectReason ?? '').isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Alasan penolakan: ${order.rejectReason}',
                        style: const TextStyle(
                          color: Brand.red,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!order.isHistory)
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 8,
                        offset: Offset(0, -3),
                      ),
                    ],
                  ),
                  child: OrderActionBar(
                    store: store,
                    order: order,
                    popOnReject: true,
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class KantinRejectScreen extends StatefulWidget {
  final KantinStore store;
  final KantinOrder order;
  const KantinRejectScreen({
    super.key,
    required this.store,
    required this.order,
  });
  @override
  State<KantinRejectScreen> createState() => _KantinRejectScreenState();
}

class _KantinRejectScreenState extends State<KantinRejectScreen> {
  static const reasons = [
    'Menu sedang habis',
    'Kantin sedang penuh',
    'Kantin mau tutup',
    'Lainnya',
  ];
  final other = TextEditingController();
  String? selected;
  bool busy = false;

  @override
  void dispose() {
    other.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = selected == 'Lainnya' && other.text.trim().isNotEmpty
        ? other.text.trim()
        : selected;
    if (reason == null) {
      showMessage(context, 'Pilih alasan penolakan dulu.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.store.changeStatus(widget.order, 'rejected', reason: reason);
      if (mounted) {
        showMessage(context, 'Pesanan ditolak.');
        Navigator.of(context).pop(true);
      }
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KantinHeader(onBack: () => Navigator.pop(context)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                const Text(
                  'Kenapa ditolak?',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Brand.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pesanan #${widget.order.orderCode}. Pembeli akan diberi tahu alasannya.',
                  style: const TextStyle(color: Brand.muted, fontSize: 15),
                ),
                const SizedBox(height: 18),
                for (final r in reasons)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: busy ? null : () => setState(() => selected = r),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected == r ? Brand.navy : Brand.line,
                            width: selected == r ? 2 : 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                r,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 17,
                                ),
                              ),
                            ),
                            Icon(
                              selected == r
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              color: selected == r ? Brand.navy : Brand.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (selected == 'Lainnya')
                  TextField(
                    controller: other,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      hintText: 'Tulis alasan singkat',
                    ),
                  ),
                if (widget.order.isCombined)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Brand.yellow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Pesanan ini gabungan beberapa kantin. Kalau kamu menolak, pembeli akan memilih: lanjut dengan kantin lain atau membatalkan semuanya.',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Brand.navy,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: dangerFilledStyle(),
                    onPressed: busy ? null : _submit,
                    child: Text(busy ? 'Memproses...' : 'Tolak Pesanan'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => Navigator.pop(context, false),
                    child: const Text('Tidak Jadi'),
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