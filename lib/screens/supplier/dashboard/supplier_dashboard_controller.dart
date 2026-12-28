import 'dart:async';

import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/screens/supplier/products/add_product_sheet.dart';

import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/payment_service.dart';
import 'package:sipup_app/core/services/realtime_service.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/repositories/account_repository.dart';
import 'package:sipup_app/data/repositories/payment_repository.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';

/// Loads supplier data once for the whole shell and owns shop-level actions
/// (open/close, ₹299 promotion). Other tabs read the same repository lists.
///
/// New orders and status changes arrive over Socket.IO (`order:status` in the
/// supplier's room) and refresh the lists without pull-to-refresh.
class SupplierDashboardController extends GetxController {
  final repo = SupplierRepository.to;

  final state = ViewState.loading.obs;
  final errorMessage = ''.obs;
  final isPayingPromotion = false.obs;

  StreamSubscription<OrderStatusEvent>? _live;
  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    load();
    AccountRepository.to.refreshUnread();
    _live = RealtimeService.to.statuses.listen((_) {
      // Several events can arrive together → refresh once.
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 800), _refreshQuietly);
    });
  }

  Future<void> load({bool force = false}) async {
    if (!force) state.value = ViewState.loading;
    try {
      await repo.load(force: force);
      state.value = ViewState.success;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      if (!force) state.value = ViewState.error;
      if (force) AppSnackbar.error('Could not refresh', e.message);
    }
  }

  Future<void> refreshData() => load(force: true);

  Future<void> _refreshQuietly() async {
    try {
      await Future.wait([repo.loadOrders(), repo.loadDashboard()]);
    } on ApiException catch (_) {
      // Next event or pull-to-refresh will try again.
    }
  }

  Future<void> toggleShop(bool open) async {
    if (!open) {
      final confirmed = await AppDialogs.confirm(
        title: 'Close shop?',
        message: 'Customers won\'t see your shop until you open it again. '
            'Accepted orders still need to be completed.',
        confirmText: 'Close shop',
        destructive: true,
      );
      if (!confirmed) return;
    }
    try {
      await repo.setShopOpen(open);
      AppSnackbar.info(
        open ? 'Shop is open' : 'Shop closed',
        open ? 'You will start receiving orders.' : 'New orders are paused.',
      );
    } on ApiException catch (e) {
      AppSnackbar.error('Could not update shop', e.message);
    }
  }

  Future<void> buyPromotion() async {
    if (repo.isPromoted || isPayingPromotion.value) return;
    final confirmed = await AppDialogs.confirm(
      title: 'Promote your shop',
      message: 'Show your shop at the top for customers nearby for 30 days '
          'for ₹${AppConstants.supplierPromotion}.',
      confirmText: 'Pay ₹${AppConstants.supplierPromotion}',
    );
    if (!confirmed) return;

    isPayingPromotion.value = true;
    try {
      final order = await repo.startPromotionPayment(paymentMethod: PaymentMethod.upi.apiName);
      final gateway = await PaymentService.to.open(
        order: order,
        method: PaymentMethod.upi,
        purpose: 'Supplier promotion',
      );
      final verification = await PaymentRepository.to.verify(
        gatewayOrderId: order.gatewayOrderId,
        response: gateway,
      );
      if (verification.result == PaymentResult.success) {
        await repo.loadDashboard();
        AppSnackbar.success('Promotion active', 'Your shop is now featured for 30 days.');
      } else if (verification.result == PaymentResult.pending) {
        AppSnackbar.info('Payment pending', 'We will activate the promotion once your bank confirms.');
      } else {
        AppSnackbar.error('Payment not completed', 'Please try again.');
      }
    } on ApiException catch (e) {
      AppSnackbar.error('Could not start payment', e.message);
    } finally {
      isPayingPromotion.value = false;
    }
  }

  // ---- Quick actions & banners ----
  void addProduct() => AddProductSheet.show();
  void openStock() => Get.toNamed(Routes.supplierStock);
  void openPayouts() => Get.toNamed(Routes.supplierPayouts);
  void openReports() => Get.toNamed(Routes.supplierReports);

  void openBanner(AppBanner banner) {
    final link = banner.link.trim();
    if (link.startsWith('http')) {
      launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
    } else if (link == 'stock' || link == 'products') {
      openStock();
    } else if (link == 'payouts') {
      openPayouts();
    } else if (link == 'subscription') {
      Get.toNamed(Routes.supplierShopSettings);
    }
  }

  @override
  void onClose() {
    _live?.cancel();
    _debounce?.cancel();
    super.onClose();
  }
}
