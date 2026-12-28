import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/bank_details/bank_details_fields.dart';
import 'package:sipup_app/common_components/bank_details/bank_form.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/validators.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/screens/supplier/widgets/service_pincodes_field.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Shop settings: contact, address + delivery pincodes (no GPS), bank details,
/// 20L subscription toggle and prices.
class ShopSettingsController extends GetxController {
  final _repo = SupplierRepository.to;
  final state = ViewState.loading.obs;
  final error = ''.obs;
  final isSaving = false.obs;

  final shopName = TextEditingController();
  final email = TextEditingController();
  final addressLine = TextEditingController();
  final area = TextEditingController();
  final city = TextEditingController();
  final pincode = TextEditingController();
  final servicePincodes = <String>[].obs;
  final offersSubscription = false.obs;
  final prices = {3: TextEditingController(), 6: TextEditingController(), 12: TextEditingController()};
  final ownerName = TextEditingController();
  final gstin = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final bank = BankForm();
  final documents = <String, String>{}.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      final p = await _repo.profile();
      shopName.text = p.shopName;
      email.text = p.email;
      addressLine.text = p.addressLine;
      area.text = p.area;
      city.text = p.city;
      pincode.text = p.pincode;
      servicePincodes.assignAll(p.servicePincodes.where((x) => x != p.pincode));
      offersSubscription.value = p.offersSubscription;
      ownerName.text = p.ownerName;
      gstin.text = p.gstin;
      bank.fill(p.bank);
      documents.assignAll(p.documents);
      for (final e in prices.entries) {
        e.value.text = p.can20LPrices[e.key]?.toString() ?? '';
      }
      state.value = ViewState.success;
    } on ApiException catch (e) {
      error.value = e.message;
      state.value = ViewState.error;
    }
  }

  Future<void> save() async {
    if (isSaving.value) return;
    if (!(formKey.currentState?.validate() ?? true)) {
      AppSnackbar.error('Shop details', 'Please check the name and GSTIN.');
      return;
    }
    if (!bank.validate()) return;
    isSaving.value = true;
    try {
      await _repo.updateShop({
        'shopName': shopName.text.trim(),
        'email': email.text.trim(),
        'addressLine': addressLine.text.trim(),
        'area': area.text.trim(),
        'city': city.text.trim(),
        'pincode': pincode.text.trim(),
        'servicePincodes': servicePincodes.where((p) => p != pincode.text.trim()).toList(),
        'offersSubscription': offersSubscription.value,
        'ownerName': ownerName.text.trim(),
        'gstin': gstin.text.trim().toUpperCase(),
      });
      await _repo.updateBank(bank.fields, bank.files);
      if (offersSubscription.value) {
        final table = <int, int>{};
        for (final e in prices.entries) {
          final v = int.tryParse(e.value.text.trim());
          if (v != null && v > 0) table[e.key] = v;
        }
        if (table.isNotEmpty) await _repo.saveSubscriptionPrices(table);
      }
      _repo.loadDashboard().ignore();
      Get.back<void>();
      AppSnackbar.success('Saved', 'Shop settings updated');
    } on ApiException catch (e) {
      AppSnackbar.error('Could not save', e.message);
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    for (final c in [shopName, email, addressLine, area, city, pincode, ownerName, gstin, ...prices.values]) {
      c.dispose();
    }
    bank.dispose();
    super.onClose();
  }
}

class ShopSettingsScreen extends GetView<ShopSettingsController> {
  const ShopSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() => AppScaffold(
          header: const AppHeader(title: 'Shop settings'),
          bottomBar: controller.state.value == ViewState.success
              ? BottomActionBar(children: [
                  GradientButton(
                    text: 'Save settings',
                    icon: Icons.save_outlined,
                    isLoading: controller.isSaving.value,
                    onPressed: controller.isSaving.value ? null : controller.save,
                  ),
                ])
              : null,
          children: controller.state.value != ViewState.success
              ? [StateView(state: controller.state.value, onRetry: controller.load, errorMessage: controller.error.value, builder: (_) => const SizedBox.shrink())]
              : [
                  const SectionTitle('Shop details'),
                  LabeledTextField(label: 'Business / plant name', hint: '', controller: controller.shopName, icon: Icons.storefront_outlined),
                  Form(
                    key: controller.formKey,
                    child: Column(children: [
                      LabeledTextField(
                        label: 'Owner full name (as on Aadhaar)',
                        hint: 'First and last name',
                        controller: controller.ownerName,
                        icon: Icons.person_outline,
                        textCapitalization: TextCapitalization.words,
                        validator: Validators.fullName,
                      ),
                      SizedBox(height: 14.h),
                      LabeledTextField(
                        label: 'GSTIN',
                        hint: '15-character GST number, if you have one',
                        controller: controller.gstin,
                        icon: Icons.receipt_outlined,
                        isRequired: false,
                        isOptional: true,
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: [LengthLimitingTextInputFormatter(15), UpperCaseFormatter()],
                        validator: Validators.optionalGstin,
                      ),
                    ]),
                  ),
                  LabeledTextField(label: 'Email', hint: '', controller: controller.email, icon: Icons.mail_outline, keyboard: TextInputType.emailAddress),
                  LabeledTextField(label: 'Plot no. / Building / Shop name', hint: '', controller: controller.addressLine),
                  LabeledTextField(label: 'Area / Locality', hint: '', controller: controller.area),
                  Row(children: [
                    Expanded(child: LabeledTextField(label: 'City', hint: '', controller: controller.city)),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: LabeledTextField(
                        label: 'Pincode',
                        hint: '',
                        controller: controller.pincode,
                        keyboard: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                      ),
                    ),
                  ]),
                  const SectionTitle('Delivery pincodes', subtitle: 'Customers of these pincodes see your shop'),
                  AppCard(
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: controller.pincode,
                      builder: (_, value, _) => ServicePincodesField(
                        pincodes: controller.servicePincodes,
                        ownPincode: value.text.trim().length == 6 ? value.text.trim() : '',
                      ),
                    ),
                  ),
                  const SectionTitle('Bank details for payments', subtitle: 'SipUp sends your earnings here'),
                  AppCard(child: BankDetailsFields(form: controller.bank)),
                  if (controller.documents.isNotEmpty) ...[
                    const SectionTitle('My documents', subtitle: 'Submitted for verification'),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: [
                        for (final e in controller.documents.entries)
                          SizedBox(
                            width: 100.w,
                            child: Column(children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12.r),
                                child: e.value.toLowerCase().endsWith('.pdf')
                                    ? Container(height: 80.h, color: ColorsPath.pillBackground, alignment: Alignment.center, child: Icon(Icons.picture_as_pdf, color: ColorsPath.error, size: 30.sp))
                                    : Image.network(e.value, height: 80.h, width: 100.w, fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(height: 80.h, color: ColorsPath.pillBackground)),
                              ),
                              SizedBox(height: 4.h),
                              Text(_docLabel(e.key), textAlign: TextAlign.center, style: TextStyle(fontSize: 10.sp, color: ColorsPath.textSecondary)),
                            ]),
                          ),
                      ],
                    ),
                  ],
                  const SectionTitle('20L can subscription'),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          value: controller.offersSubscription.value,
                          activeTrackColor: ColorsPath.primary,
                          onChanged: (v) => controller.offersSubscription.value = v,
                          title: Text('I give 20L can subscriptions', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800)),
                          subtitle: Text('Your own staff delivers subscription cans', style: TextStyle(fontSize: 11.sp)),
                        ),
                        if (controller.offersSubscription.value) ...[
                          SizedBox(height: 6.h),
                          Text('Price per 20L can (₹)', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700)),
                          SizedBox(height: 6.h),
                          Row(children: [
                            for (final e in controller.prices.entries) ...[
                              Expanded(
                                child: LabeledTextField(
                                  label: '${e.key} months',
                                  hint: '₹',
                                  controller: e.value,
                                  keyboard: TextInputType.number,
                                  isRequired: false,
                                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                ),
                              ),
                              if (e.key != 12) SizedBox(width: 8.w),
                            ],
                          ]),
                          SizedBox(height: 8.h),
                          const InfoNote('Longer plans usually get a lower price per can.'),
                        ],
                      ],
                    ),
                  ),
                ],
        ));
  }
}

String _docLabel(String key) => const {
      'aadhaarFront': 'Aadhaar front',
      'aadhaarBack': 'Aadhaar back',
      'selfie': 'Owner selfie',
      'shopPhoto': 'Shop photo',
      'shopDocument': 'Shop document',
    }[key] ??
    key;
