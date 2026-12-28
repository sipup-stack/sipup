import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/location_service.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/delivery_address.dart';

class AddressFormArgs {
  final DeliveryAddress? existing;

  const AddressFormArgs({this.existing});
}

/// Flipkart-style address form: no map, no GPS.
///
/// Pincode first: city, state and the area names fill in by themselves.
/// Shops, delivery charge and the delivery partner are all chosen by pincode;
/// the partner finds the door from the full address, landmark and a call.
class AddressFormController extends GetxController {
  final _session = SessionService.to;
  final _location = LocationService.to;
  final formKey = GlobalKey<FormState>();
  final scrollController = ScrollController();

  late final DeliveryAddress? existing;

  final house = TextEditingController();
  final building = TextEditingController();
  final street = TextEditingController();
  final area = TextEditingController();
  final landmark = TextEditingController();
  final city = TextEditingController();
  final state = TextEditingController();
  final country = TextEditingController(text: 'India');
  final pincode = TextEditingController();
  final receiverName = TextEditingController();
  final receiverMobile = TextEditingController();
  final customLabel = TextEditingController();

  final label = 'Home'.obs;
  final makePrimary = false.obs;
  final isSaving = false.obs;
  final autoValidate = false.obs;

  /// Pincode autofill: spinner, message under the field and area suggestions.
  final pincodeBusy = false.obs;
  final pincodeMessage = ''.obs;
  final pincodeFailed = false.obs;
  final areaOptions = <String>[].obs;
  String _lastLookup = '';
  final Map<TextEditingController, String> _auto = {};

  bool get isEdit => existing?.id != null;


  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments is AddressFormArgs ? Get.arguments as AddressFormArgs : const AddressFormArgs();
    existing = args.existing;
    receiverName.text = _session.customerName.value;
    receiverMobile.text = _session.customerMobile.value;
    final e = existing;
    if (e != null) {
      house.text = e.house;
      building.text = e.building;
      street.text = e.street;
      area.text = e.area;
      landmark.text = e.landmark;
      city.text = e.city;
      state.text = e.state;
      country.text = e.country.isEmpty ? 'India' : e.country;
      pincode.text = e.pincode;
      if (e.receiverName.isNotEmpty) receiverName.text = e.receiverName;
      if (e.receiverMobile.isNotEmpty) receiverMobile.text = e.receiverMobile;
      makePrimary.value = e.isDefault;
      if (DeliveryAddress.labels.contains(e.label)) {
        label.value = e.label;
      } else {
        label.value = 'Other';
        customLabel.text = e.label;
      }
      _lastLookup = e.pincode;
    }
    makePrimary.value = makePrimary.value || _session.addresses.isEmpty;
    pincode.addListener(_onPincodeChanged);
  }

  // ---------------------------------------------------------------------------
  // Pincode autofill (city, state, area names)
  // ---------------------------------------------------------------------------

  void _onPincodeChanged() {
    final t = pincode.text.trim();
    if (t.length < 6) {
      _lastLookup = '';
      pincodeBusy.value = false;
      if (pincodeMessage.value.isNotEmpty || areaOptions.isNotEmpty) {
        pincodeMessage.value = '';
        pincodeFailed.value = false;
        areaOptions.clear();
      }
      return;
    }
    if (t == _lastLookup) return;
    _lastLookup = t;
    _lookupPincode(t);
  }

  Future<void> _lookupPincode(String t) async {
    pincodeBusy.value = true;
    pincodeMessage.value = '';
    pincodeFailed.value = false;
    final result = await _location.lookupPincode(t);
    if (pincode.text.trim() != t) return; // changed meanwhile, a newer lookup is running
    pincodeBusy.value = false;
    final info = result.info;
    if (info == null) {
      areaOptions.clear();
      pincodeFailed.value = true;
      pincodeMessage.value = result.failed ? "Couldn't check this pincode. Please type city and state." : 'Pincode not found. Please check it.';
      return;
    }
    _setAuto(city, info.city);
    _setAuto(state, info.state);
    areaOptions.assignAll(info.areas);
    pincodeMessage.value = [info.city, info.state].where((String s) => s.isNotEmpty).join(', ');
  }

  /// Fills a field from the pincode only if it is empty or still holds the
  /// last autofilled value (never overwrites what the customer typed).
  void _setAuto(TextEditingController c, String value) {
    if (value.isEmpty) return;
    if (c.text.trim().isEmpty || c.text == _auto[c]) {
      c.text = value;
      _auto[c] = value;
    }
  }

  void pickArea(String name) => area.text = name;

  // ---------------------------------------------------------------------------
  // Validation + save
  // ---------------------------------------------------------------------------

  String? requiredText(String? v, String message) => (v == null || v.trim().isEmpty) ? message : null;

  String? pincodeValidator(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Enter pincode';
    if (!LocationService.isValidPincode(t)) return 'Enter a valid 6-digit pincode';
    return null;
  }

  String? mobileValidator(String? v) {
    final t = (v ?? '').replaceAll(RegExp(r'\D'), '');
    if (t.isEmpty) return null;
    return RegExp(r'^[6-9]\d{9}$').hasMatch(t) ? null : 'Enter a valid 10-digit number';
  }

  List<String> get _missing => [
        if (house.text.trim().isEmpty) 'House / flat no.',
        if (area.text.trim().isEmpty) 'Area / locality',
        if (city.text.trim().isEmpty) 'City',
        if (state.text.trim().isEmpty) 'State',
        if (pincodeValidator(pincode.text) != null) 'Pincode (6 digits)',
        if (mobileValidator(receiverMobile.text) != null) 'Receiver phone',
      ];

  Future<void> save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    autoValidate.value = true;
    if (!(formKey.currentState?.validate() ?? false)) {
      final missing = _missing;
      AppSnackbar.error('Please complete the address', missing.isEmpty ? 'Check the highlighted fields.' : 'Missing: ${missing.join(', ')}');
      return;
    }
    isSaving.value = true;
    final finalLabel = label.value == 'Other' && customLabel.text.trim().isNotEmpty ? customLabel.text.trim() : label.value;
    final address = DeliveryAddress(
      id: existing?.id,
      label: finalLabel,
      receiverName: receiverName.text.trim(),
      receiverMobile: receiverMobile.text.replaceAll(RegExp(r'\D'), ''),
      house: house.text.trim(),
      building: building.text.trim(),
      street: street.text.trim(),
      area: area.text.trim(),
      landmark: landmark.text.trim(),
      city: city.text.trim(),
      state: state.text.trim(),
      country: country.text.trim().isEmpty ? 'India' : country.text.trim(),
      pincode: pincode.text.trim(),
      isDefault: makePrimary.value,
    );
    try {
      final saved = isEdit ? await _session.updateAddress(address) : await _session.saveAddress(address, makePrimary: makePrimary.value);
      if (isEdit && makePrimary.value && !(existing?.isDefault ?? false)) await _session.setPrimaryAddress(saved);
      Get.back(result: saved);
      final where = saved.shortLine.isEmpty ? saved.fullLine : saved.shortLine;
      AppSnackbar.success(isEdit ? 'Address updated' : 'Address saved', where);
    } on ApiException catch (e) {
      AppSnackbar.error('Could not save address', e.message);
    } catch (e) {
      AppSnackbar.error('Could not save address', e.toString());
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    for (final c in [house, building, street, area, landmark, city, state, country, pincode, receiverName, receiverMobile, customLabel]) {
      c.dispose();
    }
    pincode.removeListener(_onPincodeChanged);
    scrollController.dispose();
    super.onClose();
  }
}
