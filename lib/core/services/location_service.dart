import 'package:dio/dio.dart';
import 'package:get/get.dart';

import 'package:sipup_app/data/models/account_models.dart';

/// City / state / areas for a 6-digit pincode (India Post).
class PincodeInfo {
  final String city;
  final String state;
  final List<String> areas;

  const PincodeInfo({required this.city, required this.state, this.areas = const []});
}

/// Result of [LocationService.lookupPincode]: [info] is set when found,
/// [failed] means we could not reach the service (not the same as "not found").
class PincodeLookup {
  final PincodeInfo? info;
  final bool failed;

  const PincodeLookup({this.info, this.failed = false});
}

/// Address helpers. Delivery is address + pincode based: no GPS, no maps and
/// no live tracking (client decision, 15 Dec). Only the pincode autofill is left.
class LocationService extends GetxService {
  static LocationService get to => Get.find<LocationService>();

  static final _pincodeRe = RegExp(r'^[1-9]\d{5}$');
  static bool isValidPincode(String value) => _pincodeRe.hasMatch(value.trim());

  /// Flipkart-style pincode autofill: city, state and the post-office areas.
  /// Uses the free India Post pincode API; falls back to OpenStreetMap
  /// (only for city / state, a few requests a day). Never blocks the form:
  /// the customer can always type city and state.
  Future<PincodeLookup> lookupPincode(String pincode) async {
    if (!isValidPincode(pincode)) return const PincodeLookup();
    var reached = false;
    try {
      final response = await _http.get<dynamic>('https://api.postalpincode.in/pincode/$pincode');
      reached = true;
      final data = response.data;
      final first = data is List && data.isNotEmpty ? data.first : null;
      final offices = first is Map && first['Status'] == 'Success' && first['PostOffice'] is List ? first['PostOffice'] as List : const [];
      if (offices.isNotEmpty) {
        String text(dynamic v) => (v ?? '').toString().trim();
        final o = offices.first as Map;
        final city = text(o['District']).isNotEmpty ? text(o['District']) : text(o['Block']);
        final areas = offices.map((e) => text((e as Map)['Name'])).where((n) => n.isNotEmpty).toSet().toList();
        return PincodeLookup(info: PincodeInfo(city: city, state: text(o['State']), areas: areas));
      }
    } catch (_) {
      // try the fallback below
    }
    try {
      final response = await _http.get<List<dynamic>>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {'format': 'jsonv2', 'postalcode': pincode, 'countrycodes': 'in', 'addressdetails': 1, 'limit': 1},
      );
      reached = true;
      final list = response.data ?? [];
      if (list.isNotEmpty) {
        final p = PlaceResult.fromNominatim(list.first);
        if (p.city.isNotEmpty || p.state.isNotEmpty) return PincodeLookup(info: PincodeInfo(city: p.city, state: p.state));
      }
    } catch (_) {
      // handled below
    }
    return PincodeLookup(failed: !reached);
  }

  final Dio _http = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 8),
    headers: {'User-Agent': 'SipUpApp/1.0 (water delivery)', 'Accept-Language': 'en'},
  ));
}
