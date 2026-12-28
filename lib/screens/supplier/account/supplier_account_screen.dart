import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/data/models/user_role.dart';
import 'package:sipup_app/screens/common/legal/legal_screen.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_list_tile/app_list_tile.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/screens/common/auth_actions.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Supplier Account tab: shop profile, ₹99 plan billing, payouts,
/// settings and logout.
class SupplierAccountScreen extends StatelessWidget {
  const SupplierAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = SupplierRepository.to;
    final session = SessionService.to;

    return Obx(() {
      final mobile = session.customerMobile.value;
      final free = repo.isFreeMonth;
      final payouts = repo.payouts.toList();

      return AppScaffold(
        header: const AppHeader(title: 'Account', showBack: false, titleSize: 20),
        children: [
          AppCard(
            child: Row(
              children: [
                Container(
                  height: 52.w,
                  width: 52.w,
                  decoration: const BoxDecoration(
                    color: ColorsPath.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.storefront, color: ColorsPath.white, size: 26.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        repo.shopName.value,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w800,
                          color: ColorsPath.textPrimary,
                        ),
                      ),
                      Text(
                        mobile.isEmpty ? repo.shopArea : '+91 $mobile · ${repo.shopArea}',
                        style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
                      ),
                      SizedBox(height: 4.h),
                      repo.isVerified.value
                          ? const StatusBadge('Verified supplier', tone: BadgeTone.success, icon: Icons.verified)
                          : const StatusBadge('Verification pending', tone: BadgeTone.warning),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Plan & billing'),
          SummaryCard(
            title: 'SipUp Supplier Plan',
            rows: [
              KeyValueRow('Monthly fee', '₹${AppConstants.supplierMonthlyPlan}'),
              KeyValueRow('Joined on', DateLabels.short(repo.joinedOn)),
              KeyValueRow(
                free ? 'First paid month from' : 'Next renewal',
                DateLabels.short(repo.planRenewsOn),
              ),
              KeyValueRow(
                'Promotion (₹${AppConstants.supplierPromotion})',
                repo.isPromoted
                    ? 'Live till ${DateLabels.short(repo.promotionActiveUntil.value!)}'
                    : 'Not active',
                valueColor: repo.isPromoted ? ColorsPath.violet : ColorsPath.grey,
              ),
            ],
            total: KeyValueRow(
              'Status',
              free ? 'First month free' : 'Active',
              valueColor: ColorsPath.statusGreen,
              emphasize: true,
            ),
          ),
          const SectionTitle(
            'Payouts',
            subtitle: 'Sent to your bank by SipUp',
          ),
          AppCard(
            gradient: const LinearGradient(colors: [ColorsPath.navySurface, ColorsPath.navySurfaceLight]),
            borderColor: Colors.transparent,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Upcoming payout',
                        style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.navyMutedText),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        repo.pendingPayout.rupee,
                        style: TextStyle(
                          fontSize: 22.sp,
                          fontWeight: FontWeight.w800,
                          color: ColorsPath.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.account_balance_wallet_outlined, color: ColorsPath.white, size: 28.sp),
              ],
            ),
          ),
          AppListGroup(
            children: [
              for (final payout in payouts)
                AppListTile(
                  icon: payout.status == PayoutStatus.paid
                      ? Icons.check_circle_outline
                      : Icons.schedule_outlined,
                  iconColor: payout.status == PayoutStatus.paid
                      ? ColorsPath.statusGreen
                      : ColorsPath.warningText,
                  iconBackground: payout.status == PayoutStatus.paid
                      ? ColorsPath.statusGreenBackground
                      : ColorsPath.warningBackground,
                  title: payout.amount.rupee,
                  subtitle: '${payout.orders} orders · ${DateLabels.short(payout.date)}',
                  showChevron: false,
                  trailing: StatusBadge(
                    payout.status == PayoutStatus.paid ? 'Paid' : 'Processing',
                    tone: payout.status == PayoutStatus.paid ? BadgeTone.success : BadgeTone.warning,
                  ),
                ),
            ],
          ),
          const SectionTitle('Shop'),
          AppListGroup(
            children: [
              AppListTile(
                icon: Icons.store_outlined,
                title: 'Shop settings',
                subtitle: 'Details, delivery pincodes, bank details, 20L subscription prices, documents',
                onTap: () => Get.toNamed(Routes.supplierShopSettings),
              ),
              AppListTile(
                icon: Icons.star_outline_rounded,
                title: 'Ratings & reviews',
                subtitle: 'See what customers said about your shop',
                onTap: () => Get.toNamed(Routes.myRatings),
              ),
              AppListTile(
                icon: Icons.receipt_long_outlined,
                title: 'Payout statement',
                subtitle: 'Total sales, pending and received payments',
                onTap: () => Get.toNamed(Routes.supplierPayouts),
              ),
              AppListTile(
                icon: Icons.insights_outlined,
                title: 'Monthly reports',
                subtitle: 'Earnings, orders, products and subscribers',
                onTap: () => Get.toNamed(Routes.supplierReports),
              ),
              AppListTile(
                icon: Icons.inventory_outlined,
                title: 'Stock update',
                subtitle: 'Update all product stock at once',
                onTap: () => Get.toNamed(Routes.supplierStock),
              ),
            ],
          ),
          const SectionTitle('Help'),
          AppListGroup(
            children: [
              AppListTile(
                icon: Icons.support_agent_outlined,
                title: 'Partner support',
                subtitle: 'FAQs, contact, send a query',
                onTap: () => Get.toNamed(Routes.helpSupport),
              ),
              AppListTile(
                icon: Icons.description_outlined,
                title: 'Supplier terms & privacy',
                onTap: () => Get.toNamed(Routes.legal, arguments: const LegalArgs(termsKey: 'supplier-terms')),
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
