import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/custom_button/custom_button.dart';
import 'package:sipup_app/screens/account_under_review/account_under_review_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';
import 'package:sipup_app/utilities/assets_path/assets_path.dart';

// =====================================================
// PARTNER APPLICATION REVIEW SCREEN
// UI unchanged; state & actions live in ApplicationReviewController.
// =====================================================

class PartnerApplicationReviewScreen extends GetView<ApplicationReviewController> {
  const PartnerApplicationReviewScreen({super.key});

  // Shorthands kept so the existing UI code reads the same.
  bool get isSupplier => controller.isSupplier;
  String get portalTitle => controller.portalTitle;
  String get applicationTitle => controller.applicationTitle;
  String get activationDescription => controller.activationDescription;
  String get secondStepDescription => controller.secondStepDescription;
  String get displayApplicationId => controller.displayApplicationId;
  String get displayName => controller.displayName;
  String get displayMobile => controller.displayMobile;

  // =====================================================
  // COMMON TEXT STYLES
  // =====================================================

  TextStyle _titleStyle({
    double size = 14,
    Color? color,
    FontWeight weight = FontWeight.w700,
  }) {
    return TextStyle(
      fontSize: size.sp,
      color: color ?? ColorsPath.textPrimary,
      fontWeight: weight,
    );
  }

  TextStyle _subtitleStyle({
    double size = 11,
    Color? color,
  }) {
    return TextStyle(
      fontSize: size.sp,
      color: color ?? ColorsPath.hygieneText,
      height: 1.4,
    );
  }

  // =====================================================
  // HEADER
  // =====================================================

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 17.w,
        vertical: 12.h,
      ),
      decoration: BoxDecoration(
        color: ColorsPath.white,
        boxShadow: [
          BoxShadow(
            color: ColorsPath.textPrimary.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 40.w,
            width: 40.w,
            decoration: const BoxDecoration(
              color: ColorsPath.waveBack,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              ImagePath.logo,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Icon(
                Icons.water_drop_outlined,
                color: ColorsPath.primary,
                size: 21.sp,
              ),
            ),
          ),
          SizedBox(width: 9.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      'SipUp',
                      style: _titleStyle(
                        size: 15,
                        weight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 5.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: ColorsPath.pillBackground,
                        borderRadius: BorderRadius.circular(5.r),
                      ),
                      child: Text(
                        'PARTNER',
                        style: TextStyle(
                          color: ColorsPath.primary,
                          fontSize: 8.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  'Application Under Review',
                  style: _subtitleStyle(size: 10),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: controller.showHelp,
            borderRadius: BorderRadius.circular(20.r),
            child: Padding(
              padding: EdgeInsets.all(7.w),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.help_outline,
                    color: ColorsPath.primary,
                    size: 18.sp,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    'Help',
                    style: _titleStyle(
                      size: 12,
                      color: ColorsPath.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // APPLICATION STATUS HERO
  // =====================================================

  Widget _buildHero() {
    return Column(
      children: [
        Container(
          height: 84.w,
          width: 84.w,
          decoration: const BoxDecoration(
            color: ColorsPath.waveBack,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.hourglass_top_rounded,
            color: ColorsPath.primary,
            size: 39.sp,
          ),
        ),
        SizedBox(height: 15.h),

        // UNDER REVIEW BADGE
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 12.w,
            vertical: 6.h,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4E5),
            borderRadius: BorderRadius.circular(30.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 8.w,
                width: 8.w,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFA000),
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 6.w),
              Text(
                'UNDER REVIEW',
                style: TextStyle(
                  color: const Color(0xFFFF9800),
                  fontSize: 9.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 13.h),

        Text(
          'Application Under Review',
          textAlign: TextAlign.center,
          style: _titleStyle(
            size: 20,
            weight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 7.h),

        Text(
          'We are verifying your documents. This usually takes 24–48 hours.',
          textAlign: TextAlign.center,
          style: _subtitleStyle(size: 12),
        ),
        SizedBox(height: 13.h),

        // APPLICATION ID
        InkWell(
          onTap: controller.copyApplicationId,
          borderRadius: BorderRadius.circular(30.r),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 13.w,
              vertical: 7.h,
            ),
            decoration: BoxDecoration(
              color: ColorsPath.lightGrey.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(30.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Application ID: ',
                  style: _subtitleStyle(size: 10),
                ),
                Text(
                  displayApplicationId,
                  style: TextStyle(
                    color: ColorsPath.primary,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(width: 6.w),
                Icon(
                  Icons.copy_outlined,
                  color: ColorsPath.hygieneText,
                  size: 14.sp,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // =====================================================
  // COMMON CARD
  // =====================================================

  Widget _buildCard({
    required Widget child,
    EdgeInsets? padding,
  }) {
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(17.w),
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.circular(19.r),
        boxShadow: [
          BoxShadow(
            color: ColorsPath.textPrimary.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  // =====================================================
  // SECTION HEADER
  // =====================================================

  Widget _buildSectionHeader({
    required String title,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Text(
          title,
          style: _titleStyle(
            size: 14,
            color: ColorsPath.textPrimary,
          ),
        ),
        const Spacer(),
        if (trailing != null) trailing,
      ],
    );
  }

  // =====================================================
  // LIVE BADGE
  // =====================================================

  Widget _buildLiveBadge() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10.w,
        vertical: 5.h,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE5F8F0),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        'LIVE',
        style: TextStyle(
          color: ColorsPath.statusGreen,
          fontSize: 9.sp,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  // =====================================================
  // TIMELINE ITEM
  // =====================================================

  Widget _buildTimelineItem({
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required String title,
    required String description,
    String? trailing,
    bool isLast = false,
    bool isActive = false,
    bool isPending = false,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 25.w,
            child: Column(
              children: [
                Container(
                  height: 25.w,
                  width: 25.w,
                  decoration: BoxDecoration(
                    color: iconBackground,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: 14.sp,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: ColorsPath.border,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 7.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: 1.h,
                bottom: isLast ? 0 : 18.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: _titleStyle(
                            size: 12,
                            color: isPending
                                ? ColorsPath.versionText
                                : isActive
                                    ? ColorsPath.primary
                                    : ColorsPath.textPrimary,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (trailing != null)
                        Text(
                          trailing,
                          style: TextStyle(
                            color: isPending
                                ? ColorsPath.versionText
                                : isActive
                                    ? ColorsPath.primary
                                    : ColorsPath.hygieneText,
                            fontSize: 10.sp,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    description,
                    style: _subtitleStyle(
                      size: 10,
                      color: isPending
                          ? ColorsPath.versionText
                          : ColorsPath.hygieneText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // STATUS TIMELINE
  // =====================================================

  Widget _buildTimeline() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            title: 'Status Timeline',
            trailing: _buildLiveBadge(),
          ),
          SizedBox(height: 13.h),
          Divider(
            color: ColorsPath.lightBorder,
            height: 1,
          ),
          SizedBox(height: 16.h),

          _buildTimelineItem(
            icon: Icons.check,
            iconColor: ColorsPath.white,
            iconBackground: ColorsPath.statusGreen,
            title: 'Application submitted',
            description: 'Registration details completed',
            trailing: controller.args.submittedDate,
          ),

          _buildTimelineItem(
            icon: Icons.circle,
            iconColor: ColorsPath.white,
            iconBackground: ColorsPath.primaryBlue,
            title: 'Verification in progress',
            description: secondStepDescription,
            trailing: 'Underway',
            isActive: true,
          ),

          _buildTimelineItem(
            icon: Icons.lock_outline,
            iconColor: ColorsPath.versionText,
            iconBackground: ColorsPath.lightGrey,
            title: 'Account activation',
            description: activationDescription,
            isLast: true,
            isPending: true,
          ),
        ],
      ),
    );
  }

  // =====================================================
  // EDIT BUTTON
  // =====================================================

  Widget _buildEditButton() {
    return InkWell(
      onTap: controller.editApplication,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.edit_outlined,
            color: ColorsPath.primary,
            size: 14.sp,
          ),
          SizedBox(width: 4.w),
          Text(
            'Edit',
            style: _titleStyle(
              size: 11,
              color: ColorsPath.primary,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // DETAIL ROW
  // =====================================================

  Widget _buildDetailRow({
    required String label,
    required String value,
    bool uploaded = false,
    bool last = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 11.h),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: _subtitleStyle(size: 11),
                ),
              ),
              if (uploaded)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 9.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5F8F0),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    value,
                    style: TextStyle(
                      color: ColorsPath.statusGreen,
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              else
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    style: _titleStyle(
                      size: 10.5,
                      color: ColorsPath.textPrimary,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (!last)
          Divider(
            color: ColorsPath.lightBorder,
            height: 1,
          ),
      ],
    );
  }

  // =====================================================
  // SUBMITTED DETAILS
  // =====================================================

  Widget _buildSubmittedDetails() {
    return _buildCard(
      child: Column(
        children: [
          _buildSectionHeader(
            title: 'Submitted Details',
            trailing: _buildEditButton(),
          ),
          SizedBox(height: 7.h),

          if (isSupplier) ...[
            _buildDetailRow(
              label: 'Business',
              value: controller.args.businessName.isNotEmpty
                  ? controller.args.businessName
                  : 'Aqua Fresh Water Supply',
            ),
            _buildDetailRow(
              label: 'Owner',
              value: displayName,
            ),
            _buildDetailRow(
              label: 'Mobile',
              value: displayMobile,
            ),
            _buildDetailRow(
              label: 'Aadhaar Card',
              value: controller.args.aadhaarStatus,
              uploaded: true,
            ),
            _buildDetailRow(
              label: 'Plant License & FSSAI',
              value: controller.args.licenseStatus,
              uploaded: true,
              last: true,
            ),
          ] else ...[
            _buildDetailRow(
              label: 'Full Name',
              value: displayName,
            ),
            _buildDetailRow(
              label: 'Mobile',
              value: displayMobile,
            ),
            _buildDetailRow(
              label: 'Email',
              value: controller.args.email.isNotEmpty
                  ? controller.args.email
                  : 'Not provided',
            ),
            _buildDetailRow(
              label: 'Aadhaar Front',
              value: controller.args.aadhaarStatus,
              uploaded: true,
            ),
            _buildDetailRow(
              label: 'Aadhaar Back',
              value: controller.args.aadhaarStatus,
              uploaded: true,
              last: true,
            ),
          ],
        ],
      ),
    );
  }

  // =====================================================
  // CHECK STATUS BUTTON
  // =====================================================

  Widget _buildCheckStatusButton() {
    return Obx(() {
      final checking = controller.isCheckingStatus.value;
      return SizedBox(
      width: double.infinity,
      height: 49.h,
      child: CustomButton(
        height: 49,
        borderRadius: 30,
        backgroundColor: ColorsPath.primaryBlue,
        foregroundColor: ColorsPath.white,
        padding: EdgeInsets.zero,
        onPressed: checking ? null : controller.checkStatus,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (checking)
              SizedBox(
                height: 17.h,
                width: 17.h,
                child: const CircularProgressIndicator(
                  color: ColorsPath.white,
                  strokeWidth: 2,
                ),
              )
            else
              Icon(
                Icons.refresh,
                color: ColorsPath.white,
                size: 18.sp,
              ),
            SizedBox(width: 7.w),
            Text(
              'Check Status',
              style: _titleStyle(
                size: 13,
                color: ColorsPath.white,
                weight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
    });
  }

  // =====================================================
  // CONTACT SUPPORT BUTTON
  // =====================================================

  Widget _buildSupportButton() {
    return InkWell(
      onTap: controller.contactSupport,
      borderRadius: BorderRadius.circular(30.r),
      child: Container(
        height: 49.h,
        width: double.infinity,
        decoration: BoxDecoration(
          color: ColorsPath.lightGrey.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(30.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.support_agent,
              color: ColorsPath.primary,
              size: 18.sp,
            ),
            SizedBox(width: 7.w),
            Text(
              'Contact Support',
              style: _titleStyle(
                size: 13,
                color: ColorsPath.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // LOGOUT
  // =====================================================

  Widget _buildLogout() {
    return InkWell(
      onTap: controller.logout,
      borderRadius: BorderRadius.circular(20.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.logout,
              color: ColorsPath.hygieneText,
              size: 15.sp,
            ),
            SizedBox(width: 7.w),
            Text(
              'Logout of $portalTitle',
              style: _titleStyle(
                size: 11,
                color: ColorsPath.hygieneText,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // MAIN UI
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorsPath.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  15.w,
                  17.h,
                  15.w,
                  20.h,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 520.w,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildHero(),
                        SizedBox(height: 27.h),
                        _buildTimeline(),
                        SizedBox(height: 17.h),
                        _buildSubmittedDetails(),
                        SizedBox(height: 23.h),
                        _buildCheckStatusButton(),
                        SizedBox(height: 10.h),
                        _buildSupportButton(),
                        SizedBox(height: 9.h),
                        _buildLogout(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

