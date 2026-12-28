import 'package:latlong2/latlong.dart';

import 'package:sipup_app/core/utils/json_utils.dart';

/// Full delivery address (Flipkart style) + GPS point (exact or approximate).
///
/// [house] = flat / house / building no., [building] = apartment / society,
/// [street] = street / road, [area] = locality.
class DeliveryAddress {
  /// Server id (null for an address that is not saved yet).
  final String? id;
  final String label;
  final String receiverName;
  final String receiverMobile;
  final String house;
  final String building;
  final String street;
  final String area;
  final String landmark;
  final String city;
  final String state;
  final String country;
  final String pincode;
  final double? lat;
  final double? lng;

  /// `pin` = customer pinned the spot / GPS, `approx` = worked out from the
  /// typed area + pincode, empty = no coordinates yet.
  final String locationSource;
  final bool isDefault;

  const DeliveryAddress({
    this.id,
    required this.label,
    required this.house,
    required this.area,
    this.receiverName = '',
    this.receiverMobile = '',
    this.building = '',
    this.street = '',
    this.landmark = '',
    this.city = '',
    this.state = '',
    this.country = 'India',
    this.pincode = '',
    this.lat,
    this.lng,
    this.locationSource = '',
    this.isDefault = false,
  });

  /// Shown before the customer has added an address.
  static const empty = DeliveryAddress(label: 'Home', house: '', area: 'Set delivery location');

  static const labels = ['Home', 'Work', 'Other'];

  bool get isEmpty => house.trim().isEmpty && id == null;
  bool get hasLocation => lat != null && lng != null;

  /// Coordinates came from the area / pincode, not from a pin on the map.
  bool get isApproxLocation => hasLocation && locationSource == 'approx';

  LatLng? toLatLng() => hasLocation ? LatLng(lat!, lng!) : null;

  /// "Shankar Nagar, Raipur" for the app bar.
  String get shortLine => [area, city].where((p) => p.trim().isNotEmpty).join(', ');

  String get fullLine => [
        house,
        building,
        street,
        if (landmark.isNotEmpty) 'Near $landmark',
        area,
        city,
        if (state.isNotEmpty && pincode.isNotEmpty) '$state - $pincode' else ...[state, pincode],
      ].where((part) => part.trim().isNotEmpty).join(', ');

  factory DeliveryAddress.fromJson(dynamic json) {
    final j = Json.map(json);
    return DeliveryAddress(
      id: Json.stringOrNull(j['id']),
      label: Json.string(j['label'], 'Home'),
      receiverName: Json.string(j['receiverName']),
      receiverMobile: Json.string(j['receiverMobile']),
      house: Json.string(j['house']),
      building: Json.string(j['building']),
      street: Json.string(j['street']),
      area: Json.string(j['area']),
      landmark: Json.string(j['landmark']),
      city: Json.string(j['city']),
      state: Json.string(j['state']),
      country: Json.string(j['country'], 'India'),
      pincode: Json.string(j['pincode']),
      lat: Json.decimalOrNull(j['lat']),
      lng: Json.decimalOrNull(j['lng']),
      locationSource: Json.string(j['locationSource']),
      isDefault: Json.boolean(j['isDefault']),
    );
  }

  /// Body for `POST/PATCH /users/me/addresses` and inline checkout `address`.
  Map<String, dynamic> toJson() => {
        'label': label,
        'receiverName': receiverName,
        'receiverMobile': receiverMobile,
        'house': house,
        'building': building,
        'street': street,
        'area': area,
        'landmark': landmark,
        'city': city,
        'state': state,
        'country': country,
        'pincode': pincode,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (hasLocation) 'locationSource': locationSource.isEmpty ? 'pin' : locationSource,
        'isDefault': isDefault,
      };

  DeliveryAddress copyWith({
    String? label,
    String? receiverName,
    String? receiverMobile,
    String? house,
    String? building,
    String? street,
    String? area,
    String? landmark,
    String? city,
    String? state,
    String? country,
    String? pincode,
    double? lat,
    double? lng,
    String? locationSource,
    bool? isDefault,
  }) {
    return DeliveryAddress(
      id: id,
      label: label ?? this.label,
      receiverName: receiverName ?? this.receiverName,
      receiverMobile: receiverMobile ?? this.receiverMobile,
      house: house ?? this.house,
      building: building ?? this.building,
      street: street ?? this.street,
      area: area ?? this.area,
      landmark: landmark ?? this.landmark,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      pincode: pincode ?? this.pincode,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      locationSource: locationSource ?? this.locationSource,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
