import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/core/services/location_service.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// "Check delivery in your pincode": shows the shops that deliver to a pincode
/// without saving a full address (the address is asked at checkout).
class PincodeSheet extends StatefulWidget {
  const PincodeSheet({super.key});

  static Future<void> show() => Get.bottomSheet<void>(
        const PincodeSheet(),
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
      );

  @override
  State<PincodeSheet> createState() => _PincodeSheetState();
}

class _PincodeSheetState extends State<PincodeSheet> {
  final _pin = TextEditingController(text: SessionService.to.browsePincode.value);
  String _place = '';
  String _error = '';
  bool _checking = false;
  String _looked = '';

  @override
  void initState() {
    super.initState();
    _pin.addListener(_onChanged);
    _onChanged();
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _onChanged() async {
    final t = _pin.text.trim();
    if (t.length < 6) {
      if (_place.isNotEmpty || _error.isNotEmpty) setState(() => _place = _error = '');
      _looked = '';
      return;
    }
    if (t == _looked) return;
    _looked = t;
    if (!LocationService.isValidPincode(t)) {
      setState(() => _error = 'Enter a valid 6-digit pincode');
      return;
    }
    setState(() {
      _checking = true;
      _error = '';
    });
    final r = await LocationService.to.lookupPincode(t);
    if (!mounted || _pin.text.trim() != t) return;
    setState(() {
      _checking = false;
      _place = r.info == null ? '' : [r.info!.city, r.info!.state].where((s) => s.isNotEmpty).join(', ');
    });
  }

  Future<void> _submit() async {
    final t = _pin.text.trim();
    if (!LocationService.isValidPincode(t)) {
      setState(() => _error = 'Enter a valid 6-digit pincode');
      return;
    }
    await SessionService.to.setBrowsePincode(t);
    Get.back<void>();
  }

  @override
  Widget build(BuildContext context) {
    // Get.bottomSheet already lifts the sheet above the keyboard.
    return Container(
        decoration: BoxDecoration(color: ColorsPath.white, borderRadius: BorderRadius.vertical(top: Radius.circular(26.r))),
        padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 18.h),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40.w, height: 4.h, decoration: BoxDecoration(color: ColorsPath.lightGrey, borderRadius: BorderRadius.circular(4.r)))),
              SizedBox(height: 12.h),
              Text('Check delivery in your area', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
              SizedBox(height: 4.h),
              Text('Enter your pincode to see the shops that deliver to you.', style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.grey)),
              SizedBox(height: 14.h),
              LabeledTextField(
                label: 'Pincode',
                hint: 'e.g. 492001',
                controller: _pin,
                icon: Icons.pin_drop_outlined,
                keyboard: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              ),
              SizedBox(height: 6.h),
              if (_checking)
                Text('Checking pincode…', style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey))
              else if (_error.isNotEmpty)
                Text(_error, style: TextStyle(fontSize: 11.sp, color: ColorsPath.error, fontWeight: FontWeight.w600))
              else if (_place.isNotEmpty)
                Row(children: [
                  Icon(Icons.check_circle, size: 14.sp, color: ColorsPath.success),
                  SizedBox(width: 6.w),
                  Text(_place, style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w600, color: ColorsPath.textSecondary)),
                ]),
              SizedBox(height: 16.h),
              GradientButton(text: 'Show shops', icon: Icons.storefront_outlined, onPressed: _submit),
            ],
          ),
        ),
    );
  }
}
