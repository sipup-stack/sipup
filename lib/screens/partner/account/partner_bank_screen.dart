import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/bank_details/bank_details_fields.dart';
import 'package:sipup_app/common_components/bank_details/bank_form.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/repositories/partner_repository.dart';

/// Delivery partner → Account → Bank details (where SipUp sends the earnings).
class PartnerBankController extends GetxController {
  final bank = BankForm();
  final isSaving = false.obs;

  @override
  void onInit() {
    super.onInit();
    final saved = PartnerRepository.to.profile.value?.bank;
    if (saved != null) bank.fill(saved);
  }

  Future<void> save() async {
    if (isSaving.value || !bank.validate()) return;
    isSaving.value = true;
    try {
      await PartnerRepository.to.updateBank(bank.fields, bank.files);
      Get.back<void>();
      AppSnackbar.success('Saved', 'Bank details updated');
    } on ApiException catch (e) {
      AppSnackbar.error('Could not save', e.message);
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    bank.dispose();
    super.onClose();
  }
}

class PartnerBankScreen extends GetView<PartnerBankController> {
  const PartnerBankScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      header: const AppHeader(title: 'Bank details', subtitle: 'SipUp sends your earnings here'),
      bottomBar: BottomActionBar(children: [
        Obx(() => GradientButton(
              text: 'Save bank details',
              icon: Icons.save_outlined,
              isLoading: controller.isSaving.value,
              onPressed: controller.save,
            )),
      ]),
      children: [
        AppCard(child: BankDetailsFields(form: controller.bank)),
        const InfoNote(
          'Your account number is stored securely and only shown in full to the SipUp payments team.',
          tone: BadgeTone.neutral,
          icon: Icons.lock_outline,
        ),
      ],
    );
  }
}
