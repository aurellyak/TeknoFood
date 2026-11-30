import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import 'common.dart';

Future<bool> showTopUpSheet(
  BuildContext context,
  CustomerRepository repo,
) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => _TopUpSheet(repo: repo),
  );
  return result == true;
}

class _TopUpSheet extends StatefulWidget {
  final CustomerRepository repo;
  const _TopUpSheet({required this.repo});
  @override
  State<_TopUpSheet> createState() => _TopUpSheetState();
}

class _TopUpSheetState extends State<_TopUpSheet> {
  static const presets = [10000, 20000, 50000, 100000, 200000];
  final custom = TextEditingController();
  int? selected = 50000;
  bool busy = false;

  @override
  void dispose() {
    custom.dispose();
    super.dispose();
  }

  int? get amount {
    final typed = int.tryParse(custom.text.replaceAll('.', '').trim());
    return custom.text.trim().isNotEmpty ? typed : selected;
  }

  Future<void> _submit() async {
    final value = amount;
    if (value == null || value < 1000 || value > 5000000) {
      showMessage(context, 'Nominal harus antara Rp 1.000 dan Rp 5.000.000.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.repo.topUp(value);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() => busy = false);
        showMessage(context, friendlyError(error));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      MediaQuery.of(context).viewInsets.bottom + 20,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Top Up Saldo',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Simulasi prototipe: saldo langsung bertambah tanpa pembayaran nyata.',
          style: TextStyle(color: Brand.muted, fontSize: 13),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in presets)
              ChoiceChip(
                label: Text(formatRupiah(p)),
                selected: custom.text.trim().isEmpty && selected == p,
                onSelected: busy
                    ? null
                    : (_) => setState(() {
                        selected = p;
                        custom.clear();
                      }),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: custom.text.trim().isEmpty && selected == p
                      ? Colors.white
                      : Brand.ink,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: custom,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Atau ketik nominal lain',
            prefixText: 'Rp ',
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: busy ? null : _submit,
          child: Text(
            busy
                ? 'Memproses...'
                : 'Top Up ${amount == null ? '' : formatRupiah(amount!)}'
                      .trim(),
          ),
        ),
      ],
    ),
  );
}
