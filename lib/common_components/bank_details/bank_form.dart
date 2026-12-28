import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/core/services/media_picker_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/bank_info.dart';

/// State of the bank section (supplier + delivery partner, signup + settings).
/// Create it in the screen's controller and call [dispose] in `onClose`.
class BankForm {
  final formKey = GlobalKey<FormState>();
  final accountName = TextEditingController();
  final accountNumber = TextEditingController();
  final confirmNumber = TextEditingController();
  final ifsc = TextEditingController();
  final bankName = TextEditingController();
  final branchName = TextEditingController();
  final mobile = TextEditingController();
  final upiId = TextEditingController();

  /// Newly picked cancelled cheque.
  final cheque = Rxn<PickedMedia>();

  /// Already saved on the server (settings): masked number and cheque.
  final savedAccount = ''.obs;
  final hasSavedCheque = false.obs;

  void fill(BankInfo bank) {
    accountName.text = bank.accountName;
    ifsc.text = bank.ifsc;
    bankName.text = bank.bankName;
    branchName.text = bank.branchName;
    mobile.text = bank.mobile;
    upiId.text = bank.upiId;
    accountNumber.clear();
    confirmNumber.clear();
    cheque.value = null;
    savedAccount.value = bank.accountNumber;
    hasSavedCheque.value = (bank.cancelledCheque ?? '').isNotEmpty;
  }

  Future<void> pickCheque() async {
    final file = await MediaPickerService.pick(title: 'Cancelled cheque');
    if (file != null) cheque.value = file;
  }

  /// Shows what is wrong and returns false when something is missing.
  bool validate() {
    if (!(formKey.currentState?.validate() ?? false)) {
      AppSnackbar.error('Bank details', 'Please check your bank details. SipUp sends your earnings to this account.');
      return false;
    }
    if (cheque.value == null && !hasSavedCheque.value) {
      AppSnackbar.error('Cancelled cheque', 'Please add a photo or PDF of a cancelled cheque.');
      return false;
    }
    return true;
  }

  /// Form fields the API expects. An empty account number keeps the saved one.
  Map<String, Object?> get fields {
    String? v(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    return {
      'bankAccountName': v(accountName),
      'bankAccountNumber': v(accountNumber),
      'bankIfsc': v(ifsc)?.toUpperCase(),
      'bankName': v(bankName),
      'bankBranchName': v(branchName),
      'bankMobile': v(mobile),
      'upiId': v(upiId),
    };
  }

  Map<String, UploadFile?> get files {
    final file = cheque.value;
    return {'cancelledCheque': file == null ? null : UploadFile(file.path, fileName: file.name)};
  }

  void dispose() {
    for (final c in [accountName, accountNumber, confirmNumber, ifsc, bankName, branchName, mobile, upiId]) {
      c.dispose();
    }
  }
}
