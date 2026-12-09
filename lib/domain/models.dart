int asInt(Object? value) => (value as num?)?.toInt() ?? 0;
String asText(Object? value) => value?.toString() ?? '';
DateTime? asTime(Object? value) =>
    value == null ? null : DateTime.tryParse(value.toString())?.toLocal();

String formatNumber(int amount) {
  final negative = amount < 0;
  final s = amount.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => '.',
  );
  return negative ? '-$s' : s;
}

String formatRupiah(int amount) =>
    amount < 0 ? '-Rp ${formatNumber(-amount)}' : 'Rp ${formatNumber(amount)}';

String _two(int v) => v.toString().padLeft(2, '0');
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String formatClock(DateTime d) => '${_two(d.hour)}.${_two(d.minute)}';

String formatDay(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Hari ini';
  if (diff == 1) return 'Kemarin';
  return '${d.day} ${_months[d.month - 1]}';
}

String formatStamp(DateTime? d) =>
    d == null ? '' : '${formatDay(d)}, ${formatClock(d)}';

const orderStatusLabels = <String, String>{
  'pending_confirmation': 'Menunggu',
  'awaiting_decision': 'Perlu keputusan',
  'accepted': 'Diterima',
  'preparing': 'Diproses',
  'delivering': 'Diantar',
  'completed': 'Selesai',
  'cancelled': 'Dibatalkan',
};

String joinNames(Iterable<String> names, {int max = 3}) {
  final list = names.toList();
  if (list.length <= max) return list.join(', ');
  return '${list.take(max).join(', ')}, +${list.length - max}';
}

class Building {
  final String id;
  final String name;
  final int maxFloor;
  final bool hasLift;
  Building.fromJson(Map<String, dynamic> j)
    : id = asText(j['id']),
      name = asText(j['name']),
      maxFloor = asInt(j['max_floor']),
      hasLift = j['has_lift'] == true;
}

class Kantin {
  final String id;
  final String buildingId;
  final String name;
  final String description;
  final String? photoUrl;
  final bool isOpen;
  final int? minPrice;
  final int? maxPrice;
  Kantin.fromJson(Map<String, dynamic> j)
    : id = asText(j['id']),
      buildingId = asText(j['building_id']),
      name = asText(j['name']),
      description = asText(j['description']),
      photoUrl = j['photo_url'] as String?,
      isOpen = j['is_open'] == true,
      minPrice = (j['min_price'] as num?)?.toInt(),
      maxPrice = (j['max_price'] as num?)?.toInt();

  String? get priceRange {
    if (minPrice == null || maxPrice == null) return null;
    return minPrice == maxPrice
        ? formatRupiah(minPrice!)
        : '${formatRupiah(minPrice!)} - ${formatRupiah(maxPrice!)}';
  }
}

class MenuItem {
  final String id;
  final String kantinId;
  final String name;
  final String description;
  final int price;
  final String category;
  final String? photoUrl;
  final bool isAvailable;
  MenuItem.fromJson(Map<String, dynamic> j)
    : id = asText(j['id']),
      kantinId = asText(j['kantin_id']),
      name = asText(j['name']),
      description = asText(j['description']),
      price = asInt(j['price']),
      category = asText(j['category']),
      photoUrl = j['photo_url'] as String?,
      isAvailable = j['is_available'] == true;
}

class MenuOption {
  final String id;
  final String groupId;
  final String name;
  final int extraPrice;
  MenuOption.fromJson(Map<String, dynamic> j)
    : id = asText(j['id']),
      groupId = asText(j['group_id']),
      name = asText(j['name']),
      extraPrice = asInt(j['extra_price']);
}

class MenuOptionGroup {
  final String id;
  final String name;
  final int minSelect;
  final int maxSelect;
  final List<MenuOption> options;
  MenuOptionGroup(Map<String, dynamic> j, this.options)
    : id = asText(j['id']),
      name = asText(j['name']),
      minSelect = asInt(j['min_select']),
      maxSelect = asInt(j['max_select']);
}

class FeeQuote {
  final int courierCount;
  final int serviceFee;
  final int deliveryFee;
  final int floorFee;
  final int platformFee;
  FeeQuote.fromJson(Map<String, dynamic> j)
    : courierCount = asInt(j['courier_count']),
      serviceFee = asInt(j['service_fee']),
      deliveryFee = asInt(j['delivery_fee']),
      floorFee = asInt(j['floor_fee']),
      platformFee = asInt(j['platform_fee']);
  int get totalFees => serviceFee + deliveryFee + floorFee + platformFee;
}

class WalletInfo {
  final int balance;
  final int held;
  WalletInfo.fromJson(Map<String, dynamic> j)
    : balance = asInt(j['balance']),
      held = asInt(j['held']);
  int get available => balance - held;
}

class OrderSummary {
  final String id;
  final String code;
  final String status;
  final int total;
  final int floor;
  final int portions;
  final DateTime? createdAt;
  final String buildingName;
  final String? cancelReason;
  final List<String> itemNames;
  final List<String> kantinNames;
  OrderSummary.fromJson(Map<String, dynamic> j)
    : id = asText(j['id']),
      code = asText(j['order_code']),
      status = asText(j['status']),
      total = asInt(j['total']),
      floor = asInt(j['floor']),
      portions = asInt(j['total_portions']),
      createdAt = asTime(j['created_at']),
      buildingName = asText((j['buildings'] as Map?)?['name']),
      cancelReason = j['cancel_reason'] as String?,
      itemNames = [
        for (final i in (j['order_items'] as List? ?? const []))
          asText((i as Map)['name']),
      ],
      kantinNames = [
        for (final k in (j['order_kantins'] as List? ?? const []))
          asText(((k as Map)['kantins'] as Map?)?['name']),
      ];

  bool get isActive => status != 'completed' && status != 'cancelled';
  String get destination => 'Lt. $floor, $buildingName';
}

class OrderLineInfo {
  final String orderKantinId;
  final String name;
  final int quantity;
  final int lineTotal;
  final String? note;
  final List<String> options;
  OrderLineInfo.fromJson(Map<String, dynamic> j)
    : orderKantinId = asText(j['order_kantin_id']),
      name = asText(j['name']),
      quantity = asInt(j['quantity']),
      lineTotal = asInt(j['line_total']),
      note = j['note'] as String?,
      options = [
        for (final o in (j['options'] as List? ?? const []))
          asText((o as Map)['name']),
      ];
}

class AppNotification {
  final int id;
  final String title;
  final String body;
  final bool isRead;
  final DateTime? createdAt;
  final String? orderId;
  AppNotification.fromJson(Map<String, dynamic> j)
    : id = asInt(j['id']),
      title = asText(j['title']),
      body = asText(j['body']),
      isRead = j['is_read'] == true,
      createdAt = asTime(j['created_at']),
      orderId = j['order_id'] as String?;
}