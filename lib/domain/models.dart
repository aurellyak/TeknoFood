// Model diambil dari tabel Supabase yang sudah ada, bukan skema baru.
int asInt(Object? value) => (value as num).toInt();
String asText(Object? value) => value?.toString() ?? '';

String formatRupiah(int amount) {
  final s = amount.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => '.',
  );
  return 'Rp$s';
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
  Kantin.fromJson(Map<String, dynamic> j)
      : id = asText(j['id']),
        buildingId = asText(j['building_id']),
        name = asText(j['name']),
        description = asText(j['description']),
        photoUrl = j['photo_url'] as String?,
        isOpen = j['is_open'] == true;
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
  FeeQuote.fromJson(Map<String, dynamic> j)
      : courierCount = asInt(j['courier_count']),
        serviceFee = asInt(j['service_fee']),
        deliveryFee = asInt(j['delivery_fee']),
        floorFee = asInt(j['floor_fee']);
  int get totalFees => serviceFee + deliveryFee + floorFee;
}

class WalletInfo {
  final int balance;
  final int held;
  WalletInfo.fromJson(Map<String, dynamic> j)
      : balance = asInt(j['balance']),
        held = asInt(j['held']);
  int get available => balance - held;
}
