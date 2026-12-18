import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/courier_models.dart';

class CourierRepository {
  SupabaseClient get db => Supabase.instance.client;

  Future<CourierDashboard> dashboard() async {
    final result = await db.rpc('courier_dashboard');
    return CourierDashboard.fromJson(Map<String, dynamic>.from(result as Map));
  }

  Future<void> acceptSop() => db.rpc('courier_accept_sop');

  Future<void> setAvailable(bool value) =>
      db.rpc('courier_set_available', params: {'p_available': value});

  Future<void> acceptOrder(String orderId) =>
      db.rpc('courier_accept_order', params: {'p_order': orderId});

  Future<void> releaseOrder(String orderId) =>
      db.rpc('courier_release_order', params: {'p_order': orderId});

  Future<void> confirmPickup(List<String> orderIds) =>
      db.rpc('courier_confirm_pickup', params: {'p_orders': orderIds});

  Future<void> arrive(String orderId) =>
      db.rpc('courier_arrive', params: {'p_order': orderId});

  Future<void> handover(
    String orderId, {
    bool left = false,
    String? note,
  }) => db.rpc(
    'courier_handover',
    params: {'p_order': orderId, 'p_left': left, 'p_note': note},
  );
}