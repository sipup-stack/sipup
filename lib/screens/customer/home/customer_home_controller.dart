import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/data/models/product.dart';
import 'package:sipup_app/data/models/subscription.dart';
import 'package:sipup_app/data/repositories/account_repository.dart';
import 'package:sipup_app/data/repositories/catalog_repository.dart';
import 'package:sipup_app/data/repositories/order_repository.dart';
import 'package:sipup_app/data/repositories/subscription_repository.dart';
import 'package:sipup_app/screens/customer/shell/customer_shell_controller.dart';

/// Customer Home: shops that deliver to the active pincode (selected address or
/// a pincode the customer typed). No GPS / maps. One call to `GET /catalog/home`.
class CustomerHomeController extends GetxController {
  final _catalog = CatalogRepository.to;
  final _orders = OrderRepository.to;
  final _subscriptions = SubscriptionRepository.to;
  final _session = SessionService.to;

  final state = ViewState.loading.obs;
  final errorMessage = ''.obs;

  final serviceability = Serviceability.unknown.obs;
  final demoLocation = false.obs;
  final banners = <AppBanner>[].obs;
  final brands = <BrandChip>[].obs;
  final products = <Product>[].obs;
  final suppliers = <WaterSupplier>[].obs;
  final _activeOrder = Rxn<CustomerOrder>();
  final _lastDelivered = Rxn<CustomerOrder>();

  /// Pincode the feed was loaded for (shown in the strip).
  final loadedPincode = ''.obs;

  Worker? _addressWorker;

  CustomerOrder? get activeOrder =>
      _orders.orders.firstWhereOrNull((o) => o.status.isTrackable) ??
      (_activeOrder.value?.status.isTrackable ?? false ? _activeOrder.value : null);

  CustomerOrder? get lastDelivered =>
      _orders.orders.firstWhereOrNull((o) => o.type == OrderType.retail && o.status == OrderStatus.delivered) ??
      _lastDelivered.value;

  bool get _showingTypedPincode => _session.usePincodeOnly.value || _session.selectedAddress.isEmpty;

  /// Address bar text: the selected saved address, else the typed pincode.
  String get locationTitle {
    final pin = _session.activePincode;
    if (!_showingTypedPincode) return _session.selectedAddress.label;
    return pin.isEmpty ? 'Enter your pincode' : 'Pincode $pin';
  }

  String get locationLine {
    final a = _session.selectedAddress;
    if (!_showingTypedPincode) return a.shortLine.isEmpty ? a.fullLine : a.shortLine;
    return _session.activePincode.isEmpty ? 'Tap to see shops that deliver to you' : 'Add your full address at checkout';
  }

  @override
  void onInit() {
    super.onInit();
    load();
    // Different address / pincode → different shops.
    _addressWorker = everAll([_session.selectedAddressIndex, _session.usePincodeOnly, _session.browsePincode], (_) => load());
    AccountRepository.to.refreshUnread();
  }

  Future<void> load() async {
    if (products.isEmpty) state.value = ViewState.loading;
    try {
      final pin = _session.activePincode;
      final feed = await _catalog.home(pincode: pin.isEmpty ? null : pin);
      loadedPincode.value = feed.pincode.isNotEmpty ? feed.pincode : pin;
      serviceability.value = feed.serviceability;
      demoLocation.value = feed.demoLocation;
      banners.assignAll(feed.banners);
      brands.assignAll(feed.brands);
      products.assignAll(feed.readyToCart);
      suppliers.assignAll(feed.subscriptionSuppliers);
      _activeOrder.value = feed.activeOrder;
      _lastDelivered.value = feed.lastDelivered;
      if (feed.activeSubscription != null) _subscriptions.active.value = feed.activeSubscription;
      if (feed.activeOrder != null) _orders.upsert(feed.activeOrder!);
      state.value = ViewState.success;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      state.value = ViewState.error;
    }
  }

  Future<void> refreshAll() => load();

  void openCatalog({String? brand}) => Get.toNamed(Routes.catalog, arguments: brand);

  void openSubscription([WaterSupplier? supplier]) => supplier == null
      ? Get.toNamed(Routes.exploreSubscriptions)
      : Get.toNamed(Routes.subscriptionPlan, arguments: supplier);

  /// Banner link from the admin panel.
  void openBanner(AppBanner banner) {
    final link = banner.link.trim();
    if (link.startsWith('http')) {
      launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
    } else if (link.startsWith('brand:')) {
      openCatalog(brand: link.substring(6));
    } else if (link == 'subscription') {
      Get.find<CustomerShellController>().changeTab(CustomerShellController.subscriptionTab);
    } else {
      openCatalog();
    }
  }

  @override
  void onClose() {
    _addressWorker?.dispose();
    super.onClose();
  }
}
