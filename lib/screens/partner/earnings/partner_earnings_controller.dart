import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/partner_models.dart';
import 'package:sipup_app/data/repositories/partner_repository.dart';

class PartnerEarningsController extends GetxController {
  final _repo = PartnerRepository.to;

  final state = ViewState.loading.obs;
  final errorMessage = ''.obs;
  final earnings = const PartnerEarnings().obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      earnings.value = await _repo.earnings();
      state.value = ViewState.success;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      state.value = ViewState.error;
    }
  }
}
