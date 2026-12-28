import 'package:get/get.dart';

/// Bottom-tab state of the supplier app.
class SupplierShellController extends GetxController {
  static SupplierShellController get to => Get.find<SupplierShellController>();

  static const int dashboardTab = 0;
  static const int ordersTab = 1;
  static const int productsTab = 2;
  static const int accountTab = 3;

  final currentIndex = 0.obs;

  void changeTab(int index) => currentIndex.value = index;
}
