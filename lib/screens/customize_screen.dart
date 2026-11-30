import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/cart.dart';
import '../widgets/common.dart';

class CustomizeScreen extends StatefulWidget {
  final MenuItem menu;
  final String buildingId;
  final List<MenuOptionGroup> groups;
  const CustomizeScreen({
    super.key,
    required this.menu,
    required this.buildingId,
    required this.groups,
  });
  @override
  State<CustomizeScreen> createState() => _CustomizeScreenState();
}

class _CustomizeScreenState extends State<CustomizeScreen> {
  final note = TextEditingController();
  final selected = <String>{};
  int count = 1;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  int get unitPrice {
    var total = widget.menu.price;
    for (final group in widget.groups) {
      for (final option in group.options) {
        if (selected.contains(option.id)) total += option.extraPrice;
      }
    }
    return total;
  }

  void _toggle(MenuOptionGroup group, MenuOption option) => setState(() {
    if (selected.contains(option.id)) {
      selected.remove(option.id);
      return;
    }
    final chosen = group.options.where((o) => selected.contains(o.id)).toList();
    if (chosen.length >= group.maxSelect) {
      if (group.maxSelect != 1) return;
      for (final previous in chosen) {
        selected.remove(previous.id);
      }
    }
    selected.add(option.id);
  });

  void _save() {
    final options = <MenuOption>[];
    for (final group in widget.groups) {
      final chosen = group.options
          .where((o) => selected.contains(o.id))
          .toList();
      if (chosen.length < group.minSelect || chosen.length > group.maxSelect) {
        showMessage(
          context,
          'Opsi ${group.name}: pilih ${group.minSelect == group.maxSelect ? '${group.minSelect}' : '${group.minSelect}-${group.maxSelect}'}.',
        );
        return;
      }
      options.addAll(chosen);
    }
    Navigator.pop(
      context,
      CartLine(
        menu: widget.menu,
        buildingId: widget.buildingId,
        quantity: count,
        note: note.text.trim(),
        options: options,
      ),
    );
  }

  Widget _groupHeader(MenuOptionGroup g) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          g.name,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        g.minSelect > 0
            ? Text(
                'Harus dipilih | Pilih ${g.minSelect == g.maxSelect ? '${g.minSelect}' : '${g.minSelect}-${g.maxSelect}'}',
                style: const TextStyle(
                  color: Brand.blue,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              )
            : Text(
                'Opsional | pilih maks. ${g.maxSelect}',
                style: const TextStyle(color: Brand.muted, fontSize: 12),
              ),
      ],
    ),
  );

  Widget _option(MenuOptionGroup g, MenuOption o) {
    final on = selected.contains(o.id);
    final radio = g.maxSelect == 1;
    return InkWell(
      onTap: () => _toggle(g, o),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Brand.line)),
        ),
        child: Row(
          children: [
            Expanded(child: Text(o.name, style: const TextStyle(fontSize: 15))),
            Text(
              o.extraPrice == 0 ? 'Gratis' : '+${formatNumber(o.extraPrice)}',
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(width: 10),
            Icon(
              on
                  ? (radio ? Icons.radio_button_checked : Icons.check_circle)
                  : (radio
                        ? Icons.radio_button_unchecked
                        : Icons.circle_outlined),
              color: on ? Brand.blue : Brand.muted,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      backgroundColor: Colors.white,
      title: const Text(
        'Custom Pembelian',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
    ),
    body: Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              ProductImage(
                url: widget.menu.photoUrl,
                width: 76,
                height: 70,
                radius: 10,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      widget.menu.name,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      formatRupiah(widget.menu.price),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              for (final g in widget.groups) ...[
                _groupHeader(g),
                for (final o in g.options) _option(g, o),
                const SizedBox(height: 8),
              ],
              Container(height: 8, color: Brand.canvas),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Catatan',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'Opsional',
                      style: TextStyle(color: Brand.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: note,
                      maxLength: 200,
                      maxLines: 2,
                      minLines: 1,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(
                          Icons.notes_rounded,
                          color: Brand.muted,
                        ),
                        hintText: 'Masukkan permintaan khusus di sini',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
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
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Jumlah Pembelian',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: count > 1
                          ? () => setState(() => count--)
                          : null,
                      icon: const Icon(
                        Icons.remove_circle_outline,
                        color: Brand.blue,
                      ),
                    ),
                    SizedBox(
                      width: 24,
                      child: Text(
                        '$count',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: count < 99
                          ? () => setState(() => count++)
                          : null,
                      icon: const Icon(
                        Icons.add_circle_outline,
                        color: Brand.blue,
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _save,
                    child: Text(
                      'Tambah Pembelian - ${formatNumber(unitPrice * count)}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
