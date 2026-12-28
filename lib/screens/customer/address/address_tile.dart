import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/delivery_address.dart';
import 'package:sipup_app/screens/customer/address/address_flow.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Saved address card with Edit / Delete / Set as primary.
class AddressTile extends StatelessWidget {
  final DeliveryAddress address;
  final bool compact;

  const AddressTile({super.key, required this.address, this.compact = false});

  IconData get _icon => switch (address.label.toLowerCase()) {
        'home' => Icons.home_rounded,
        'work' || 'office' => Icons.work_rounded,
        _ => Icons.location_on_rounded,
      };

  Future<void> _delete() async {
    final ok = await AppDialogs.confirm(
      title: 'Delete address?',
      message: '${address.label}: ${address.fullLine}',
      confirmText: 'Delete',
    );
    if (!ok) return;
    try {
      await SessionService.to.deleteAddress(address);
      AppSnackbar.success('Deleted', 'Address removed');
    } on ApiException catch (e) {
      AppSnackbar.error('Could not delete', e.message);
    }
  }

  Future<void> _makePrimary() async {
    try {
      await SessionService.to.setPrimaryAddress(address);
      AppSnackbar.success('Primary address', '${address.label} is now your primary address');
    } on ApiException catch (e) {
      AppSnackbar.error('Could not update', e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.fromLTRB(14.w, 12.h, 6.w, 12.h),
      borderColor: address.isDefault ? ColorsPath.primary.withValues(alpha: 0.5) : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8.w),
            decoration: BoxDecoration(color: ColorsPath.pillBackground, borderRadius: BorderRadius.circular(12.r)),
            child: Icon(_icon, color: ColorsPath.primary, size: 20.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(address.label,
                          style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                    ),
                    if (address.isDefault) ...[
                      SizedBox(width: 6.w),
                      const StatusBadge('PRIMARY', tone: BadgeTone.success),
                    ],
                  ],
                ),
                SizedBox(height: 3.h),
                Text(address.fullLine, 
                    style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.textSecondary, height: 1.35)),
                if (!compact && address.receiverMobile.isNotEmpty) ...[
                  SizedBox(height: 3.h),
                  Text('${address.receiverName.isEmpty ? 'Phone' : address.receiverName} · +91 ${address.receiverMobile}',
                      style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
                ],
                if (!SessionService.isValidPincode(address.pincode)) ...[
                  SizedBox(height: 4.h),
                  Text('Pincode missing – edit to add it', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.warningText, fontWeight: FontWeight.w600)),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: ColorsPath.grey, size: 20.sp),
            onSelected: (v) {
              if (v == 'edit') AddressFlow.edit(address);
              if (v == 'primary') _makePrimary();
              if (v == 'delete') _delete();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: ListTile(dense: true, leading: Icon(Icons.edit_outlined), title: Text('Edit'))),
              if (!address.isDefault)
                const PopupMenuItem(value: 'primary', child: ListTile(dense: true, leading: Icon(Icons.star_outline), title: Text('Set as primary'))),
              const PopupMenuItem(
                value: 'delete',
                child: ListTile(dense: true, leading: Icon(Icons.delete_outline, color: ColorsPath.error), title: Text('Delete', style: TextStyle(color: ColorsPath.error))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
