import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';

class KantinHeader extends StatelessWidget {
  final VoidCallback? onBack;
  final String? leading;
  const KantinHeader({super.key, this.onBack, this.leading});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
    child: Row(
      children: [
        if (onBack != null)
          TextButton.icon(
            onPressed: onBack,
            style: TextButton.styleFrom(
              foregroundColor: Brand.navy,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            label: const Text(
              'Kembali',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          )
        else
          Expanded(
            child: Text(
              leading ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 19,
                color: Brand.navy,
              ),
            ),
          ),
        if (onBack != null) const Spacer(),
        FilledButton.icon(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const KantinHelpScreen())),
          style: FilledButton.styleFrom(
            backgroundColor: Brand.yellow,
            foregroundColor: Brand.navy,
            minimumSize: const Size(0, 42),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          icon: const Icon(Icons.help_outline, size: 20),
          label: const Text('Bantuan'),
        ),
      ],
    ),
  );
}

class KantinTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  const KantinTitle(this.title, {super.key, this.subtitle});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: Brand.navy,
          ),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subtitle!,
              style: const TextStyle(fontSize: 15, color: Brand.muted),
            ),
          ),
      ],
    ),
  );
}

class KantinChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const KantinChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(24),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? Brand.navy : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: selected ? Brand.navy : Brand.line,
          width: 1.5,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 15,
          color: selected ? Colors.white : Brand.ink,
        ),
      ),
    ),
  );
}

class KantinPill extends StatelessWidget {
  final String text;
  final Color color;
  final Color foreground;
  const KantinPill(
    this.text, {
    super.key,
    required this.color,
    this.foreground = Colors.white,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: foreground,
        fontWeight: FontWeight.w800,
        fontSize: 13,
      ),
    ),
  );
}

class KantinHelpScreen extends StatelessWidget {
  const KantinHelpScreen({super.key});

  static const steps = [
    (
      'Pesanan baru masuk',
      'Buka tab Pesanan. Pesanan baru tampil dengan tanda merah. Jawab sebelum waktu konfirmasi habis.',
    ),
    (
      'Terima atau tolak',
      'Tekan Terima kalau sanggup menyiapkan. Kalau menolak, pilih alasannya supaya pembeli tahu.',
    ),
    (
      'Siapkan lalu tandai siap',
      'Tekan Mulai Disiapkan, lalu Pesanan Siap Diambil saat makanan selesai. Kurir akan mengambilnya.',
    ),
    (
      'Atur menu dan stok',
      'Di tab Menu kamu bisa tambah, ubah, atau hapus menu. Di tab Stok, tandai menu yang habis.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(foregroundColor: Brand.navy),
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                label: const Text(
                  'Kembali',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                ),
              ),
            ),
          ),
          const KantinTitle(
            'Cara Memakai Aplikasi',
            subtitle: 'Empat langkah dari pesanan masuk sampai selesai.',
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemCount: steps.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: Brand.navy,
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              steps[i].$1,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              steps[i].$2,
                              style: const TextStyle(
                                color: Brand.muted,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}