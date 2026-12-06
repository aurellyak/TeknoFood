import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/courier_store.dart';
import '../widgets/common.dart';
import '../widgets/courier_widgets.dart';

class CourierAccountTab extends StatelessWidget {
  final CourierStore store;
  const CourierAccountTab({super.key, required this.store});

  Widget _stat(String label, String value, String sub) => Expanded(
    child: WhitePanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Brand.muted)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          Text(sub, style: const TextStyle(color: Brand.muted, fontSize: 13)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    child: AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final d = store.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        final recent = d.history.take(8).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CourierHeader(label: 'Akun kurir'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  const Text(
                    'Profil dan Pendapatan',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  WhitePanel(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Brand.navy,
                          child: Text(
                            d.name.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            d.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Brand.navy,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total pendapatan',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                        Text(
                          formatRupiah(d.totalEarning),
                          style: const TextStyle(
                            color: Brand.yellow,
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  IntrinsicHeight(child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _stat('Hari ini', formatRupiah(d.todayEarning), '${d.todayCount} antaran'),
                      const SizedBox(width: 12),
                      _stat('7 hari terakhir', formatRupiah(d.weekEarning), '${d.weekCount} antaran'),
                    ],
                  )),
                  const SizedBox(height: 14),
                  WhitePanel(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Rincian per antaran',
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        if (recent.isEmpty)
                          const Text(
                            'Belum ada antaran selesai.',
                            style: TextStyle(color: Brand.muted),
                          ),
                        for (final h in recent)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${h.code} · ${h.building}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        'Ongkir ${formatRupiah(h.deliveryFee)} + biaya lantai ${formatRupiah(h.floorFee)}',
                                        style: const TextStyle(color: Brand.muted, fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  formatRupiah(h.earning),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  OutlinedButton(
                    onPressed: () => Supabase.instance.client.auth.signOut(),
                    style: dangerOutlinedStyle(),
                    child: const Text('Keluar'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}
