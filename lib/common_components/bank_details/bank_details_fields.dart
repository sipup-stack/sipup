import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/bank_details/bank_form.dart';
import 'package:sipup_app/common_components/document_upload_card/document_upload_card.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/core/utils/validators.dart';

/// Bank details SipUp uses to send the earnings (manual transfer by the admin):
/// holder name, account number, IFSC, bank, branch, bank-linked mobile and a
/// cancelled cheque. Same fields for suppliers and delivery partners.
class BankDetailsFields extends StatelessWidget {
  final BankForm form;

  const BankDetailsFields({super.key, required this.form});

  static final _ifsc = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
  static final _account = RegExp(r'^\d{9,18}$');

  static String? ifscValidator(String? v) {
    final t = (v ?? '').trim().toUpperCase();
    if (t.isEmpty) return 'Enter IFSC code';
    return _ifsc.hasMatch(t) ? null : 'IFSC looks like SBIN0001234';
  }

  static String? accountValidator(String? v, {bool required = true}) {
    final t = (v ?? '').replaceAll(' ', '');
    if (t.isEmpty) return required ? 'Enter account number' : null;
    return _account.hasMatch(t) ? null : 'Account number is 9–18 digits';
  }

  @override
  Widget build(BuildContext context) {
    final gap = SizedBox(height: 10.h);
    final digits = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(18)];
    return Form(
      key: form.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledTextField(
            label: 'Account holder name',
            hint: 'As printed in your passbook',
            controller: form.accountName,
            icon: Icons.person_outline,
            textCapitalization: TextCapitalization.words,
            validator: Validators.requiredField('Enter account holder name'),
          ),
          gap,
          Obx(() {
            final saved = form.savedAccount.value;
            return LabeledTextField(
              label: 'Account number',
              hint: saved.isEmpty ? 'Bank account number' : 'Saved: $saved (type to change)',
              controller: form.accountNumber,
              icon: Icons.account_balance_outlined,
              isRequired: saved.isEmpty,
              keyboard: TextInputType.number,
              inputFormatters: digits,
              validator: (v) => accountValidator(v, required: saved.isEmpty),
            );
          }),
          gap,
          LabeledTextField(
            label: 'Confirm account number',
            hint: 'Type the account number again',
            controller: form.confirmNumber,
            icon: Icons.verified_outlined,
            isRequired: false,
            keyboard: TextInputType.number,
            inputFormatters: digits,
            validator: (v) => (v ?? '').trim() == form.accountNumber.text.trim() ? null : 'Account numbers do not match',
          ),
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LabeledTextField(
                  label: 'IFSC code',
                  hint: 'SBIN0001234',
                  controller: form.ifsc,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [LengthLimitingTextInputFormatter(11), UpperCaseFormatter()],
                  validator: ifscValidator,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: LabeledTextField(
                  label: 'Bank name',
                  hint: 'e.g. SBI',
                  controller: form.bankName,
                  textCapitalization: TextCapitalization.words,
                  validator: Validators.requiredField('Enter bank name'),
                ),
              ),
            ],
          ),
          gap,
          LabeledTextField(
            label: 'Branch name',
            hint: 'e.g. Shankar Nagar, Raipur',
            controller: form.branchName,
            icon: Icons.location_city_outlined,
            textCapitalization: TextCapitalization.words,
            validator: Validators.requiredField('Enter branch name'),
          ),
          gap,
          LabeledTextField.phone(label: 'Mobile number linked to bank', controller: form.mobile),
          gap,
          LabeledTextField(
            label: 'UPI ID',
            hint: 'name@bank',
            controller: form.upiId,
            icon: Icons.qr_code_2,
            isRequired: false,
            isOptional: true,
            keyboard: TextInputType.emailAddress,
          ),
          SizedBox(height: 12.h),
          Obx(() => DocumentUploadCard(
                title: form.hasSavedCheque.value ? 'Change cancelled cheque' : 'Cancelled cheque',
                hint: form.hasSavedCheque.value ? 'Already uploaded. Tap to replace it' : 'Name, account number and IFSC clearly visible',
                icon: Icons.receipt_long_outlined,
                file: form.cheque.value,
                onTap: form.pickCheque,
                height: 120,
              )),
        ],
      ),
    );
  }
}

/// Types capital letters (IFSC, GSTIN).
class UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
