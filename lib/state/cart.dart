import 'package:flutter/foundation.dart';
import '../domain/models.dart';

class CartLine {
  final MenuItem menu;
  final String buildingId;
  final int quantity;
  final String note;
  final List<MenuOption> options;
  CartLine({
    required this.menu,
    required this.buildingId,
    required this.quantity,
    required this.note,
    required this.options,
  });

  int get unitPrice =>
      menu.price + options.fold<int>(0, (sum, o) => sum + o.extraPrice);
  int get lineTotal => unitPrice * quantity;
  Map<String, dynamic> toRpcItem() => {
    'menu_item_id': menu.id,
    'quantity': quantity,
    'note': note,
    'option_ids': options.map((o) => o.id).toList(),
  };
}

class Cart extends ChangeNotifier {
  final List<CartLine> _lines = [];
  List<CartLine> get lines => List.unmodifiable(_lines);
  bool get isEmpty => _lines.isEmpty;
  int get totalPortions => _lines.fold<int>(0, (sum, l) => sum + l.quantity);
  int get foodTotal => _lines.fold<int>(0, (sum, l) => sum + l.lineTotal);
  int get kantinCount => _lines.map((l) => l.menu.kantinId).toSet().length;

  String? add(CartLine line) {
    if (_lines.isNotEmpty && _lines.first.buildingId != line.buildingId) {
      return 'Dalam satu pesanan, kantin harus berasal dari gedung yang sama.';
    }
    final distinctKantins = {
      ..._lines.map((l) => l.menu.kantinId),
      line.menu.kantinId,
    };
    if (distinctKantins.length > 2) {
      return 'Satu pesanan maksimal dari 2 kantin.';
    }
    _lines.add(line);
    notifyListeners();
    return null;
  }

  void removeAt(int index) {
    _lines.removeAt(index);
    notifyListeners();
  }

  void changeQuantity(int index, int value) {
    if (index < 0 || index >= _lines.length) return;
    if (value <= 0) {
      removeAt(index);
      return;
    }
    final old = _lines[index];
    _lines[index] = CartLine(
      menu: old.menu,
      buildingId: old.buildingId,
      quantity: value,
      note: old.note,
      options: old.options,
    );
    notifyListeners();
  }

  void updateNote(int index, String note) {
    if (index < 0 || index >= _lines.length) return;
    final old = _lines[index];
    _lines[index] = CartLine(
      menu: old.menu,
      buildingId: old.buildingId,
      quantity: old.quantity,
      note: note.trim(),
      options: old.options,
    );
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    notifyListeners();
  }
}
