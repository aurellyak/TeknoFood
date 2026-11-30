import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../domain/kantin_models.dart';
import '../domain/models.dart';
import '../state/kantin_store.dart';
import '../widgets/common.dart';
import '../widgets/kantin_widgets.dart';

const _categories = {
  'makanan': 'Makanan',
  'minuman': 'Minuman',
  'snack': 'Snack',
};

class KantinMenuTab extends StatelessWidget {
  final KantinStore store;
  final VoidCallback onBack;
  const KantinMenuTab({super.key, required this.store, required this.onBack});

  Future<void> _delete(BuildContext context, MenuItem menu) async {
    final yes = await confirmDialog(
      context,
      title: 'Hapus ${menu.name}?',
      message:
          'Menu akan hilang dari daftar pembeli. Pesanan yang sudah masuk tidak terpengaruh.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!yes || !context.mounted) return;
    try {
      await store.deleteMenu(menu);
      if (context.mounted) showMessage(context, 'Menu dihapus.');
    } catch (error) {
      if (context.mounted) showMessage(context, friendlyError(error));
    }
  }

  void _edit(BuildContext context, MenuItem? menu) =>
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => KantinMenuEditScreen(store: store, menu: menu),
        ),
      );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) => SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KantinHeader(onBack: onBack),
          const KantinTitle(
            'Kelola Menu',
            subtitle: 'Tambah, ubah, atau hapus menu kantinmu.',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: FilledButton.icon(
              onPressed: () => _edit(context, null),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Menu Baru'),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: store.reloadMenus,
              child: store.menusLoading
                  ? const Center(child: CircularProgressIndicator())
                  : store.menuError != null && store.menus.isEmpty
                  ? ListView(
                      children: [
                        ScreenError(
                          message: friendlyError(store.menuError!),
                          retry: store.reloadMenus,
                        ),
                      ],
                    )
                  : store.menus.isEmpty
                  ? ListView(
                      children: const [
                        EmptyNote(
                          'Belum ada menu. Tekan Tambah Menu Baru untuk mulai.',
                          icon: Icons.restaurant_menu,
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      itemCount: store.menus.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, i) =>
                          _card(context, store.menus[i]),
                    ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _card(BuildContext context, MenuItem m) => WhitePanel(
    padding: const EdgeInsets.all(14),
    child: Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProductImage(
              url: m.photoUrl,
              width: 76,
              height: 76,
              radius: 12,
              background: Brand.yellow,
              iconColor: Brand.navy,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    formatRupiah(m.price),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Brand.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    m.description.isEmpty
                        ? 'Belum ada deskripsi.'
                        : m.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Brand.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                onPressed: () => _edit(context, m),
                icon: const Icon(Icons.edit_outlined, size: 20),
                label: const Text('Ubah'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                style: dangerOutlinedStyle(height: 46).merge(
                  OutlinedButton.styleFrom(
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                onPressed: () => _delete(context, m),
                icon: const Icon(Icons.delete_outline, size: 20),
                label: const Text('Hapus'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class KantinStockTab extends StatefulWidget {
  final KantinStore store;
  final VoidCallback onBack;
  const KantinStockTab({super.key, required this.store, required this.onBack});
  @override
  State<KantinStockTab> createState() => _KantinStockTabState();
}

class _KantinStockTabState extends State<KantinStockTab> {
  final busyIds = <String>{};

  Future<void> _set(MenuItem m, bool available) async {
    if (m.isAvailable == available || busyIds.contains(m.id)) return;
    setState(() => busyIds.add(m.id));
    try {
      await widget.store.setAvailable(m, available);
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => busyIds.remove(m.id));
    }
  }

  Widget _toggle(MenuItem m) {
    Widget side(String label, bool value) {
      final on = m.isAvailable == value;
      final color = value ? Brand.navy : Brand.red;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _set(m, value),
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? color : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color, width: 1.8),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: on ? Colors.white : color,
              ),
            ),
          ),
        ),
      );
    }

    return Opacity(
      opacity: busyIds.contains(m.id) ? .5 : 1,
      child: Row(
        children: [
          side('Ada', true),
          const SizedBox(width: 10),
          side('Habis', false),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final store = widget.store;
      return SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KantinHeader(onBack: widget.onBack),
            const KantinTitle('Stok Menu'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F1F6),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Brand.navy.withValues(alpha: .25)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Brand.navy),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tandai menu yang habis supaya pembeli tidak bisa memesannya. Perubahan langsung terlihat oleh pembeli.',
                        style: TextStyle(
                          color: Brand.navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: store.reloadMenus,
                child: store.menusLoading
                    ? const Center(child: CircularProgressIndicator())
                    : store.menus.isEmpty
                    ? ListView(
                        children: const [
                          EmptyNote(
                            'Belum ada menu untuk diatur.',
                            icon: Icons.inventory_2_outlined,
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        itemCount: store.menus.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, i) {
                          final m = store.menus[i];
                          return WhitePanel(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    ProductImage(
                                      url: m.photoUrl,
                                      width: 60,
                                      height: 60,
                                      radius: 12,
                                      background: Brand.yellow,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            m.name,
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            formatRupiah(m.price),
                                            style: const TextStyle(
                                              color: Brand.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    KantinPill(
                                      m.isAvailable ? 'Terlihat' : 'HABIS',
                                      color: m.isAvailable
                                          ? Brand.navy
                                          : Brand.red,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _toggle(m),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _OptionDraft {
  final name = TextEditingController();
  final price = TextEditingController();
  void dispose() {
    name.dispose();
    price.dispose();
  }
}

class _GroupDraft {
  final name = TextEditingController();
  bool required = false;
  int max = 1;
  final options = <_OptionDraft>[];
  void dispose() {
    name.dispose();
    for (final o in options) {
      o.dispose();
    }
  }
}

class KantinMenuEditScreen extends StatefulWidget {
  final KantinStore store;
  final MenuItem? menu;
  const KantinMenuEditScreen({super.key, required this.store, this.menu});
  @override
  State<KantinMenuEditScreen> createState() => _KantinMenuEditScreenState();
}

class _KantinMenuEditScreenState extends State<KantinMenuEditScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final price = TextEditingController();
  final description = TextEditingController();
  final groups = <_GroupDraft>[];
  String category = 'makanan';
  Uint8List? pickedBytes;
  String pickedExtension = 'jpg';
  bool loadingGroups = false;
  bool busy = false;

  bool get isEdit => widget.menu != null;

  @override
  void initState() {
    super.initState();
    final m = widget.menu;
    if (m == null) return;
    name.text = m.name;
    price.text = m.price.toString();
    description.text = m.description;
    category = _categories.containsKey(m.category) ? m.category : 'makanan';
    loadingGroups = true;
    widget.store.repo
        .getOptionGroups(m.id)
        .then((loaded) {
          if (!mounted) return;
          setState(() {
            for (final g in loaded) {
              final draft = _GroupDraft()
                ..name.text = g.name
                ..required = g.minSelect > 0
                ..max = g.maxSelect;
              for (final o in g.options) {
                draft.options.add(
                  _OptionDraft()
                    ..name.text = o.name
                    ..price.text = o.extraPrice == 0
                        ? ''
                        : o.extraPrice.toString(),
                );
              }
              groups.add(draft);
            }
            loadingGroups = false;
          });
        })
        .catchError((Object error) {
          if (!mounted) return;
          setState(() => loadingGroups = false);
          showMessage(
            context,
            'Opsi menu gagal dimuat: ${friendlyError(error)}',
          );
        });
  }

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    description.dispose();
    for (final g in groups) {
      g.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final dot = file.name.lastIndexOf('.');
      if (!mounted) return;
      setState(() {
        pickedBytes = bytes;
        pickedExtension = dot < 0
            ? 'jpg'
            : file.name.substring(dot + 1).toLowerCase();
      });
    } catch (error) {
      if (mounted) {
        showMessage(context, 'Foto gagal dipilih: ${friendlyError(error)}');
      }
    }
  }

  List<GroupInput>? _collectGroups() {
    final result = <GroupInput>[];
    for (final g in groups) {
      final groupName = g.name.text.trim();
      if (groupName.isEmpty) {
        showMessage(context, 'Nama grup opsi wajib diisi.');
        return null;
      }
      if (g.options.isEmpty) {
        showMessage(context, 'Grup "$groupName" belum punya pilihan.');
        return null;
      }
      final options = <OptionInput>[];
      for (final o in g.options) {
        final optionName = o.name.text.trim();
        final extra = o.price.text.trim().isEmpty
            ? 0
            : int.tryParse(o.price.text.replaceAll('.', '').trim());
        if (optionName.isEmpty || extra == null || extra < 0) {
          showMessage(
            context,
            'Periksa nama dan harga tambahan di grup "$groupName".',
          );
          return null;
        }
        options.add(OptionInput(optionName, extra));
      }
      final max = g.max.clamp(1, options.length).toInt();
      result.add(GroupInput(groupName, g.required ? 1 : 0, max, options));
    }
    return result;
  }

  Future<void> _save() async {
    if (!form.currentState!.validate()) return;
    if (loadingGroups) {
      showMessage(context, 'Tunggu, opsi menu masih dimuat.');
      return;
    }
    final collected = _collectGroups();
    if (collected == null) return;
    setState(() => busy = true);
    try {
      var photoUrl = widget.menu?.photoUrl;
      final bytes = pickedBytes;
      if (bytes != null) {
        photoUrl = await widget.store.repo.uploadMenuPhoto(
          widget.store.kantin.id,
          bytes,
          pickedExtension,
        );
      }
      await widget.store.repo.saveMenu(
        id: widget.menu?.id,
        kantinId: widget.store.kantin.id,
        name: name.text.trim(),
        description: description.text.trim(),
        price: int.parse(price.text.replaceAll('.', '').trim()),
        category: category,
        photoUrl: photoUrl,
        groups: collected,
      );
      await widget.store.reloadMenus();
      if (mounted) {
        showMessage(context, isEdit ? 'Menu diperbarui.' : 'Menu ditambahkan.');
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) {
        setState(() => busy = false);
        showMessage(context, friendlyError(error));
      }
    }
  }

  Future<void> _delete() async {
    final menu = widget.menu;
    if (menu == null) return;
    final yes = await confirmDialog(
      context,
      title: 'Hapus ${menu.name}?',
      message: 'Menu akan hilang dari daftar pembeli.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!yes || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.store.deleteMenu(menu);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() => busy = false);
        showMessage(context, friendlyError(error));
      }
    }
  }

  Widget _photo() {
    final existing = widget.menu?.photoUrl;
    final Widget content = pickedBytes != null
        ? Image.memory(
            pickedBytes!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: 170,
          )
        : (existing != null && existing.isNotEmpty)
        ? ProductImage(
            url: existing,
            width: double.infinity,
            height: 170,
            radius: 0,
            background: Brand.yellow,
          )
        : Container(
            height: 170,
            color: Brand.yellow,
            alignment: Alignment.center,
            child: Text(
              name.text.trim().isEmpty
                  ? 'Foto menu'
                  : 'Foto ${name.text.trim()}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: Brand.navy,
              ),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(borderRadius: BorderRadius.circular(16), child: content),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 48),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          onPressed: busy ? null : _pickPhoto,
          icon: const Icon(Icons.photo_camera_outlined),
          label: const Text('Ganti Foto'),
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 16),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
    ),
  );

  Widget _groupCard(int index) {
    final g = groups[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Brand.line, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: g.name,
            decoration: const InputDecoration(
              hintText: 'Nama grup, mis. Level pedas',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text(
              'Wajib dipilih',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            value: g.required,
            onChanged: (v) => setState(() => g.required = v),
          ),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Maksimal dipilih',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                onPressed: g.max > 1 ? () => setState(() => g.max--) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '${g.max}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              IconButton(
                onPressed: g.max < 10 ? () => setState(() => g.max++) : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          for (var i = 0; i < g.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: g.options[i].name,
                      decoration: const InputDecoration(
                        hintText: 'Nama pilihan',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 108,
                    child: TextField(
                      controller: g.options[i].price,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: '0',
                        prefixText: '+',
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () =>
                        setState(() => g.options.removeAt(i).dispose()),
                    icon: const Icon(Icons.close, color: Brand.red),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => setState(() => g.options.add(_OptionDraft())),
                icon: const Icon(Icons.add),
                label: const Text('Tambah pilihan'),
              ),
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Brand.red),
                onPressed: () =>
                    setState(() => groups.removeAt(index).dispose()),
                child: const Text('Hapus grup'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KantinHeader(onBack: () => Navigator.pop(context)),
          Expanded(
            child: Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: [
                  Text(
                    isEdit ? 'Ubah Menu' : 'Tambah Menu',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Brand.navy,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _photo(),
                  _label('Nama menu'),
                  TextFormField(
                    controller: name,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Soto Ayam',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Nama menu wajib diisi'
                        : null,
                  ),
                  _label('Harga (Rupiah)'),
                  TextFormField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: 18000',
                      prefixText: 'Rp ',
                    ),
                    validator: (v) {
                      final value = int.tryParse(
                        (v ?? '').replaceAll('.', '').trim(),
                      );
                      return value == null || value < 0
                          ? 'Masukkan harga yang valid'
                          : null;
                    },
                  ),
                  _label('Kategori'),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    items: [
                      for (final e in _categories.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) => setState(() => category = v ?? category),
                  ),
                  _label('Cerita singkat menu'),
                  TextFormField(
                    controller: description,
                    maxLines: 3,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      hintText:
                          'Contoh: Soto ayam kuah bening, nasi, dan telur',
                    ),
                  ),
                  _label('Opsi pilihan'),
                  const Text(
                    'Misalnya level pedas atau topping. Bisa dikosongkan.',
                    style: TextStyle(color: Brand.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  if (loadingGroups)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  for (var i = 0; i < groups.length; i++) _groupCard(i),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 50),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    onPressed: busy
                        ? null
                        : () => setState(
                            () => groups.add(
                              _GroupDraft()..options.add(_OptionDraft()),
                            ),
                          ),
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Grup Opsi'),
                  ),
                ],
              ),
            ),
          ),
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
            child: Row(
              children: [
                if (isEdit) ...[
                  Expanded(
                    child: OutlinedButton(
                      style: dangerOutlinedStyle(height: 58).merge(
                        OutlinedButton.styleFrom(
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      onPressed: busy ? null : _delete,
                      child: const Text('Hapus'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: busy ? null : _save,
                    child: Text(busy ? 'Menyimpan...' : 'Simpan'),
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
