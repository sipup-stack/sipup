import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';

import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/data/repositories/order_repository.dart';
import 'package:sipup_app/screens/customer/shell/customer_shell_controller.dart';

class RateOrderController extends GetxController {
  final _orders = OrderRepository.to;

  static const feedbackTags = [
    'On time',
    'Sealed bottle',
    'Polite rider',
    'Late delivery',
    'Damaged bottle',
  ];

  late final CustomerOrder order;
  final riderRating = 0.obs;
  final supplierRating = 0.obs;
  final selectedTags = <int>{}.obs;
  final commentController = TextEditingController();
  final isSubmitting = false.obs;

  bool get canSubmit => riderRating.value > 0 && supplierRating.value > 0;

  @override
  void onInit() {
    super.onInit();
    order = Get.arguments as CustomerOrder;
  }

  void toggleTag(int index) {
    if (selectedTags.contains(index)) {
      selectedTags.remove(index);
    } else {
      selectedTags.add(index);
    }
  }

  Future<void> submit() async {
    if (!canSubmit) {
      AppSnackbar.error('Rating needed', 'Please rate both the delivery partner and supplier.');
      return;
    }
    if (isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _orders.rate(
        order.orderId,
        riderRating: riderRating.value,
        supplierRating: supplierRating.value,
        tags: [for (final i in selectedTags) feedbackTags[i]],
        comment: commentController.text,
      );
      AppSnackbar.success('Thank you!', 'Your feedback helps keep SipUp quality high.');
      CustomerShellController.openTab(CustomerShellController.homeTab);
    } on ApiException catch (e) {
      AppSnackbar.error('Could not submit rating', e.message);
    } finally {
      isSubmitting.value = false;
    }
  }

  void reportProblem() => Get.toNamed(Routes.helpSupport, arguments: order.id);

  void skip() => CustomerShellController.openTab(CustomerShellController.homeTab);

  @override
  void onClose() {
    commentController.dispose();
    super.onClose();
  }
}
