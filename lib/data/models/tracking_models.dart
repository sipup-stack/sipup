import 'package:latlong2/latlong.dart';

import 'package:sipup_app/core/utils/json_utils.dart';

/// `{ lat, lng }` from the API → map point (null when missing).
LatLng? latLngFrom(dynamic json) {
  final j = Json.map(json);
  final lat = Json.decimalOrNull(j['lat']);
  final lng = Json.decimalOrNull(j['lng']);
  if (lat == null || lng == null) return null;
  return LatLng(lat, lng);
}

/// A named place on the map (shop or customer).
class MapPlace {
  final String name;
  final String address;
  final LatLng? point;

  const MapPlace({required this.name, this.address = '', this.point});

  factory MapPlace.fromJson(dynamic json) {
    final j = Json.map(json);
    return MapPlace(
      name: Json.string(j['name'] ?? j['shopName']),
      address: Json.string(j['address']),
      point: latLngFrom(j),
    );
  }
}

/// Partner GPS point (REST `rider` or Socket.IO `order:location`).
class RiderLocation {
  final LatLng point;
  final double? heading;
  final DateTime at;

  const RiderLocation({required this.point, this.heading, required this.at});

  static RiderLocation? fromJson(dynamic json) {
    final point = latLngFrom(json);
    if (point == null) return null;
    final j = Json.map(json);
    return RiderLocation(point: point, heading: Json.decimalOrNull(j['heading']), at: Json.date(j['at']));
  }
}

/// `GET /orders/:id/tracking` and `GET /suppliers/me/orders/:id/tracking`.
class OrderTracking {
  final String orderId;
  final String orderNo;

  /// Customer-app status name (placed, packed, pickedUp, onTheWay, delivered…).
  final String status;
  final String apiStatus;
  final int deliveryMinutes;
  final MapPlace? pickup;
  final MapPlace drop;
  final String? partnerName;
  final String? partnerVehicle;
  final String? partnerMobile;
  final RiderLocation? rider;

  const OrderTracking({
    required this.orderId,
    required this.orderNo,
    required this.status,
    required this.apiStatus,
    required this.deliveryMinutes,
    required this.drop,
    this.pickup,
    this.partnerName,
    this.partnerVehicle,
    this.partnerMobile,
    this.rider,
  });

  factory OrderTracking.fromJson(dynamic json) {
    final j = Json.map(json);
    final partner = Json.mapOrNull(j['partner']);
    return OrderTracking(
      orderId: Json.string(j['orderId']),
      orderNo: Json.string(j['orderNo']),
      status: Json.string(j['status']),
      apiStatus: Json.string(j['apiStatus']),
      deliveryMinutes: Json.integer(j['deliveryMinutes'], 12),
      pickup: j['pickup'] == null ? null : MapPlace.fromJson(j['pickup']),
      drop: MapPlace.fromJson(j['drop']),
      partnerName: Json.stringOrNull(partner?['name']),
      partnerVehicle: Json.stringOrNull(partner?['vehicle']),
      partnerMobile: Json.stringOrNull(partner?['mobile']),
      rider: RiderLocation.fromJson(j['rider']),
    );
  }

  OrderTracking copyWith({String? status, String? apiStatus, RiderLocation? rider}) => OrderTracking(
        orderId: orderId,
        orderNo: orderNo,
        status: status ?? this.status,
        apiStatus: apiStatus ?? this.apiStatus,
        deliveryMinutes: deliveryMinutes,
        pickup: pickup,
        drop: drop,
        partnerName: partnerName,
        partnerVehicle: partnerVehicle,
        partnerMobile: partnerMobile,
        rider: rider ?? this.rider,
      );
}
