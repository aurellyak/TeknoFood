import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../domain/models.dart';

class WhitePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  const WhitePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class PriceLine extends StatelessWidget {
  final String label;
  final int amount;
  final bool emphasis;
  final bool plain;
  final String? valueText;
  const PriceLine(
    this.label,
    this.amount, {
    super.key,
    this.emphasis = false,
    this.plain = true,
    this.valueText,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: emphasis ? FontWeight.w800 : FontWeight.w500,
              fontSize: emphasis ? 16 : 15,
              color: emphasis ? Brand.ink : Brand.muted,
            ),
          ),
        ),
        Text(
          valueText ?? (plain ? formatNumber(amount) : formatRupiah(amount)),
          style: TextStyle(
            fontWeight: emphasis ? FontWeight.w800 : FontWeight.w600,
            fontSize: emphasis ? 16 : 15,
            color: emphasis ? Brand.ink : Brand.muted,
          ),
        ),
      ],
    ),
  );
}

class StatusPill extends StatelessWidget {
  final String text;
  final Color color;
  final Color foreground;
  const StatusPill(
    this.text, {
    super.key,
    required this.color,
    this.foreground = Colors.white,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: foreground,
        fontSize: 12,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class ProductImage extends StatelessWidget {
  final String? url;
  final IconData fallback;
  final double width;
  final double height;
  final double radius;
  final Color background;
  final Color iconColor;
  const ProductImage({
    super.key,
    this.url,
    this.fallback = Icons.restaurant,
    this.width = 100,
    this.height = 90,
    this.radius = 14,
    this.background = const Color(0xFFFFF0B8),
    this.iconColor = Brand.navy,
  });

  Widget _placeholder() => Container(
    width: width,
    height: height,
    color: background,
    child: Icon(
      fallback,
      size: (height * .4).clamp(20.0, 44.0).toDouble(),
      color: iconColor,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final u = url?.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (u == null || u.isEmpty)
          ? _placeholder()
          : Image.network(
              u,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _placeholder(),
            ),
    );
  }
}

class TopSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String hint;
  final VoidCallback? onAvatarTap;
  const TopSearchBar({
    super.key,
    this.controller,
    this.onChanged,
    this.hint = 'Find services, food, or places',
    this.onAvatarTap,
  });
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A001222),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hint,
              filled: false,
              prefixIcon: const Icon(Icons.search, color: Brand.ink),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ),
      const SizedBox(width: 10),
      InkWell(
        customBorder: const CircleBorder(),
        onTap: onAvatarTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x1A001222),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: Brand.purpleSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person, color: Brand.purple, size: 20),
            ),
          ),
        ),
      ),
    ],
  );
}

class CategoryCards extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  const CategoryCards({
    super.key,
    required this.value,
    required this.onChanged,
  });
  static const _items = <(String, String)>[
    ('makanan', 'Makanan'),
    ('minuman', 'Minuman'),
    ('snack', 'Snack'),
  ];
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final item in _items) ...[
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onChanged(value == item.$1 ? null : item.$1),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
              decoration: BoxDecoration(
                color: value == item.$1 ? Brand.blueSoft : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: value == item.$1 ? Brand.blue : Colors.transparent,
                  width: 1.4,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A001222),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      item.$2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.restaurant, color: Brand.red, size: 16),
                ],
              ),
            ),
          ),
        ),
        if (item.$1 != 'snack') const SizedBox(width: 10),
      ],
    ],
  );
}

class ScreenError extends StatelessWidget {
  final String message;
  final VoidCallback? retry;
  const ScreenError({super.key, required this.message, this.retry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_rounded, color: Brand.muted, size: 36),
          const SizedBox(height: 12),
          const Text(
            'Data belum bisa dimuat',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Brand.muted),
          ),
          if (retry != null) ...[
            const SizedBox(height: 14),
            OutlinedButton(onPressed: retry, child: const Text('Coba lagi')),
          ],
        ],
      ),
    ),
  );
}

class EmptyNote extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyNote(this.text, {super.key, this.icon = Icons.inbox_outlined});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
    child: Column(
      children: [
        Icon(icon, size: 40, color: Brand.muted),
        const SizedBox(height: 10),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Brand.muted),
        ),
      ],
    ),
  );
}

String friendlyError(Object error) {
  final text = error.toString();
  const known = <String, String>{
    'INSUFFICIENT_BALANCE':
        'Saldo tidak mencukupi atau sudah dipakai transaksi lain.',
    'MENU_UNAVAILABLE': 'Ada menu yang sedang habis. Periksa keranjang.',
    'KANTIN_CLOSED': 'Ada kantin yang sudah tutup. Periksa keranjang.',
    'KANTIN_LIMIT': 'Pesanan maksimal 2 kantin dari gedung asal yang sama.',
    'INVALID_STATE': 'Status pesanan sudah berubah. Muat ulang halaman.',
    'INVALID_TRANSITION': 'Status pesanan sudah berubah. Muat ulang halaman.',
    'ORDER_NOT_FOUND': 'Pesanan tidak ditemukan.',
    'INVALID_AMOUNT': 'Nominal top up harus antara Rp 1.000 dan Rp 5.000.000.',
    'FORBIDDEN': 'Kamu tidak punya akses untuk aksi ini.',
    'NOT_COURIER': 'Akun ini bukan akun kurir.',
    'SOP_REQUIRED': 'Setujui SOP kurir dulu sebelum mulai.',
    'NOT_AVAILABLE': 'Aktifkan status Tersedia dulu untuk menerima order.',
    'ORDER_TAKEN': 'Order ini sudah diambil kurir lain.',
    'ORDER_NOT_OPEN': 'Order ini sudah tidak tersedia.',
    'MULTI_COURIER_UNSUPPORTED': 'Order ini butuh lebih dari satu kurir.',
    'DIFFERENT_BUILDING': 'Order aktifmu di gedung lain. Selesaikan dulu.',
    'CAPACITY_EXCEEDED': 'Kapasitas bawaanmu (maks. 6 porsi) tidak cukup.',
    'NOT_YOUR_ORDER': 'Order ini bukan tugasmu.',
    'FOOD_NOT_READY': 'Makanan belum siap di semua kios.',
    'ALREADY_PICKED_UP': 'Order sudah diambil, tidak bisa dilepas.',
    'NOT_ARRIVED': 'Tekan "Sudah sampai" dulu.',
    'WAIT_NOT_OVER': 'Tunggu pelanggan sampai timer 5 menit habis.',
    'NOTE_REQUIRED': 'Isi catatan lokasi titip dulu.',
  };
  for (final entry in known.entries) {
    if (text.contains(entry.key)) return entry.value;
  }
  return text.replaceFirst('Exception: ', '');
}

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Kembali',
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: danger ? dangerFilledStyle(pill: true) : null,
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}
