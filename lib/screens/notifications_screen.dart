import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/customer_repository.dart';
import '../domain/models.dart';
import '../widgets/common.dart';
import 'tracking_screen.dart';

class NotificationsScreen extends StatefulWidget {
  final Stream<List<AppNotification>> stream;
  final bool active;
  const NotificationsScreen({
    super.key,
    required this.stream,
    required this.active,
  });
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final repo = CustomerRepository();

  @override
  void didUpdateWidget(covariant NotificationsScreen old) {
    super.didUpdateWidget(old);
    if (old.active && !widget.active) {
      repo.markNotificationsRead().catchError((_) {});
    }
  }

  (IconData, Color) _style(AppNotification n) {
    final t = n.title.toLowerCase();
    if (t.contains('batal') || t.contains('menolak')) {
      return (Icons.error_outline, Brand.red);
    }
    if (t.contains('selesai')) return (Icons.check_circle_outline, Brand.navy);
    if (t.contains('diantar')) return (Icons.delivery_dining, Brand.purple);
    if (t.contains('disiapkan') || t.contains('dimasak')) {
      return (Icons.soup_kitchen_outlined, Brand.orange);
    }
    return (Icons.notifications_none_rounded, Brand.blue);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notifikasi')),
    body: StreamBuilder<List<AppNotification>>(
      stream: widget.stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return ScreenError(message: '${snapshot.error}');
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        if (items.isEmpty) {
          return const EmptyNote(
            'Belum ada notifikasi. Perubahan status pesananmu akan muncul di sini.',
            icon: Icons.notifications_none_rounded,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final n = items[i];
            final (icon, color) = _style(n);
            return WhitePanel(
              onTap: n.orderId == null
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TrackingScreen(orderId: n.orderId!),
                      ),
                    ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: color.withValues(alpha: .12),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                n.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            if (!n.isRead)
                              const CircleAvatar(
                                radius: 4,
                                backgroundColor: Brand.red,
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          n.body,
                          style: const TextStyle(
                            color: Brand.muted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatStamp(n.createdAt),
                          style: const TextStyle(
                            color: Brand.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}