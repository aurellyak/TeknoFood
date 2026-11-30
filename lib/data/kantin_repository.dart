import 'dart:async';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/kantin_models.dart';
import '../domain/models.dart';

class KantinRepository {
  final SupabaseClient db = Supabase.instance.client;
  String get uid => db.auth.currentUser!.id;

  Future<Kantin?> getMyKantin() async {
    final row = await db
        .from('kantins')
        .select('id, building_id, name, description, photo_url, is_open')
        .eq('owner_id', uid)
        .maybeSingle();
    return row == null ? null : Kantin.fromJson(row);
  }

  Future<void> setOpen(String kantinId, bool open) async {
    await db.from('kantins').update({'is_open': open}).eq('id', kantinId);
  }

  Stream<void> orderSignals(String kantinId) {
    final controller = StreamController<void>();
    final subscriptions = <StreamSubscription<dynamic>>[];
    controller.onListen = () {
      void ping(Object? _) {
        if (!controller.isClosed) controller.add(null);
      }

      subscriptions.add(
        db
            .from('order_kantins')
            .stream(primaryKey: ['id'])
            .eq('kantin_id', kantinId)
            .listen(ping, onError: (Object _) {}),
      );
      subscriptions.add(
        db
            .from('orders')
            .stream(primaryKey: ['id'])
            .listen(ping, onError: (Object _) {}),
      );
    };
    controller.onCancel = () async {
      for (final s in subscriptions) {
        await s.cancel();
      }
    };
    return controller.stream;
  }

  Future<List<KantinOrder>> fetchOrders(String kantinId, {int days = 8}) async {
    final since = DateTime.now()
        .subtract(Duration(days: days))
        .toUtc()
        .toIso8601String();
    final rows = await db
        .from('order_kantins')
        .select(
          'id, order_id, status, subtotal, reject_reason, created_at, '
          'orders!inner(order_code, status, note, customer_name, completed_at), '
          'order_items(name, quantity, options, note)',
        )
        .eq('kantin_id', kantinId)
        .gte('created_at', since)
        .order('created_at', ascending: false);
    final orderIds = rows.map((r) => asText(r['order_id'])).toSet().toList();
    final siblings = <String, List<SiblingKantin>>{};
    if (orderIds.isNotEmpty) {
      final others = await db
          .from('order_kantins')
          .select('order_id, status, kantins(name)')
          .inFilter('order_id', orderIds)
          .neq('kantin_id', kantinId);
      for (final o in others) {
        siblings
            .putIfAbsent(asText(o['order_id']), () => [])
            .add(
              SiblingKantin(
                asText((o['kantins'] as Map?)?['name']).isEmpty
                    ? 'Kantin lain'
                    : asText((o['kantins'] as Map)['name']),
                asText(o['status']),
              ),
            );
      }
    }
    return rows
        .map(
          (r) => KantinOrder.fromJson(
            r,
            siblings[asText(r['order_id'])] ?? const [],
          ),
        )
        .toList();
  }

  Future<void> setOrderStatus(
    String orderKantinId,
    String status, {
    String? reason,
  }) async {
    await db.rpc(
      'kantin_set_order_status',
      params: {
        'p_order_kantin': orderKantinId,
        'p_status': status,
        'p_reason': reason,
      },
    );
  }

  Future<List<MenuItem>> getMenus(String kantinId) async {
    final rows = await db
        .from('menu_items')
        .select(
          'id, kantin_id, name, description, price, photo_url, category, is_available',
        )
        .eq('kantin_id', kantinId)
        .order('name');
    return rows.map((j) => MenuItem.fromJson(j)).toList();
  }

  Future<List<MenuOptionGroup>> getOptionGroups(String menuItemId) async {
    final groups = await db
        .from('menu_option_groups')
        .select('id, name, min_select, max_select')
        .eq('menu_item_id', menuItemId)
        .order('sort_order');
    if (groups.isEmpty) return [];
    final ids = groups.map((g) => asText(g['id'])).toList();
    final options = await db
        .from('menu_options')
        .select('id, group_id, name, extra_price')
        .inFilter('group_id', ids)
        .order('sort_order');
    return groups
        .map(
          (g) => MenuOptionGroup(
            g,
            options
                .where((o) => o['group_id'] == g['id'])
                .map((o) => MenuOption.fromJson(o))
                .toList(),
          ),
        )
        .toList();
  }

  Future<void> saveMenu({
    String? id,
    required String kantinId,
    required String name,
    required String description,
    required int price,
    required String category,
    String? photoUrl,
    List<GroupInput>? groups,
  }) async {
    final data = {
      'kantin_id': kantinId,
      'name': name,
      'description': description.isEmpty ? null : description,
      'price': price,
      'category': category,
      'photo_url': photoUrl,
    };
    final String menuId;
    if (id == null) {
      final row = await db
          .from('menu_items')
          .insert(data)
          .select('id')
          .single();
      menuId = asText(row['id']);
    } else {
      await db.from('menu_items').update(data).eq('id', id);
      menuId = id;
    }
    if (groups == null) return;
    await db.from('menu_option_groups').delete().eq('menu_item_id', menuId);
    for (var i = 0; i < groups.length; i++) {
      final g = groups[i];
      final row = await db
          .from('menu_option_groups')
          .insert({
            'menu_item_id': menuId,
            'name': g.name,
            'min_select': g.minSelect,
            'max_select': g.maxSelect,
            'sort_order': i,
          })
          .select('id')
          .single();
      if (g.options.isEmpty) continue;
      await db.from('menu_options').insert([
        for (var k = 0; k < g.options.length; k++)
          {
            'group_id': asText(row['id']),
            'name': g.options[k].name,
            'extra_price': g.options[k].extraPrice,
            'sort_order': k,
          },
      ]);
    }
  }

  Future<void> setAvailable(String menuId, bool available) async {
    await db
        .from('menu_items')
        .update({'is_available': available})
        .eq('id', menuId);
  }

  Future<void> deleteMenu(String menuId) async {
    await db.from('menu_items').delete().eq('id', menuId);
  }

  Future<String> uploadMenuPhoto(
    String kantinId,
    Uint8List bytes,
    String extension,
  ) async {
    final ext = extension.toLowerCase();
    final type = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    final path =
        '$kantinId/${DateTime.now().millisecondsSinceEpoch}.${ext == 'jpg' ? 'jpeg' : ext}';
    final bucket = db.storage.from('menu-photos');
    await bucket.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: type),
    );
    return bucket.getPublicUrl(path);
  }
}
