import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';

/// Bottom-tab state of the customer app.
class CustomerShellController extends GetxController {
  static const int homeTab = 0;
  static const int ordersTab = 1;
  static const int subscriptionTab = 2;
  static const int accountTab = 3;

  final currentIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is int) currentIndex.value = args;
  }

  void changeTab(int index) => currentIndex.value = index;

  /// Go back to the customer shell (from any nested screen) on [tab].
  static void openTab(int tab) {
    if (Get.isRegistered<CustomerShellController>()) {
      Get.until((route) => route.settings.name == Routes.customerShell);
      Get.find<CustomerShellController>().changeTab(tab);
    } else {
      Get.offAllNamed(Routes.customerShell, arguments: tab);
    }
  }
}
