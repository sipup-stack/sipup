import 'package:get/get.dart';

import 'package:sipup_app/core/utils/nav_result.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/delivery_address.dart';
import 'package:sipup_app/screens/customer/address/address_form_controller.dart';

/// Add / edit address: one screen with the full address form AND a map to
/// pin the exact location (drag the map, use GPS, search, or "find typed address").
class AddressFlow {
  AddressFlow._();

  static bool _loggedIn() {
    if (SessionService.to.isLoggedIn) return true;
    AppSnackbar.info('Login needed', 'Please login with your mobile number to save addresses.');
    Get.toNamed(Routes.login);
    return false;
  }

  static Future<DeliveryAddress?> addNew() async {
    if (!_loggedIn()) return null;
    return asResult<DeliveryAddress>(await Get.toNamed(Routes.addressForm, arguments: const AddressFormArgs()));
  }

  static Future<DeliveryAddress?> edit(DeliveryAddress address) async {
    if (!_loggedIn()) return null;
    return asResult<DeliveryAddress>(await Get.toNamed(Routes.addressForm, arguments: AddressFormArgs(existing: address)));
  }
}
