import 'models.dart';

class KantinOrderLine {
  final String name;
  final int quantity;
  final String? note;
  final List<String> options;
  KantinOrderLine.fromJson(Map<String, dynamic> j)
    : name = asText(j['name']),
      quantity = asInt(j['quantity']),
      note = j['note'] as String?,
      options = [
        for (final o in (j['options'] as List? ?? const []))
          asText((o as Map)['name']),
      ];
}

class SiblingKantin {
  final String name;
  final String status;
  SiblingKantin(this.name, this.status);
}

class KantinOrder {
  final String id;
  final String orderId;
  final String orderCode;
  final String status;
  final String orderStatus;
  final int subtotal;
  final String? rejectReason;
  final String customerName;
  final String? note;
  final DateTime? createdAt;
  final DateTime? completedAt;
  final List<KantinOrderLine> items;
  final List<SiblingKantin> siblings;

  KantinOrder.fromJson(Map<String, dynamic> j, this.siblings)
    : id = asText(j['id']),
      orderId = asText(j['order_id']),
      status = asText(j['status']),
      subtotal = asInt(j['subtotal']),
      rejectReason = j['reject_reason'] as String?,
      createdAt = asTime(j['created_at']),
      orderCode = asText((j['orders'] as Map?)?['order_code']),
      orderStatus = asText((j['orders'] as Map?)?['status']),
      customerName = asText((j['orders'] as Map?)?['customer_name']),
      note = (j['orders'] as Map?)?['note'] as String?,
      completedAt = asTime((j['orders'] as Map?)?['completed_at']),
      items = [
        for (final i in (j['order_items'] as List? ?? const []))
          KantinOrderLine.fromJson(i as Map<String, dynamic>),
      ];

  bool get orderTerminal =>
      orderStatus == 'completed' || orderStatus == 'cancelled';
  bool get isIncoming => status == 'pending' && !orderTerminal;
  bool get isActive =>
      const {'accepted', 'preparing', 'ready', 'picked_up'}.contains(status) &&
      !orderTerminal;
  bool get isHistory => !isIncoming && !isActive;
  bool get isCombined => siblings.isNotEmpty;
  bool get isCompleted => orderStatus == 'completed' && status == 'picked_up';
  int get portions => items.fold(0, (sum, l) => sum + l.quantity);
  DateTime? get at => completedAt ?? createdAt;
  bool get canCook =>
      status == 'accepted' &&
      const {'accepted', 'preparing'}.contains(orderStatus);

  String get historyLabel => orderStatus == 'completed' && status == 'picked_up'
      ? 'Selesai'
      : status == 'rejected'
      ? 'Ditolak'
      : 'Dibatalkan';

  String get activeLabel => switch (status) {
    'accepted' => 'Diterima',
    'preparing' => 'Disiapkan',
    'ready' => 'Siap diambil',
    'picked_up' => 'Diambil kurir',
    _ => status,
  };
}

class OptionInput {
  final String name;
  final int extraPrice;
  const OptionInput(this.name, this.extraPrice);
}

class GroupInput {
  final String name;
  final int minSelect;
  final int maxSelect;
  final List<OptionInput> options;
  const GroupInput(this.name, this.minSelect, this.maxSelect, this.options);
}