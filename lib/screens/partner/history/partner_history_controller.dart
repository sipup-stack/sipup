import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/partner_models.dart';
import 'package:sipup_app/data/repositories/partner_repository.dart';

class PartnerHistoryController extends GetxController {
  final _repo = PartnerRepository.to;

  final state = ViewState.loading.obs;
  final errorMessage = ''.obs;
  final orders = <PartnerOrder>[].obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      orders.assignAll(await _repo.history());
      state.value = orders.isEmpty ? ViewState.empty : ViewState.success;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      state.value = ViewState.error;
    }
  }
}
