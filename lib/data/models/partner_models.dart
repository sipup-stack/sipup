import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/data/models/bank_info.dart';
import 'package:sipup_app/data/models/tracking_models.dart';

/// `GET /partners/me`.
class PartnerProfile {
  final String id;
  final String name;
  /// Delivery requests come for orders in this pincode.
  final String homePincode;
  final String vehicleType;
  final String vehicleNumber;
  final String vehicleModel;
  final bool isOnline;
  final bool isVerified;
  final String verificationStatus;
  final String? rejectionReason;
  final double rating;
  final int ratingCount;
  final BankInfo bank;

  const PartnerProfile({
    required this.id,
    this.name = '',
    this.homePincode = '',
    this.vehicleType = 'two_wheeler',
    this.vehicleNumber = '',
    this.vehicleModel = '',
    this.isOnline = false,
    this.isVerified = false,
    this.verificationStatus = 'pending',
    this.rejectionReason,
    this.rating = 0,
    this.ratingCount = 0,
    this.bank = const BankInfo(),
  });

  factory PartnerProfile.fromJson(dynamic json) {
    final j = Json.map(json);
    final vehicle = Json.map(j['vehicle']);
    return PartnerProfile(
      id: Json.string(j['id']),
      name: Json.string(j['name']),
      homePincode: Json.string(j['homePincode']),
      vehicleType: Json.string(vehicle['type'], 'two_wheeler'),
      vehicleNumber: Json.string(vehicle['number']),
      vehicleModel: Json.string(vehicle['model']),
      isOnline: Json.boolean(j['isOnline']),
      isVerified: Json.boolean(j['isVerified']),
      verificationStatus: Json.string(j['verificationStatus'], 'pending'),
      rejectionReason: Json.stringOrNull(j['rejectionReason']),
      rating: Json.decimal(j['rating']),
      ratingCount: Json.integer(j['ratingCount']),
      bank: BankInfo.fromJson(j['bank']),
    );
  }

  String get vehicleLabel {
    switch (vehicleType) {
      case 'three_wheeler':
        return '3-wheeler';
      case 'four_wheeler':
        return '4-wheeler';
      default:
        return '2-wheeler';
    }
  }

  PartnerProfile copyWith({bool? isOnline, String? homePincode}) => PartnerProfile(
        id: id,
        name: name,
        homePincode: homePincode ?? this.homePincode,
        vehicleType: vehicleType,
        vehicleNumber: vehicleNumber,
        vehicleModel: vehicleModel,
        isOnline: isOnline ?? this.isOnline,
        isVerified: isVerified,
        verificationStatus: verificationStatus,
        rejectionReason: rejectionReason,
        rating: rating,
        ratingCount: ratingCount,
        bank: bank,
      );
}

/// Delivery steps as the partner sees them (API status names).
enum PartnerOrderStatus { accepted, readyForPickup, pickedUp, onTheWay, delivered, other }

extension PartnerOrderStatusX on PartnerOrderStatus {
  static PartnerOrderStatus fromApi(String value) {
    switch (value) {
      case 'accepted':
        return PartnerOrderStatus.accepted;
      case 'ready_for_pickup':
        return PartnerOrderStatus.readyForPickup;
      case 'picked_up':
        return PartnerOrderStatus.pickedUp;
      case 'on_the_way':
        return PartnerOrderStatus.onTheWay;
      case 'delivered':
        return PartnerOrderStatus.delivered;
      default:
        return PartnerOrderStatus.other;
    }
  }

  String get label {
    switch (this) {
      case PartnerOrderStatus.accepted:
        return 'Shop is packing';
      case PartnerOrderStatus.readyForPickup:
        return 'Ready for pickup';
      case PartnerOrderStatus.pickedUp:
        return 'Picked up';
      case PartnerOrderStatus.onTheWay:
        return 'On the way';
      case PartnerOrderStatus.delivered:
        return 'Delivered';
      case PartnerOrderStatus.other:
        return 'Updated';
    }
  }

  BadgeTone get tone {
    switch (this) {
      case PartnerOrderStatus.delivered:
        return BadgeTone.success;
      case PartnerOrderStatus.accepted:
        return BadgeTone.warning;
      default:
        return BadgeTone.info;
    }
  }

  /// Partner has the water and is heading to the customer.
  bool get isWithPartner => this == PartnerOrderStatus.pickedUp || this == PartnerOrderStatus.onTheWay;
}

/// Pickup (shop) or drop (customer) stop.
class DeliveryStop {
  final String name;
  final String address;
  final String? mobile;
  final MapPlace place;

  /// Always false now (no GPS pins): find the door by address + landmark + a call.
  final bool exact;
  final String landmark;
  final String pincode;

  const DeliveryStop({
    required this.name,
    required this.address,
    this.mobile,
    required this.place,
    this.exact = false,
    this.landmark = '',
    this.pincode = '',
  });

  factory DeliveryStop.fromJson(dynamic json, {String nameKey = 'name'}) {
    final j = Json.map(json);
    final name = Json.string(j[nameKey] ?? j['name']);
    final address = Json.string(j['address']);
    return DeliveryStop(
      name: name,
      address: address,
      mobile: Json.stringOrNull(j['mobile']),
      place: MapPlace(name: name, address: address, point: latLngFrom(j)),
      exact: Json.boolean(j['exact']),
      landmark: Json.string(j['landmark']),
      pincode: Json.string(j['pincode']),
    );
  }
}

/// Order request / active delivery / history item (`partnerOrderView` in the API).
class PartnerOrder {
  final String id;
  final String orderId;
  final String kind;
  final PartnerOrderStatus status;
  final List<String> items;
  final int earning;
  final double distanceKm;
  final DeliveryStop? pickup;
  final DeliveryStop drop;
  final DateTime placedAt;
  final DateTime? deliveredAt;
  final DateTime? scheduledFor;
  final String? timeSlot;

  const PartnerOrder({
    required this.id,
    required this.orderId,
    required this.kind,
    required this.status,
    required this.items,
    required this.earning,
    required this.distanceKm,
    required this.drop,
    required this.placedAt,
    this.pickup,
    this.deliveredAt,
    this.scheduledFor,
    this.timeSlot,
  });

  factory PartnerOrder.fromJson(dynamic json) {
    final j = Json.map(json);
    return PartnerOrder(
      id: Json.string(j['id']),
      orderId: Json.string(j['orderId']),
      kind: Json.string(j['kind'], 'retail'),
      status: PartnerOrderStatusX.fromApi(Json.string(j['status'])),
      items: Json.strings(j['items']),
      earning: Json.integer(j['earning']),
      distanceKm: Json.decimal(j['distanceKm']),
      pickup: j['pickup'] == null ? null : DeliveryStop.fromJson(j['pickup'], nameKey: 'shopName'),
      drop: DeliveryStop.fromJson(j['drop']),
      placedAt: Json.date(j['placedAt']),
      deliveredAt: Json.dateOrNull(j['deliveredAt']),
      scheduledFor: Json.dateOrNull(j['scheduledFor']),
      timeSlot: Json.stringOrNull(j['timeSlot']),
    );
  }

  bool get isBulk => kind == 'bulk';
  String get itemsLine => items.join(' · ');
}

class EarningTotal {
  final int amount;
  final int deliveries;

  const EarningTotal({this.amount = 0, this.deliveries = 0});

  factory EarningTotal.fromJson(dynamic json) {
    final j = Json.map(json);
    return EarningTotal(amount: Json.integer(j['amount']), deliveries: Json.integer(j['deliveries']));
  }
}

/// `GET /partners/me/earnings`.
class PartnerEarnings {
  final EarningTotal today;
  final EarningTotal thisWeek;
  final EarningTotal allTime;

  const PartnerEarnings({
    this.today = const EarningTotal(),
    this.thisWeek = const EarningTotal(),
    this.allTime = const EarningTotal(),
  });

  factory PartnerEarnings.fromJson(dynamic json) {
    final j = Json.map(json);
    return PartnerEarnings(
      today: EarningTotal.fromJson(j['today']),
      thisWeek: EarningTotal.fromJson(j['thisWeek']),
      allTime: EarningTotal.fromJson(j['allTime']),
    );
  }
}


/// Delivery request popup (`delivery:request` socket event, FCM push or
/// `GET /partners/me/requests`). The first partner to accept gets the order.
class DeliveryRequest {
  final String orderId;
  final String orderNo;
  final String kind;
  final List<String> items;
  final int itemsCount;
  final int earning;
  final String shopName;
  final String shopAddress;
  final String dropArea;
  final String dropAddress;
  final String dropLandmark;
  final String dropPincode;
  final bool packed;
  final DateTime? expiresAt;
  final int timeoutSec;
  final DateTime? scheduledFor;
  final String? timeSlot;

  const DeliveryRequest({
    required this.orderId,
    this.orderNo = '',
    this.kind = 'retail',
    this.items = const [],
    this.itemsCount = 0,
    this.earning = 0,
    this.shopName = '',
    this.shopAddress = '',
    this.dropArea = '',
    this.dropAddress = '',
    this.dropLandmark = '',
    this.dropPincode = '',
    this.packed = false,
    this.expiresAt,
    this.timeoutSec = 120,
    this.scheduledFor,
    this.timeSlot,
  });

  factory DeliveryRequest.fromJson(dynamic json) {
    final j = Json.map(json);
    final pickup = Json.map(j['pickup']);
    final drop = Json.map(j['drop']);
    return DeliveryRequest(
      orderId: Json.string(j['orderId']),
      orderNo: Json.string(j['orderNo']),
      kind: Json.string(j['kind'], 'retail'),
      items: Json.strings(j['items']),
      itemsCount: Json.integer(j['itemsCount']),
      earning: Json.integer(j['earning']),
      shopName: Json.string(pickup['shopName']),
      shopAddress: Json.string(pickup['address']),
      dropArea: Json.string(drop['area']),
      dropAddress: Json.string(drop['address']),
      dropLandmark: Json.string(drop['landmark']),
      dropPincode: Json.string(drop['pincode']),
      packed: Json.boolean(j['packed']),
      expiresAt: Json.dateOrNull(j['expiresAt']),
      timeoutSec: Json.integer(j['timeoutSec'], 120),
      scheduledFor: Json.dateOrNull(j['scheduledFor']),
      timeSlot: Json.stringOrNull(j['timeSlot']),
    );
  }

  /// Seconds left on the ring timer (0 when expired / unknown expiry → full time).
  int secondsLeft([DateTime? now]) {
    final end = expiresAt;
    if (end == null) return timeoutSec;
    final left = end.difference(now ?? DateTime.now()).inSeconds;
    return left < 0 ? 0 : left;
  }

  bool get isBulk => kind == 'bulk';
}
