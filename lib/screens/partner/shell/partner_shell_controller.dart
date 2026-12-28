import 'package:get/get.dart';

/// Bottom-tab state of the Delivery Partner app.
class PartnerShellController extends GetxController {
  static PartnerShellController get to => Get.find<PartnerShellController>();

  static const int homeTab = 0;
  static const int earningsTab = 1;
  static const int historyTab = 2;
  static const int accountTab = 3;

  final currentIndex = 0.obs;

  void changeTab(int index) => currentIndex.value = index;
}
