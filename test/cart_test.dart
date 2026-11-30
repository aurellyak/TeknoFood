import 'package:flutter_test/flutter_test.dart';
import 'package:teknofood_customer/domain/models.dart';
import 'package:teknofood_customer/state/cart.dart';

MenuItem menu(String id, String kantin, int price) => MenuItem.fromJson({
  'id': id, 'kantin_id': kantin,
  'name': 'Menu $id', 'description': 'Dummy', 'price': price,
  'category': 'makanan', 'is_available': true, 'photo_url': null,
});

void main() {
  test('cart totals multiply quantity and option surcharges', () {
    final cart = Cart();
    final spicy = MenuOption.fromJson({
      'id': 'o1', 'group_id': 'g1', 'name': 'Pedas', 'extra_price': 1000,
    });
    final error = cart.add(CartLine(menu: menu('m1', 'k1', 15000),
      buildingId: 'b1', quantity: 2, note: '', options: [spicy]));
    expect(error, isNull);
    expect(cart.totalPortions, 2);
    expect(cart.foodTotal, 32000);
    expect(cart.lines.single.toRpcItem()['option_ids'], ['o1']);
    cart.changeQuantity(0, 3);
    expect(cart.foodTotal, 48000);
    cart.clear();
    expect(cart.isEmpty, isTrue);
  });

  test('cart refuses purchases from two source buildings', () {
    final cart = Cart();
    cart.add(CartLine(menu: menu('m1', 'k1', 10000),
      buildingId: 'b1', quantity: 1, note: '', options: []));
    final error = cart.add(CartLine(menu: menu('m2', 'k2', 10000),
      buildingId: 'b2', quantity: 1, note: '', options: []));
    expect(error, isNotNull);
    expect(cart.kantinCount, 1);
  });

  test('cart limits purchase to two distinct kantins', () {
    final cart = Cart();
    for (var i = 1; i <= 2; i++) {
      expect(cart.add(CartLine(menu: menu('m$i', 'k$i', 10000),
        buildingId: 'b1', quantity: 1, note: '', options: [])), isNull);
    }
    expect(cart.add(CartLine(menu: menu('m3', 'k3', 10000),
      buildingId: 'b1', quantity: 1, note: '', options: [])), isNotNull);
  });

  test('rupiah formatting from integer cents-free currency', () {
    expect(formatRupiah(200000), 'Rp 200.000');
    expect(formatNumber(104500), '104.500');
  });
}
