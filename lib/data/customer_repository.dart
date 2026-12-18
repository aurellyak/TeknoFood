import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/models.dart';
import '../state/cart.dart';

class CustomerRepository {
  final SupabaseClient db = Supabase.instance.client;
  String get uid => db.auth.currentUser!.id;

  Future<Map<String, dynamic>> getProfile() async =>
      await db.from('profiles').select('username, role').eq('id', uid).single();

  Future<WalletInfo> getWallet() async => WalletInfo.fromJson(
    await db
        .from('wallets')
        .select('balance, held')
        .eq('user_id', uid)
        .single(),
  );

  Future<List<Building>> getBuildings() async {
    final rows = await db
        .from('buildings')
        .select('id, name, max_floor, has_lift')
        .order('name');
    return rows.map((j) => Building.fromJson(j)).toList();
  }

  Future<List<Kantin>> getKantins() async {
    final rows = await db
        .from('kantin_cards')
        .select(
          'id, building_id, name, description, photo_url, is_open, min_price, max_price',
        )
        .order('name');
    return rows.map((j) => Kantin.fromJson(j)).toList();
  }

  Future<Map<String, Set<String>>> getKantinCategories() async {
    final rows = await db.from('menu_items').select('kantin_id, category');
    final result = <String, Set<String>>{};
    for (final row in rows) {
      final id = row['kantin_id'] as String;
      result.putIfAbsent(id, () => <String>{}).add(row['category'] as String);
    }
    return result;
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
    final ids = groups.map((g) => g['id'] as String).toList();
    final options = await db
        .from('menu_options')
        .select('id, group_id, name, extra_price')
        .inFilter('group_id', ids)
        .eq('is_available', true)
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

  Future<FeeQuote> getQuote({
    required int portions,
    required String buildingId,
    required int floor,
    required int food,
  }) async {
    final result = await db.rpc(
      'calc_fees',
      params: {
        'p_portions': portions,
        'p_building': buildingId,
        'p_floor': floor,
        'p_food': food,
      },
    );
    if (result is! List || result.isEmpty) {
      throw StateError('Perhitungan biaya tidak tersedia untuk gedung ini.');
    }
    return FeeQuote.fromJson(Map<String, dynamic>.from(result.first as Map));
  }

  Future<String> createOrder({
    required Building destination,
    required int floor,
    required String room,
    required String instruction,
    required String note,
    required List<CartLine> lines,
  }) async {
    final result = await db.rpc(
      'create_order',
      params: {
        'p_building': destination.id,
        'p_floor': floor,
        'p_room': room,
        'p_instruction': instruction,
        'p_note': note,
        'p_items': lines.map((l) => l.toRpcItem()).toList(),
      },
    );
    return result as String;
  }

  Stream<List<Map<String, dynamic>>> watchOrder(String orderId) =>
      db.from('orders').stream(primaryKey: ['id']).eq('id', orderId);

  Stream<List<Map<String, dynamic>>> watchOrderKantins(String orderId) => db
      .from('order_kantins')
      .stream(primaryKey: ['id'])
      .eq('order_id', orderId);

  Stream<List<Map<String, dynamic>>> watchDeliveries(String orderId) =>
      db.from('deliveries').stream(primaryKey: ['id']).eq('order_id', orderId);

  Future<Map<String, String>> namesForOrder(String orderId) async {
    final parts = await db
        .from('order_kantins')
        .select('kantin_id')
        .eq('order_id', orderId);
    final ids = parts.map((p) => p['kantin_id'] as String).toSet().toList();
    if (ids.isEmpty) return {};
    final kantins = await db
        .from('kantins')
        .select('id, name')
        .inFilter('id', ids);
    return {for (final k in kantins) k['id'] as String: k['name'] as String};
  }

  Stream<List<Map<String, dynamic>>> watchMyOrders() => db
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('customer_id', uid)
      .order('created_at', ascending: false);

  Future<List<OrderSummary>> getMyOrders() async {
    final rows = await db
        .from('orders')
        .select(
          'id, order_code, status, total, floor, total_portions, created_at, cancel_reason, '
          'buildings(name), order_items(name, quantity), order_kantins(kantins(name))',
        )
        .eq('customer_id', uid)
        .order('created_at', ascending: false);
    return rows.map((j) => OrderSummary.fromJson(j)).toList();
  }

  Stream<List<OrderSummary>> watchMyOrderSummaries() async* {
    await for (final _ in watchMyOrders()) {
      yield await getMyOrders();
    }
  }

  Future<List<OrderLineInfo>> itemsForOrder(String orderId) async {
    final rows = await db
        .from('order_items')
        .select('order_kantin_id, name, quantity, line_total, note, options')
        .eq('order_id', orderId)
        .order('name');
    return rows.map((j) => OrderLineInfo.fromJson(j)).toList();
  }

  Future<void> confirmDelivery(String orderId) async {
    await db.rpc('customer_confirm_delivery', params: {'p_order': orderId});
  }

  Future<void> topUp(int amount) async {
    await db.rpc('topup_wallet', params: {'p_amount': amount});
  }

  Stream<List<AppNotification>> watchNotifications() => db
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', uid)
      .order('created_at', ascending: false)
      .limit(50)
      .map((rows) => rows.map((j) => AppNotification.fromJson(j)).toList());

  Future<void> markNotificationsRead() async {
    await db
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', uid)
        .eq('is_read', false);
  }

  Future<void> cancelOrder(String orderId) async {
    await db.rpc('cancel_order', params: {'p_order': orderId});
  }

  Future<void> decidePartial(String orderId, bool proceed) async {
    await db.rpc(
      'customer_decide_order',
      params: {'p_order': orderId, 'p_continue': proceed},
    );
  }
}