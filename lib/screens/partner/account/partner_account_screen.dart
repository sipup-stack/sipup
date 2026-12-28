import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:sipup_app/data/models/user_role.dart';
import 'package:sipup_app/screens/common/legal/legal_screen.dart';
import 'package:sipup_app/app/routes/app_routes.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_list_tile/app_list_tile.dart';
import 'package:sipup_app/common_components/app_logo/app_logo.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/validators.dart';
import 'package:sipup_app/data/repositories/partner_repository.dart';
import 'package:sipup_app/screens/common/auth_actions.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Delivery Partner account: profile, home pincode, vehicle, rating, support and logout.
class PartnerAccountScreen extends StatelessWidget {
  const PartnerAccountScreen({super.key});

  Future<void> _editPincode(String current) async {
    final input = TextEditingController(text: current);
    final saved = await Get.dialog<dynamic>(AlertDialog(
      title: const Text('Home pincode'),
      content: TextField(
        controller: input,
        autofocus: true,
        keyboardType: TextInputType.number,
        maxLength: 6,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(hintText: 'e.g. 492001', helperText: 'Requests come for orders in this pincode'),
      ),
      actions: [
        TextButton(onPressed: () => Get.back<void>(), child: const Text('Cancel')),
        TextButton(onPressed: () => Get.back(result: input.text.trim()), child: const Text('Save')),
      ],
    ));
    if (saved is! String || saved == current) return;
    if (!RegExp(r'^[1-9]\d{5}$').hasMatch(saved)) {
      AppSnackbar.error('Pincode', 'Enter a valid 6-digit pincode.');
      return;
    }
    try {
      await PartnerRepository.to.updateHomePincode(saved);
      AppSnackbar.success('Pincode updated', 'You will get requests for $saved.');
    } on ApiException catch (e) {
      AppSnackbar.error('Could not update', e.message);
    }
  }

  Future<void> _editName(String current) async {
    final input = TextEditingController(text: current);
    final saved = await Get.dialog<dynamic>(AlertDialog(
      title: const Text('Full name'),
      content: TextField(
        controller: input,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'First and last name', helperText: 'Exactly as on your Aadhaar'),
      ),
      actions: [
        TextButton(onPressed: () => Get.back<void>(), child: const Text('Cancel')),
        TextButton(onPressed: () => Get.back(result: input.text.trim()), child: const Text('Save')),
      ],
    ));
    if (saved is! String || saved == current) return;
    final error = Validators.fullName(saved);
    if (error != null) {
      AppSnackbar.error('Full name', error);
      return;
    }
    try {
      await PartnerRepository.to.updateName(saved);
      AppSnackbar.success('Name updated', saved);
    } on ApiException catch (e) {
      AppSnackbar.error('Could not update', e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = PartnerRepository.to;
    final session = SessionService.to;

    return Obx(() {
      final profile = repo.profile.value;
      final mobile = session.customerMobile.value;

      return AppScaffold(
        header: const AppHeader(title: 'Account', showBack: false),
        spacing: 12,
        children: [
          AppCard(
            child: Row(
              children: [
                AppLogo(width: 52.w, height: 52.w),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (profile?.name.isNotEmpty ?? false) ? profile!.name : 'Delivery Partner',
                        style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary),
                      ),
                      Text('+91 $mobile', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
                      SizedBox(height: 4.h),
                      (profile?.isVerified ?? false)
                          ? const StatusBadge('Verified partner', tone: BadgeTone.success, icon: Icons.verified)
                          : const StatusBadge('Verification pending', tone: BadgeTone.warning),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AppListGroup(
            children: [
              AppListTile(
                icon: Icons.two_wheeler,
                title: profile == null ? 'Vehicle' : '${profile.vehicleLabel} · ${profile.vehicleNumber}',
                subtitle: (profile?.vehicleModel.isNotEmpty ?? false) ? profile!.vehicleModel : 'Registered vehicle',
                showChevron: false,
              ),
              AppListTile(
                icon: Icons.pin_drop_outlined,
                title: (profile?.homePincode.isNotEmpty ?? false) ? 'Home pincode ${profile!.homePincode}' : 'Add home pincode',
                subtitle: 'Delivery requests come for this pincode',
                onTap: () => _editPincode(profile?.homePincode ?? ''),
              ),
              AppListTile(
                icon: Icons.badge_outlined,
                title: (profile?.name.isNotEmpty ?? false) ? profile!.name : 'Add your full name',
                subtitle: 'Full name as on Aadhaar',
                onTap: () => _editName(profile?.name ?? ''),
              ),
              AppListTile(
                icon: Icons.account_balance_outlined,
                title: 'Bank details',
                subtitle: (profile?.bank.isSet ?? false) ? '${profile!.bank.bankName} · ${profile.bank.accountNumber}' : 'Add your bank account to get paid',
                onTap: () => Get.toNamed(Routes.partnerBank),
              ),
              AppListTile(
                icon: Icons.star_outline_rounded,
                title: (profile?.ratingCount ?? 0) == 0
                    ? 'No ratings yet'
                    : '${profile!.rating.toStringAsFixed(1)} ★ from ${profile.ratingCount} customers',
                subtitle: 'See what customers said',
                onTap: () => Get.toNamed(Routes.myRatings),
              ),
              AppListTile(
                icon: Icons.support_agent,
                title: 'Partner support',
                subtitle: 'FAQs, contact, send a query',
                onTap: () => Get.toNamed(Routes.helpSupport),
              ),
              AppListTile(
                icon: Icons.description_outlined,
                title: 'Partner terms & privacy',
                onTap: () => Get.toNamed(Routes.legal, arguments: const LegalArgs(termsKey: 'partner-terms')),
              ),
              AppListTile(
                icon: Icons.swap_horiz,
                title: 'Switch to customer app',
                subtitle: 'Order water with the same number',
                onTap: () => AuthActions.switchTo(UserRole.customer),
              ),
            ],
          ),
          AppListGroup(
            children: [
              AppListTile(
                icon: Icons.logout,
                title: 'Logout',
                iconColor: ColorsPath.error,
                iconBackground: ColorsPath.errorBackground,
                titleColor: ColorsPath.error,
                showChevron: false,
                onTap: AuthActions.logout,
              ),
            ],
          ),
        ],
      );
    });
  }
}
