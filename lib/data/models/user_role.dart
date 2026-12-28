import 'package:flutter/material.dart';

import 'package:sipup_app/app/routes/app_routes.dart';

// ======================================================
// USER ROLES (shared by login, signup, session and role dashboards)
// ======================================================

enum UserRole { customer, supplier, deliveryPartner }

extension UserRoleInfo on UserRole {
  /// Role name the API expects in `/auth/verify-otp` and returns in the token.
  String get apiName {
    switch (this) {
      case UserRole.customer:
        return 'customer';
      case UserRole.supplier:
        return 'supplier';
      case UserRole.deliveryPartner:
        return 'delivery_partner';
    }
  }

  static UserRole? fromApi(String? value) {
    for (final role in UserRole.values) {
      if (role.apiName == value || role.name == value) return role;
    }
    return null;
  }

  String get title {
    switch (this) {
      case UserRole.customer:
        return 'Customer';
      case UserRole.supplier:
        return 'Supplier';
      case UserRole.deliveryPartner:
        return 'Delivery Partner';
    }
  }

  String get welcomeSubtitle {
    switch (this) {
      case UserRole.customer:
        return 'Log in to your account for fast 15-min drinking water delivery';
      case UserRole.supplier:
        return 'Manage your water business and reach more customers';
      case UserRole.deliveryPartner:
        return 'Log in to manage deliveries and earn with SipUp';
    }
  }

  IconData get icon {
    switch (this) {
      case UserRole.customer:
        return Icons.person_outline;
      case UserRole.supplier:
        return Icons.storefront_outlined;
      case UserRole.deliveryPartner:
        return Icons.delivery_dining_outlined;
    }
  }

  String get cardSubtitle {
    switch (this) {
      case UserRole.customer:
        return 'Order drinking water easily';
      case UserRole.supplier:
        return 'Sell & manage bulk water';
      case UserRole.deliveryPartner:
        return 'Deliver & earn flexible income';
    }
  }

  /// Where this role lands after login (dashboards).
  String get homeRoute {
    switch (this) {
      case UserRole.customer:
        return Routes.customerShell;
      case UserRole.supplier:
        return Routes.supplierHome;
      case UserRole.deliveryPartner:
        return Routes.partnerHome;
    }
  }

  String get signupRoute {
    switch (this) {
      case UserRole.customer:
        return Routes.customerSignup;
      case UserRole.supplier:
        return Routes.supplierSignup;
      case UserRole.deliveryPartner:
        return Routes.partnerSignup;
    }
  }
}

