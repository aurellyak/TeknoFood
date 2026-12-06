import 'package:flutter_test/flutter_test.dart';
import 'package:teknofood_customer/domain/courier_models.dart';

void main() {
  test('CourierOrder membaca JSON dasbor kurir', () {
    final order = CourierOrder.fromJson({
      'order_id': 'o1',
      'code': 'TF-2051',
      'status': 'accepted',
      'building': 'Gedung JTETI',
      'floor': 3,
      'room': '3.01',
      'earning': 6000,
      'portions': 2,
      'kantins': [
        {
          'order_kantin_id': 'k1',
          'kantin': 'Kantin SGLC',
          'status': 'ready',
          'items': [
            {
              'name': 'Nasi ayam geprek',
              'quantity': 2,
              'options': [
                {'name': 'Level 1'},
              ],
            },
          ],
        },
      ],
    });
    expect(order.destination, 'Lantai 3 · Ruang 3.01');
    expect(order.allReady, isTrue);
    expect(order.isPickedUp, isFalse);
    expect(order.itemSummary, '2x Nasi ayam geprek');
    expect(order.kantins.first.items.first.options, 'Level 1');
  });

  test('kantin belum siap membuat order belum siap diambil', () {
    final order = CourierOrder.fromJson({
      'order_id': 'o2',
      'status': 'preparing',
      'kantins': [
        {'order_kantin_id': 'k1', 'kantin': 'A', 'status': 'ready'},
        {'order_kantin_id': 'k2', 'kantin': 'B', 'status': 'preparing'},
      ],
    });
    expect(order.allReady, isFalse);
  });
}
