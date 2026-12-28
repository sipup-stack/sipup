import 'package:get/get.dart';

import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/subscription.dart';
import 'package:sipup_app/data/repositories/catalog_repository.dart';
import 'package:sipup_app/data/repositories/subscription_repository.dart';
import 'package:sipup_app/screens/customer/payment/payment_flow.dart';
import 'package:sipup_app/screens/customer/shell/customer_shell_controller.dart';

/// 20L / 5L subscription builder. Rules (client):
/// - Only 5L & 20L, minimum 3 months.
/// - Can money taken as refundable deposit while placing the order.
/// - Delivered directly by the local supplier, managed through the app.
class SubscriptionPlanController extends GetxController {
  final _catalog = CatalogRepository.to;
  final _subscriptions = SubscriptionRepository.to;

  static const durations = [3, 6, 12];
  static const timeSlots = ['7–9 AM', '9 AM–12 PM', '5–8 PM'];

  final state = ViewState.loading.obs;
  final errorMessage = ''.obs;
  final suppliers = <WaterSupplier>[].obs;
  final selectedSupplier = Rxn<WaterSupplier>();

  final canType = CanType.can20L.obs;
  final units = 2.obs;
  final frequency = DeliveryFrequency.alternateDays.obs;
  final slotIndex = 0.obs;
  final months = AppConstants.minSubscriptionMonths.obs;

  // ---------------- Derived bill ----------------
  int get pricePerUnit =>
      selectedSupplier.value?.priceFor(canType.value, months.value) ?? 0;
  int get deliveries => frequency.value.deliveriesIn(months.value);
  int get totalUnits => deliveries * units.value;
  int get waterAmount => totalUnits * pricePerUnit;
  int get deposit => canType.value.depositPerUnit * units.value;
  int get total => waterAmount + deposit;

  int savingPercent(int duration) {
    final supplier = selectedSupplier.value;
    if (supplier == null) return 0;
    final base = supplier.priceFor(canType.value, durations.first);
    final price = supplier.priceFor(canType.value, duration);
    if (base == 0) return 0;
    return ((base - price) * 100 / base).round();
  }

  @override
  void onInit() {
    super.onInit();
    final preselected = Get.arguments;
    load(preselected is WaterSupplier ? preselected : null);
  }

  Future<void> load([WaterSupplier? preselected]) async {
    state.value = ViewState.loading;
    try {
      final address = SessionService.to.selectedAddress;
      suppliers.assignAll(await _catalog.subscriptionSuppliers(pincode: SessionService.isValidPincode(address.pincode) ? address.pincode : null));
      selectedSupplier.value =
          suppliers.firstWhereOrNull((s) => s.id == preselected?.id) ??
              (suppliers.isEmpty ? null : suppliers.first);
      state.value = suppliers.isEmpty ? ViewState.empty : ViewState.success;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      state.value = ViewState.error;
    }
  }

  void changeUnits(int delta) {
    final next = units.value + delta;
    if (next < 1 || next > 20) return;
    units.value = next;
  }

  Future<void> subscribe() async {
    final supplier = selectedSupplier.value;
    if (supplier == null) {
      AppSnackbar.error('Select supplier', 'Please choose a nearby supplier.');
      return;
    }

    if (pricePerUnit == 0) {
      AppSnackbar.error('Not available', '${supplier.name} has no ${canType.value.shortLabel} plan yet.');
      return;
    }
    final address = SessionService.to.selectedAddress;
    if (address.isEmpty) {
      AppSnackbar.error('Address needed', 'Please add a delivery address from Home first.');
      return;
    }

    final type = canType.value;
    final count = units.value;
    final every = frequency.value;
    final plan = months.value;
    final slot = timeSlots[slotIndex.value];

    await PaymentFlow.start(
      amount: total,
      purpose: 'Water subscription',
      createOrder: (method) async {
        final checkout = await _subscriptions.create(
          supplierId: supplier.id,
          canType: type,
          units: count,
          frequency: every,
          months: plan,
          timeSlot: slot,
          paymentMethod: method.apiName,
          address: address,
        );
        return checkout.payment;
      },
      onSuccess: (verification) {
        final subscription = verification.subscription;
        if (subscription != null) _subscriptions.active.value = subscription;
        return PaymentSuccessInfo(
          title: 'Subscription Active!',
          message: '$count × ${type.shortLabel}, ${every.label.toLowerCase()} from ${supplier.name}.',
          reference: '#${subscription?.id ?? verification.gatewayOrderId}',
          primaryLabel: 'View My Subscription',
          onPrimary: () =>
              CustomerShellController.openTab(CustomerShellController.subscriptionTab),
        );
      },
    );
  }
}
