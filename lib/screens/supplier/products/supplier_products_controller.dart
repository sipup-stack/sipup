import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';

class SupplierProductsController extends GetxController {
  final repo = SupplierRepository.to;

  static const filters = ['All', 'Low stock', 'Out of stock', 'Hidden'];

  final filterIndex = 0.obs;

  Future<void> refreshData() => _guard(repo.loadProducts, 'Could not refresh');

  List<SupplierProduct> get visible {
    switch (filterIndex.value) {
      case 1:
        return repo.products.where((p) => p.isLowStock).toList();
      case 2:
        return repo.products.where((p) => p.isOutOfStock).toList();
      case 3:
        return repo.products.where((p) => !p.isActive).toList();
      default:
        return repo.products.toList();
    }
  }

  /// Stock +/- (saved right away; rolled back if the API refuses).
  void changeStock(SupplierProduct product, int delta) {
    final next = product.stock + delta;
    if (next < 0) return;
    _guard(() => repo.updateStock(product.id, next), 'Stock not saved');
  }

  /// Typed stock number (or +/-) saved as the exact value.
  void setStock(SupplierProduct product, int value) =>
      _guard(() => repo.updateStock(product.id, value), 'Stock not saved');

  Future<void> delete(SupplierProduct product) async {
    final ok = await AppDialogs.confirm(title: 'Delete product?', message: product.title, confirmText: 'Delete', destructive: true);
    if (ok) await _guard(() => repo.deleteProduct(product.id), 'Could not delete');
  }

  void toggleActive(SupplierProduct product, bool active) =>
      _guard(() => repo.setProductActive(product.id, active), 'Could not update product');

  Future<void> _guard(Future<void> Function() action, String title) async {
    try {
      await action();
    } on ApiException catch (e) {
      AppSnackbar.error(title, e.message);
    }
  }
}
