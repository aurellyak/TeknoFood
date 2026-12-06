import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';

class CourierHeader extends StatelessWidget {
  final String? label;
  final VoidCallback? onBack;
  const CourierHeader({super.key, this.label, this.onBack});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
    child: Row(
      children: [
        if (onBack != null)
          OutlinedButton.icon(
            onPressed: onBack,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            icon: const Icon(Icons.arrow_back_ios_new, size: 16),
            label: const Text('Kembali'),
          )
        else
          Expanded(
            child: Text(
              label ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 19,
                color: Brand.navy,
              ),
            ),
          ),
      ],
    ),
  );
}

class CourierTitle extends StatelessWidget {
  final String text;
  const CourierTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
    child: Text(
      text,
      style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
    ),
  );
}

class CourierBottomBar extends StatelessWidget {
  final List<Widget> children;
  const CourierBottomBar({super.key, required this.children});
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    elevation: 8,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              children[i],
            ],
          ],
        ),
      ),
    ),
  );
}

class CapacityBar extends StatelessWidget {
  final int used;
  final int max;
  const CapacityBar({super.key, required this.used, this.max = 6});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < max; i++) ...[
        if (i > 0) const SizedBox(width: 6),
        Expanded(
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: i < used ? Brand.navy : const Color(0xFFE3E7EB),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
      ],
    ],
  );
}

String courierCountdown(Duration left) {
  final seconds = left.isNegative ? 0 : left.inSeconds;
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
}
