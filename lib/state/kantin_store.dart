import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/kantin_repository.dart';
import '../domain/kantin_models.dart';
import '../domain/models.dart';

class KantinStore extends ChangeNotifier {
  KantinStore(this.repo, this.kantin) : isOpen = kantin.isOpen {
    _signals = repo
        .orderSignals(kantin.id)
        .listen((_) => reload(), onError: (Object _) {});
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => reload());
    reload();
    reloadMenus();
  }

  final KantinRepository repo;
  final Kantin kantin;
  bool isOpen;
  List<KantinOrder> orders = const [];
  List<MenuItem> menus = const [];
  Object? error;
  bool loading = true;
  bool menusLoading = true;
  Object? menuError;

  StreamSubscription<void>? _signals;
  Timer? _timer;
  bool _running = false;
  bool _again = false;
  bool _disposed = false;

  Iterable<KantinOrder> get incoming => orders.where((o) => o.isIncoming);
  Iterable<KantinOrder> get active => orders.where((o) => o.isActive);
  Iterable<KantinOrder> get history => orders.where((o) => o.isHistory);

  KantinOrder? orderById(String id) {
    for (final o in orders) {
      if (o.id == id) return o;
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
      orders = await repo.fetchOrders(kantin.id);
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

  Future<void> reloadMenus() async {
    try {
      menus = await repo.getMenus(kantin.id);
      menuError = null;
    } catch (e) {
      menuError = e;
    } finally {
      menusLoading = false;
      _notify();
    }
  }

  Future<void> setOpen(bool open) async {
    await repo.setOpen(kantin.id, open);
    isOpen = open;
    _notify();
  }

  Future<void> changeStatus(
    KantinOrder order,
    String status, {
    String? reason,
  }) async {
    await repo.setOrderStatus(order.id, status, reason: reason);
    await reload();
  }

  Future<void> setAvailable(MenuItem menu, bool available) async {
    await repo.setAvailable(menu.id, available);
    await reloadMenus();
  }

  Future<void> deleteMenu(MenuItem menu) async {
    await repo.deleteMenu(menu.id);
    await reloadMenus();
  }

  @override
  void dispose() {
    _disposed = true;
    _signals?.cancel();
    _timer?.cancel();
    super.dispose();
  }
}
