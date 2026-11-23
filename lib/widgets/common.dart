import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../domain/models.dart';

class WhitePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const WhitePanel({super.key, required this.child,
    this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: padding, child: child),
  );
}

class PriceLine extends StatelessWidget {
  final String label;
  final int amount;
  final bool emphasis;
  const PriceLine(this.label, this.amount, {super.key, this.emphasis = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Expanded(child: Text(label, style: TextStyle(
        fontWeight: emphasis ? FontWeight.w700 : FontWeight.w400,
        color: emphasis ? Brand.ink : Brand.muted,
      ))),
      Text(formatRupiah(amount), style: TextStyle(
        fontWeight: emphasis ? FontWeight.w800 : FontWeight.w600,
      )),
    ]),
  );
}

class ProductImage extends StatelessWidget {
  final String? url;
  final IconData fallback;
  final double width;
  final double height;
  const ProductImage({super.key, this.url, this.fallback = Icons.restaurant,
    this.width = 100, this.height = 90});
  @override
  Widget build(BuildContext context) {
    final u = url?.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: (u == null || u.isEmpty)
          ? Container(width: width, height: height,
              color: const Color(0xFFFFF0B8),
              child: Icon(fallback, size: 36, color: Brand.navy))
          : Image.network(u, width: width, height: height,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: width, height: height,
                color: const Color(0xFFFFF0B8),
                child: Icon(fallback, color: Brand.navy),
              )),
    );
  }
}

class ScreenError extends StatelessWidget {
  final String message;
  final VoidCallback? retry;
  const ScreenError({super.key, required this.message, this.retry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.wifi_off_rounded, color: Brand.muted, size: 36),
        const SizedBox(height: 12),
        const Text('Data belum bisa dimuat',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        if (retry != null) ...[
          const SizedBox(height: 12),
          OutlinedButton(onPressed: retry, child: const Text('Coba lagi')),
        ],
      ])),
  );
}

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
