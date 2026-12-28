import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/data/models/account_models.dart';
import 'package:sipup_app/data/models/auth_models.dart';
import 'package:sipup_app/data/models/delivery_address.dart';

/// Profile, account delete and saved addresses (add / edit / delete / primary).
class UserRepository extends GetxService {
  static UserRepository get to => Get.find<UserRepository>();

  UserRepository(this._api);
  final ApiProvider _api;

  Future<AppUser> profile() async => (await _api.get(ApiEndpoints.profile, parser: AppUser.fromJson)).data;

  /// Profile + "Earn with SipUp" status (supplier / delivery partner registration).
  Future<({AppUser user, EarnStatus earn})> profileWithEarn() async {
    final res = await _api.get(
      ApiEndpoints.profile,
      parser: (json) => (user: AppUser.fromJson(json), earn: EarnStatus.fromJson((json as Map)['earn'])),
    );
    return res.data;
  }

  Future<AppUser> updateProfile({String? name, String? email}) async {
    final res = await _api.patch(
      ApiEndpoints.profile,
      body: {if (name != null) 'name': name, if (email != null) 'email': email},
      parser: AppUser.fromJson,
    );
    return res.data;
  }

  /// Deletes the account on the server (all roles).
  Future<void> deleteAccount({String? reason}) =>
      _api.delete<dynamic>(ApiEndpoints.profile, body: {if (reason != null) 'reason': reason});

  Future<List<DeliveryAddress>> addresses() async {
    final res = await _api.get(
      ApiEndpoints.addresses,
      parser: (json) => (json as List? ?? []).map(DeliveryAddress.fromJson).toList(),
    );
    return res.data;
  }

  /// Adds a new address.
  Future<DeliveryAddress> saveAddress(DeliveryAddress address, {bool makeDefault = false}) async {
    final res = await _api.post(
      ApiEndpoints.addresses,
      body: {...address.toJson(), 'isDefault': makeDefault || address.isDefault},
      parser: DeliveryAddress.fromJson,
    );
    return res.data;
  }

  Future<DeliveryAddress> updateAddress(DeliveryAddress address) async {
    final res = await _api.patch(
      ApiEndpoints.address(address.id!),
      body: address.toJson(),
      parser: DeliveryAddress.fromJson,
    );
    return res.data;
  }

  /// Makes it the primary (default) address; returns the updated list.
  Future<List<DeliveryAddress>> setPrimary(String addressId) async {
    final res = await _api.post(
      ApiEndpoints.primaryAddress(addressId),
      parser: (json) => (json as List? ?? []).map(DeliveryAddress.fromJson).toList(),
    );
    return res.data;
  }

  /// Deletes; returns the updated list.
  Future<List<DeliveryAddress>> deleteAddress(String addressId) async {
    final res = await _api.delete(
      ApiEndpoints.address(addressId),
      parser: (json) => (json as List? ?? []).map(DeliveryAddress.fromJson).toList(),
    );
    return res.data;
  }
}
