import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';

class SupplierOrdersController extends GetxController {
  final repo = SupplierRepository.to;

  static const tabs = ['New', 'Active', 'Done'];
  static const kindFilters = ['All', 'Retail', '20L Subscription', 'Bulk'];

  final tabIndex = 0.obs;
  final kindIndex = 0.obs;

  Future<void> refreshData() async {
    try {
      await repo.loadOrders();
    } on ApiException catch (e) {
      AppSnackbar.error('Could not refresh', e.message);
    }
  }

  int countFor(int tab) => repo.orders.where((o) => _matchesTab(o, tab)).length;

  /// Orders of the selected tab + type filter (reactive: reads repo.orders).
  List<SupplierOrder> get visible {
    final kind = kindIndex.value == 0 ? null : SupplierOrderKind.values[kindIndex.value - 1];
    return repo.orders
        .where((o) => _matchesTab(o, tabIndex.value) && (kind == null || o.kind == kind))
        .toList();
  }

  bool _matchesTab(SupplierOrder order, int tab) {
    switch (tab) {
      case 0:
        return order.status.isNew;
      case 1:
        return order.status.isActive;
      default:
        return order.status.isClosed;
    }
  }

  String get emptyTitle {
    switch (tabIndex.value) {
      case 0:
        return 'No new orders';
      case 1:
        return 'Nothing in progress';
      default:
        return 'No completed orders yet';
    }
  }
}
