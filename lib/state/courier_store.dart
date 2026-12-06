import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/courier_repository.dart';
import '../domain/courier_models.dart';

class CourierStore extends ChangeNotifier {
  CourierStore(this.repo) {
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => reload());
    reload();
  }

  final CourierRepository repo;
  CourierDashboard? data;
  Object? error;
  bool loading = true;

  Timer? _timer;
  bool _running = false;
  bool _again = false;
  bool _disposed = false;

  CourierOrder? activeById(String id) {
    for (final o in data?.active ?? const <CourierOrder>[]) {
      if (o.orderId == id) return o;
    }
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> reload() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      data = await repo.dashboard();
      error = null;
    } catch (e) {
      error = e;
    } finally {
      _running = false;
      loading = false;
      _notify();
    }
    if (_again && !_disposed) {
      _again = false;
      await reload();
    }
  }

  Future<void> _then(Future<void> action) async {
    await action;
    await reload();
  }

  Future<void> acceptSop() => _then(repo.acceptSop());
  Future<void> setAvailable(bool value) => _then(repo.setAvailable(value));
  Future<void> acceptOrder(String id) => _then(repo.acceptOrder(id));
  Future<void> releaseOrder(String id) => _then(repo.releaseOrder(id));
  Future<void> arrive(String id) => _then(repo.arrive(id));

  Future<void> confirmPickup(Iterable<String> orderIds) async {
    for (final id in orderIds) {
      await repo.confirmPickup(id);
    }
    await reload();
  }

  Future<void> handover(String id, {bool left = false, String? note}) =>
      _then(repo.handover(id, left: left, note: note));

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
