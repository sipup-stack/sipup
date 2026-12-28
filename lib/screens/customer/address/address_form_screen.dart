import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/data/models/delivery_address.dart';
import 'package:sipup_app/screens/customer/address/address_form_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Add / edit address, Flipkart style: pincode autofill + full address form.
/// No map: "Use my current location" (optional) fills the fields from GPS.
class AddressFormScreen extends GetView<AddressFormController> {
  const AddressFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorsPath.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppHeader(title: controller.isEdit ? 'Edit address' : 'Add new address'),
            Expanded(
              child: SingleChildScrollView(
                controller: controller.scrollController,
                padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _pincodeNote(),
                    SizedBox(height: 14.h),
                    Obx(() => Form(
                          key: controller.formKey,
                          autovalidateMode: controller.autoValidate.value ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
                          child: _fields(),
                        )),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(children: [
        Obx(() => GradientButton(
              text: controller.isEdit ? 'Update address' : 'Save address',
              icon: Icons.check_circle_outline,
              isLoading: controller.isSaving.value,
              onPressed: controller.isSaving.value ? null : controller.save,
            )),
      ]),
    );
  }

  // ---------------------------------------------------------------------------
  // Address fields
  // ---------------------------------------------------------------------------

  /// No map: everything works on pincode + full address.
  Widget _pincodeNote() {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(color: ColorsPath.pillBackground, borderRadius: BorderRadius.circular(14.r)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.local_shipping_outlined, size: 18.sp, color: ColorsPath.primary),
        SizedBox(width: 8.w),
        Expanded(
          child: Text(
            'Enter your pincode first. Shops and delivery partners are matched by pincode. '
            'Add a landmark so the delivery partner finds your door easily.',
            style: TextStyle(fontSize: 11.sp, color: ColorsPath.textSecondary, height: 1.35),
          ),
        ),
      ]),
    );
  }

  /// Under the pincode: spinner / "Gariyaband, Chhattisgarh" / error.
  Widget _pincodeHint() {
    return Obx(() {
      final busy = controller.pincodeBusy.value;
      final msg = controller.pincodeMessage.value;
      final failed = controller.pincodeFailed.value;
      if (!busy && msg.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.only(top: 6.h, left: 2.w),
        child: Row(children: [
          if (busy)
            SizedBox(width: 12.sp, height: 12.sp, child: const CircularProgressIndicator(strokeWidth: 2))
          else
            Icon(failed ? Icons.info_outline : Icons.check_circle, size: 14.sp, color: failed ? ColorsPath.warningText : ColorsPath.success),
          SizedBox(width: 6.w),
          Expanded(
            child: Text(busy ? 'Checking pincode…' : msg,
                style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w600, color: failed ? ColorsPath.warningText : ColorsPath.textSecondary)),
          ),
        ]),
      );
    });
  }

  /// Post-office area names for the pincode: tap to fill "Area / Locality".
  Widget _areaSuggestions() {
    return Obx(() {
      final options = controller.areaOptions.toList();
      if (options.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.only(top: 8.h),
        child: Wrap(
          spacing: 8.w,
          runSpacing: 6.h,
          children: [
            for (final name in options.take(8))
              ActionChip(
                label: Text(name, style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w600, color: ColorsPath.primary)),
                backgroundColor: ColorsPath.pillBackground,
                side: BorderSide.none,
                visualDensity: VisualDensity.compact,
                onPressed: () => controller.pickArea(name),
              ),
          ],
        ),
      );
    });
  }

  Widget _fields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Address details'),
        SizedBox(height: 10.h),
        LabeledTextField(
          label: 'Pincode',
          hint: '6-digit pincode',
          controller: controller.pincode,
          icon: Icons.markunread_mailbox_outlined,
          keyboard: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          validator: controller.pincodeValidator,
        ),
        _pincodeHint(),
        SizedBox(height: 12.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: LabeledTextField(
                label: 'City',
                hint: 'Raipur',
                controller: controller.city,
                textCapitalization: TextCapitalization.words,
                validator: (v) => controller.requiredText(v, 'Enter city'),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: LabeledTextField(
                label: 'State',
                hint: 'Chhattisgarh',
                controller: controller.state,
                textCapitalization: TextCapitalization.words,
                validator: (v) => controller.requiredText(v, 'Enter state'),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        LabeledTextField(
          label: 'House / Flat / Building no.',
          hint: 'e.g. B-12, 2nd floor',
          controller: controller.house,
          icon: Icons.home_outlined,
          textCapitalization: TextCapitalization.words,
          validator: (v) => controller.requiredText(v, 'Enter house / flat number'),
        ),
        SizedBox(height: 12.h),
        LabeledTextField(
          label: 'Apartment / Building name',
          hint: 'e.g. Green Valley Apartments',
          controller: controller.building,
          icon: Icons.apartment_outlined,
          isRequired: false,
          isOptional: true,
          textCapitalization: TextCapitalization.words,
        ),
        SizedBox(height: 12.h),
        LabeledTextField(
          label: 'Street / Road',
          hint: 'e.g. Avanti Vihar Road',
          controller: controller.street,
          icon: Icons.signpost_outlined,
          isRequired: false,
          isOptional: true,
          textCapitalization: TextCapitalization.words,
        ),
        SizedBox(height: 12.h),
        LabeledTextField(
          label: 'Area / Locality / Village',
          hint: 'e.g. Shankar Nagar',
          controller: controller.area,
          icon: Icons.map_outlined,
          textCapitalization: TextCapitalization.words,
          validator: (v) => controller.requiredText(v, 'Enter area / locality'),
        ),
        _areaSuggestions(),
        SizedBox(height: 12.h),
        LabeledTextField(
          label: 'Landmark',
          hint: 'e.g. Near Sai Mandir, opposite school',
          controller: controller.landmark,
          icon: Icons.flag_outlined,
          isRequired: false,
          isOptional: true,
          textCapitalization: TextCapitalization.words,
        ),
        SizedBox(height: 18.h),
        const SectionTitle('Receiver details', subtitle: 'The delivery partner will call this number'),
        SizedBox(height: 10.h),
        LabeledTextField(
          label: 'Receiver name',
          hint: 'Full name',
          controller: controller.receiverName,
          icon: Icons.person_outline,
          isRequired: false,
          isOptional: true,
          textCapitalization: TextCapitalization.words,
        ),
        SizedBox(height: 12.h),
        LabeledTextField(
          label: 'Receiver phone',
          hint: '10-digit mobile',
          controller: controller.receiverMobile,
          prefix: const PhonePrefix(),
          keyboard: TextInputType.phone,
          isRequired: false,
          isOptional: true,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          validator: controller.mobileValidator,
        ),
        SizedBox(height: 18.h),
        const SectionTitle('Save address as'),
        SizedBox(height: 10.h),
        Obx(() => ChipGroup(
              options: DeliveryAddress.labels,
              isSelected: (i) => DeliveryAddress.labels[i] == controller.label.value,
              onTap: (i) => controller.label.value = DeliveryAddress.labels[i],
            )),
        Obx(() => controller.label.value == 'Other'
            ? Padding(
                padding: EdgeInsets.only(top: 10.h),
                child: LabeledTextField(
                  label: '',
                  hint: "Name this place, e.g. Mom's house",
                  controller: controller.customLabel,
                  isRequired: false,
                  textCapitalization: TextCapitalization.sentences,
                ),
              )
            : const SizedBox.shrink()),
        SizedBox(height: 8.h),
        Obx(() => SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: controller.makePrimary.value,
              activeTrackColor: ColorsPath.primary,
              onChanged: (v) => controller.makePrimary.value = v,
              title: Text('Set as primary address', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary)),
              subtitle: Text('Used by default for orders and subscriptions', style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
            )),
      ],
    );
  }
}
