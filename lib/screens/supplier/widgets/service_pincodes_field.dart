import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// "Pincodes you deliver to": the shop's own pincode (always) + extra ones.
/// Customers of these pincodes see the shop.
class ServicePincodesField extends StatefulWidget {
  final RxList<String> pincodes;
  final String ownPincode;
  final int max;

  const ServicePincodesField({super.key, required this.pincodes, required this.ownPincode, this.max = 15});

  @override
  State<ServicePincodesField> createState() => _ServicePincodesFieldState();
}

class _ServicePincodesFieldState extends State<ServicePincodesField> {
  final _input = TextEditingController();
  static final _re = RegExp(r'^[1-9]\d{5}$');

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _add() {
    final pin = _input.text.trim();
    if (!_re.hasMatch(pin)) {
      AppSnackbar.error('Pincode', 'Enter a valid 6-digit pincode.');
      return;
    }
    if (pin == widget.ownPincode || widget.pincodes.contains(pin)) {
      _input.clear();
      return;
    }
    if (widget.pincodes.length + 1 >= widget.max) {
      AppSnackbar.error('Limit reached', 'You can deliver to up to ${widget.max} pincodes.');
      return;
    }
    widget.pincodes.add(pin);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: LabeledTextField(
                label: 'Other pincodes you deliver to',
                hint: 'e.g. 492004',
                controller: _input,
                icon: Icons.add_location_alt_outlined,
                isOptional: true,
                keyboard: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              ),
            ),
            SizedBox(width: 8.w),
            Padding(
              padding: EdgeInsets.only(bottom: 2.h),
              child: FilledButton(
                onPressed: _add,
                style: FilledButton.styleFrom(
                  backgroundColor: ColorsPath.primary,
                  minimumSize: Size(64.w, 46.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
                ),
                child: const Text('Add'),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        Obx(() {
          final extra = widget.pincodes.where((p) => p != widget.ownPincode).toList();
          return Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: [
                if (widget.ownPincode.isNotEmpty)
                  Chip(
                    avatar: Icon(Icons.storefront, size: 14.sp, color: ColorsPath.primary),
                    label: Text('${widget.ownPincode} (shop)', style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w700)),
                    backgroundColor: ColorsPath.pillBackground,
                    side: BorderSide.none,
                  ),
                for (final p in extra)
                  Chip(
                    label: Text(p, style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w700)),
                    onDeleted: () => widget.pincodes.remove(p),
                    backgroundColor: ColorsPath.white,
                    side: const BorderSide(color: ColorsPath.border),
                  ),
              ],
            );
        }),
        SizedBox(height: 4.h),
        Text(
          'Customers in these pincodes will see your shop. Add nearby pincodes you can reach in 10–15 minutes.',
          style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
        ),
      ],
    );
  }
}
