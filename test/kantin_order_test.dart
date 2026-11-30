import 'package:flutter_test/flutter_test.dart';
import 'package:teknofood_customer/domain/kantin_models.dart';

KantinOrder order(String status, String orderStatus, {List<SiblingKantin> siblings = const []}) =>
    KantinOrder.fromJson({
      'id': 'ok1', 'order_id': 'o1', 'status': status, 'subtotal': 36000,
      'created_at': '2026-11-25T05:00:00Z',
      'orders': {'order_code': 'TF-2001', 'status': orderStatus, 'customer_name': 'Lili'},
      'order_items': [
        {'name': 'Soto Ayam', 'quantity': 2, 'options': [{'name': 'Pedas'}], 'note': null},
      ],
    }, siblings);

void main() {
  test('classifies incoming, active and history orders', () {
    expect(order('pending', 'pending_confirmation').isIncoming, isTrue);
    expect(order('preparing', 'preparing').isActive, isTrue);
    expect(order('rejected', 'cancelled').isHistory, isTrue);
    expect(order('picked_up', 'completed').isCompleted, isTrue);
    expect(order('picked_up', 'completed').historyLabel, 'Selesai');
    expect(order('rejected', 'awaiting_decision').historyLabel, 'Ditolak');
  });

  test('cooking is blocked until every kantin accepted', () {
    expect(order('accepted', 'pending_confirmation').canCook, isFalse);
    expect(order('accepted', 'awaiting_decision').canCook, isFalse);
    expect(order('accepted', 'accepted').canCook, isTrue);
  });

  test('parses items and combined orders', () {
    final o = order('pending', 'pending_confirmation',
        siblings: [SiblingKantin('Kantin DTSL', 'pending')]);
    expect(o.isCombined, isTrue);
    expect(o.portions, 2);
    expect(o.items.single.options, ['Pedas']);
  });
}
