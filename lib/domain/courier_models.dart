import 'models.dart';

class CourierItem {
  final String name;
  final int quantity;
  final String note;
  final String options;
  const CourierItem(this.name, this.quantity, this.note, this.options);

  factory CourierItem.fromJson(Map<String, dynamic> j) {
    final raw = j['options'];
    final names = raw is List
        ? raw
              .map((o) => o is Map ? asText(o['name']) : asText(o))
              .where((n) => n.isNotEmpty)
              .join(', ')
        : '';
    return CourierItem(
      asText(j['name']),
      asInt(j['quantity']),
      asText(j['note']),
      names,
    );
  }
}

class CourierKantin {
  final String id;
  final String name;
  final String status;
  final List<CourierItem> items;
  const CourierKantin(this.id, this.name, this.status, this.items);

  bool get isReady => status == 'ready' || status == 'picked_up';

  factory CourierKantin.fromJson(Map<String, dynamic> j) => CourierKantin(
    asText(j['order_kantin_id']),
    asText(j['kantin']),
    asText(j['status']),
    ((j['items'] as List?) ?? const [])
        .map((e) => CourierItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}

class CourierOrder {
  final String orderId;
  final String code;
  final String status;
  final String building;
  final int floor;
  final String room;
  final String instruction;
  final String customer;
  final int earning;
  final int deliveryFee;
  final int floorFee;
  final int portions;
  final DateTime? arrivedAt;
  final List<CourierKantin> kantins;

  const CourierOrder({
    required this.orderId,
    required this.code,
    required this.status,
    required this.building,
    required this.floor,
    required this.room,
    required this.instruction,
    required this.customer,
    required this.earning,
    required this.deliveryFee,
    required this.floorFee,
    required this.portions,
    required this.arrivedAt,
    required this.kantins,
  });

  bool get isPickedUp => status == 'delivering';
  bool get allReady => kantins.isNotEmpty && kantins.every((k) => k.isReady);
  String get destination => 'Lantai $floor · Ruang $room';
  String get kantinNames => joinNames(kantins.map((k) => k.name), max: 3);
  String get itemSummary => kantins
      .expand((k) => k.items)
      .map((i) => '${i.quantity}x ${i.name}')
      .join(', ');

  factory CourierOrder.fromJson(Map<String, dynamic> j) => CourierOrder(
    orderId: asText(j['order_id']),
    code: asText(j['code']),
    status: asText(j['status']),
    building: asText(j['building']),
    floor: asInt(j['floor']),
    room: asText(j['room']),
    instruction: asText(j['instruction']),
    customer: asText(j['customer']).isEmpty ? 'Pelanggan' : asText(j['customer']),
    earning: asInt(j['earning']),
    deliveryFee: asInt(j['delivery_fee']),
    floorFee: asInt(j['floor_fee']),
    portions: asInt(j['portions']),
    arrivedAt: asTime(j['arrived_at']),
    kantins: ((j['kantins'] as List?) ?? const [])
        .map((e) => CourierKantin.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}

class CourierHistoryItem {
  final String orderId;
  final String code;
  final String building;
  final int floor;
  final String room;
  final String customer;
  final int portions;
  final int earning;
  final int deliveryFee;
  final int floorFee;
  final String handoverType;
  final String handoverNote;
  final DateTime? arrivedAt;
  final DateTime? deliveredAt;

  const CourierHistoryItem({
    required this.orderId,
    required this.code,
    required this.building,
    required this.floor,
    required this.room,
    required this.customer,
    required this.portions,
    required this.earning,
    required this.deliveryFee,
    required this.floorFee,
    required this.handoverType,
    required this.handoverNote,
    required this.arrivedAt,
    required this.deliveredAt,
  });

  bool get isLeft => handoverType == 'left';

  factory CourierHistoryItem.fromJson(Map<String, dynamic> j) =>
      CourierHistoryItem(
        orderId: asText(j['order_id']),
        code: asText(j['code']),
        building: asText(j['building']),
        floor: asInt(j['floor']),
        room: asText(j['room']),
        customer: asText(j['customer']).isEmpty
            ? 'Pelanggan'
            : asText(j['customer']),
        portions: asInt(j['portions']),
        earning: asInt(j['earning']),
        deliveryFee: asInt(j['delivery_fee']),
        floorFee: asInt(j['floor_fee']),
        handoverType: asText(j['handover_type']),
        handoverNote: asText(j['handover_note']),
        arrivedAt: asTime(j['arrived_at']),
        deliveredAt: asTime(j['delivered_at']),
      );
}

class CourierDashboard {
  final String name;
  final bool isAvailable;
  final bool sopAccepted;
  final List<CourierOrder> active;
  final List<CourierOrder> available;
  final List<CourierHistoryItem> history;
  final int todayCount;
  final int todayEarning;
  final int weekCount;
  final int weekEarning;
  final int totalEarning;

  const CourierDashboard({
    required this.name,
    required this.isAvailable,
    required this.sopAccepted,
    required this.active,
    required this.available,
    required this.history,
    required this.todayCount,
    required this.todayEarning,
    required this.weekCount,
    required this.weekEarning,
    required this.totalEarning,
  });

  int get activePortions => active.fold(0, (sum, o) => sum + o.portions);

  factory CourierDashboard.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) build) =>
        ((j[key] as List?) ?? const [])
            .map((e) => build(Map<String, dynamic>.from(e as Map)))
            .toList();
    return CourierDashboard(
      name: asText(j['name']).isEmpty ? 'Kurir' : asText(j['name']),
      isAvailable: j['is_available'] == true,
      sopAccepted: j['sop_accepted'] == true,
      active: list('active', CourierOrder.fromJson),
      available: list('available', CourierOrder.fromJson),
      history: list('history', CourierHistoryItem.fromJson),
      todayCount: asInt(j['today_count']),
      todayEarning: asInt(j['today_earning']),
      weekCount: asInt(j['week_count']),
      weekEarning: asInt(j['week_earning']),
      totalEarning: asInt(j['total_earning']),
    );
  }
}
