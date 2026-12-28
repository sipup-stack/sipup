import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';

/// Order actions shared by the Dashboard "New orders" list and the Orders tab.
class SupplierOrderActions {
  SupplierOrderActions._();

  static SupplierRepository get _repo => SupplierRepository.to;

  static Future<void> accept(SupplierOrder order) => _run(() async {
        await _repo.accept(order);
        AppSnackbar.success(
          'Order accepted',
          order.kind == SupplierOrderKind.subscription
              ? 'Deliver #${order.id} and mark it delivered.'
              : 'Pack #${order.id} and mark it ready for pickup.',
        );
      });

  static Future<void> reject(SupplierOrder order) async {
    final confirmed = await AppDialogs.confirm(
      title: 'Cannot fulfil this order?',
      message: 'Use this only if the items are out of stock. The order is cancelled and the customer is refunded.',
      confirmText: 'Cancel order',
      destructive: true,
    );
    if (!confirmed) return;
    await _run(() async {
      await _repo.reject(order);
      AppSnackbar.info('Order cancelled', '#${order.id} is cancelled. The customer will be refunded.');
    });
  }

  static Future<void> markReady(SupplierOrder order) => _run(() async {
        await _repo.markReady(order);
        AppSnackbar.success('Ready for pickup', 'The assigned delivery partner will collect #${order.id}.');
      });

  /// 20L subscription cans are delivered by the supplier.
  static Future<void> markDelivered(SupplierOrder order) => _run(() async {
        await _repo.markSubscriptionDelivered(order);
        AppSnackbar.success('Delivered', 'Delivery for #${order.id} recorded.');
      });

  /// Map: where the order goes and where the delivery partner is.
  static void track(SupplierOrder order) => Get.toNamed(Routes.supplierOrderTracking, arguments: order);

  static Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on ApiException catch (e) {
      AppSnackbar.error('Action failed', e.message);
      // The order may have changed meanwhile (e.g. cancelled) → resync.
      await _repo.loadOrders().catchError((_) {});
    }
  }
}
