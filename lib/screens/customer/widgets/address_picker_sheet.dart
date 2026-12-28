import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/screens/customer/address/address_flow.dart';
import 'package:sipup_app/screens/customer/widgets/pincode_sheet.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// "Deliver to" chooser (tap on the location in the app bar):
/// saved addresses, "Add new address" (pincode + full address) and
/// "Check another pincode" (browse shops without saving an address).
class AddressPickerSheet extends StatelessWidget {
  const AddressPickerSheet({super.key});

  static Future<void> show() => Get.bottomSheet<void>(
        const AddressPickerSheet(),
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
      );

  @override
  Widget build(BuildContext context) {
    final session = SessionService.to;

    return Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.8),
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 12.h),
          child: Obx(
            () => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(width: 40.w, height: 4.h, decoration: BoxDecoration(color: ColorsPath.lightGrey, borderRadius: BorderRadius.circular(4.r))),
                ),
                SizedBox(height: 12.h),
                Text('Choose delivery location', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                SizedBox(height: 12.h),
                _action(
                  icon: Icons.add_location_alt_outlined,
                  title: 'Add new address',
                  subtitle: 'Pincode and full address',
                  onTap: () {
                    Get.back<void>();
                    AddressFlow.addNew();
                  },
                ),
                _action(
                  icon: Icons.pin_drop_outlined,
                  title: session.browsePincode.value.isEmpty ? 'Enter a pincode' : 'Check another pincode',
                  subtitle: session.usePincodeOnly.value
                      ? 'Now showing shops for ${session.browsePincode.value}'
                      : 'See which shops deliver there',
                  onTap: () {
                    Get.back<void>();
                    PincodeSheet.show();
                  },
                ),
                if (session.addresses.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Text('SAVED ADDRESSES', style: TextStyle(fontSize: 10.sp, fontWeight: FontWeight.w800, color: ColorsPath.grey, letterSpacing: 0.6)),
                  SizedBox(height: 4.h),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: session.addresses.length,
                      itemBuilder: (_, i) {
                        final a = session.addresses[i];
                        final selected = !session.usePincodeOnly.value && i == session.selectedAddressIndex.value;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: () {
                            session.selectAddress(i);
                            Get.back<void>();
                          },
                          leading: Icon(
                            selected ? Icons.radio_button_checked : Icons.radio_button_off,
                            color: selected ? ColorsPath.primary : ColorsPath.hintText,
                          ),
                          title: Row(
                            children: [
                              Text(a.label, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary)),
                              if (a.isDefault) ...[
                                SizedBox(width: 6.w),
                                Text('PRIMARY', style: TextStyle(fontSize: 9.sp, fontWeight: FontWeight.w800, color: ColorsPath.statusGreen)),
                              ],
                            ],
                          ),
                          subtitle: Text(a.fullLine, style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
                          trailing: IconButton(
                            icon: Icon(Icons.edit_outlined, size: 18.sp, color: ColorsPath.grey),
                            onPressed: () {
                              Get.back<void>();
                              AddressFlow.edit(a);
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _action({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: Container(
        padding: EdgeInsets.all(8.w),
        decoration: BoxDecoration(color: ColorsPath.pillBackground, borderRadius: BorderRadius.circular(12.r)),
        child: Icon(icon, color: ColorsPath.primary, size: 20.sp),
      ),
      title: Text(title, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
      trailing: Icon(Icons.chevron_right, color: ColorsPath.grey, size: 20.sp),
    );
  }
}
