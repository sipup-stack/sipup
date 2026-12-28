import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_list_tile/app_list_tile.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/notification_bell/notification_bell.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/data/models/account_models.dart';
import 'package:sipup_app/data/models/user_role.dart';
import 'package:sipup_app/data/repositories/user_repository.dart';
import 'package:sipup_app/screens/common/auth_actions.dart';
import 'package:sipup_app/screens/common/legal/legal_screen.dart';
import 'package:sipup_app/screens/customer/address/address_flow.dart';
import 'package:sipup_app/screens/customer/address/address_tile.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Account tab: profile, addresses, payments (refunds / invoices), Earn with
/// SipUp, help & support, terms & privacy, logout.
class CustomerAccountController extends GetxController {
  final earn = const EarnStatus().obs;

  @override
  void onInit() {
    super.onInit();
    refreshProfile();
  }

  Future<void> refreshProfile() async {
    try {
      final res = await UserRepository.to.profileWithEarn();
      earn.value = res.earn;
      SessionService.to.user.value = res.user;
      await SessionService.to.loadAddresses();
    } catch (_) {
      // offline: keep what we have
    }
  }
}

class CustomerAccountScreen extends GetView<CustomerAccountController> {
  const CustomerAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionService.to;

    return AppScaffold(
      header: const AppHeader(title: 'Account', showBack: false, titleSize: 20, trailing: NotificationBell()),
      onRefresh: controller.refreshProfile,
      children: [
        _profileCard(session),
        Obx(() => SectionTitle(
              'Saved addresses',
              subtitle: '${session.addresses.length} saved',
              actionText: session.addresses.isEmpty ? null : 'Manage',
              onAction: () => Get.toNamed(Routes.savedAddresses),
            )),
        Obx(() => Column(
              children: [
                for (final a in session.addresses.take(3))
                  Padding(padding: EdgeInsets.only(bottom: 8.h), child: AddressTile(address: a, compact: true)),
                AppCard(
                  padding: EdgeInsets.zero,
                  onTap: AddressFlow.addNew,
                  child: ListTile(
                    leading: Icon(Icons.add_location_alt_outlined, color: ColorsPath.primary, size: 22.sp),
                    title: Text('Add new address',
                        style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary)),
                    subtitle: Text('Home, work and other addresses', style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
                  ),
                ),
              ],
            )),
        const SectionTitle('Payments', subtitle: 'All payments are online through Razorpay'),
        AppListGroup(children: [
          AppListTile(
            icon: Icons.currency_rupee,
            title: 'Refunds',
            subtitle: 'Status of cancelled order refunds',
            onTap: () => Get.toNamed(Routes.refunds),
          ),
          AppListTile(
            icon: Icons.receipt_long_outlined,
            title: 'Invoices',
            subtitle: 'Download / share order invoices',
            onTap: () => Get.toNamed(Routes.invoices),
          ),
        ]),
        const SectionTitle('Earn with SipUp', subtitle: 'Use the same number to sell water or deliver'),
        Obx(() => _earnCard(controller.earn.value)),
        const SectionTitle('Help & information'),
        AppListGroup(children: [
          AppListTile(
            icon: Icons.support_agent,
            title: 'Help & support',
            subtitle: 'FAQs, contact us, send a query',
            onTap: () => Get.toNamed(Routes.helpSupport),
          ),
          AppListTile(
            icon: Icons.description_outlined,
            title: 'Terms & Conditions',
            onTap: () => Get.toNamed(Routes.legal, arguments: const LegalArgs(initialTab: 0)),
          ),
          AppListTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            onTap: () => Get.toNamed(Routes.legal, arguments: const LegalArgs(initialTab: 1)),
          ),
        ]),
        AppListGroup(children: [
          AppListTile(
            icon: Icons.logout,
            title: 'Logout',
            iconColor: ColorsPath.error,
            iconBackground: ColorsPath.errorBackground,
            titleColor: ColorsPath.error,
            showChevron: false,
            onTap: AuthActions.logout,
          ),
        ]),
        Center(child: Text('SipUp v1.0.0', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.versionText))),
        SizedBox(height: 10.h),
      ],
    );
  }

  Widget _profileCard(SessionService session) {
    return AppCard(
      gradient: const LinearGradient(colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue]),
      onTap: () => Get.toNamed(Routes.editProfile),
      child: Obx(() {
        final name = session.customerName.value;
        final email = session.user.value?.email ?? '';
        return Row(
          children: [
            CircleAvatar(
              radius: 26.r,
              backgroundColor: ColorsPath.white,
              child: Text(
                name.isEmpty ? '?' : name.trim()[0].toUpperCase(),
                style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name.isEmpty ? 'Add your name' : name,
                      style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
                  Text('+91 ${session.customerMobile.value}', style: TextStyle(fontSize: 12.sp, color: ColorsPath.white.withValues(alpha: 0.9))),
                  if (email.isNotEmpty) Text(email, style: TextStyle(fontSize: 11.sp, color: ColorsPath.white.withValues(alpha: 0.85))),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              decoration: BoxDecoration(color: ColorsPath.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20.r)),
              child: Row(children: [
                Icon(Icons.edit, size: 13.sp, color: ColorsPath.white),
                SizedBox(width: 4.w),
                Text('Edit', style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
              ]),
            ),
          ],
        );
      }),
    );
  }

  Widget _earnCard(EarnStatus earn) {
    String status(bool registered, String? s) {
      if (!registered) return 'Register';
      return switch (s) { 'approved' => 'Open', 'rejected' => 'Update details', _ => 'Under review' };
    }

    BadgeTone tone(String? s) => switch (s) { 'approved' => BadgeTone.success, 'rejected' => BadgeTone.error, _ => BadgeTone.warning };

    Widget row({required IconData icon, required String title, required String subtitle, required bool registered, String? s, required UserRole role}) {
      return ListTile(
        onTap: () => AuthActions.switchTo(role),
        leading: Container(
          padding: EdgeInsets.all(8.w),
          decoration: BoxDecoration(color: ColorsPath.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12.r)),
          child: Icon(icon, color: ColorsPath.white, size: 20.sp),
        ),
        title: Text(title, style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
        subtitle: Text(
          registered ? 'Already registered · login with this number' : subtitle,
          style: TextStyle(fontSize: 11.sp, color: ColorsPath.navyMutedText),
        ),
        trailing: registered
            ? StatusBadge(status(registered, s), tone: tone(s))
            : Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(color: ColorsPath.white, borderRadius: BorderRadius.circular(20.r)),
                child: Text('Register', style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800, color: ColorsPath.navySurface)),
              ),
      );
    }

    return Container(
      decoration: BoxDecoration(color: ColorsPath.navySurface, borderRadius: BorderRadius.circular(20.r)),
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Column(
        children: [
          row(
            icon: Icons.storefront_outlined,
            title: 'Become a Supplier',
            subtitle: 'List your water shop / plant · ₹99/month, first month free',
            registered: earn.supplierRegistered,
            s: earn.supplierStatus,
            role: UserRole.supplier,
          ),
          Divider(color: ColorsPath.white.withValues(alpha: 0.1), height: 1),
          row(
            icon: Icons.delivery_dining_outlined,
            title: 'Become a Delivery Partner',
            subtitle: 'Deliver water near you and earn per order',
            registered: earn.partnerRegistered,
            s: earn.partnerStatus,
            role: UserRole.deliveryPartner,
          ),
        ],
      ),
    );
  }
}
