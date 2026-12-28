import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/screens/account_under_review/account_under_review.dart';
import 'package:sipup_app/screens/account_under_review/account_under_review_controller.dart';
import 'package:sipup_app/screens/common/help/help_support_screen.dart';
import 'package:sipup_app/screens/common/legal/legal_screen.dart';
import 'package:sipup_app/screens/common/notifications/notifications_screen.dart';
import 'package:sipup_app/screens/common/ratings/my_ratings_screen.dart';
import 'package:sipup_app/screens/customer/account/customer_account_screen.dart';
import 'package:sipup_app/screens/customer/account/edit_profile_screen.dart';
import 'package:sipup_app/screens/customer/account/payments_screens.dart';
import 'package:sipup_app/screens/customer/address/address_form_controller.dart';
import 'package:sipup_app/screens/customer/address/address_form_screen.dart';
import 'package:sipup_app/screens/customer/address/saved_addresses_screen.dart';
import 'package:sipup_app/screens/customer/shop/shop_detail_screen.dart';
import 'package:sipup_app/screens/customer/subscription/explore/explore_subscriptions_screen.dart';
import 'package:sipup_app/screens/supplier/payouts/supplier_payouts_screen.dart';
import 'package:sipup_app/screens/supplier/reports/supplier_reports_screen.dart';
import 'package:sipup_app/screens/supplier/settings/shop_settings_screen.dart';
import 'package:sipup_app/screens/supplier/stock/stock_update_screen.dart';
import 'package:sipup_app/screens/customer/catalog/catalog_controller.dart';
import 'package:sipup_app/screens/customer/catalog/catalog_screen.dart';
import 'package:sipup_app/screens/customer/checkout/checkout_controller.dart';
import 'package:sipup_app/screens/customer/checkout/checkout_screen.dart';
import 'package:sipup_app/screens/customer/home/customer_home_controller.dart';
import 'package:sipup_app/screens/customer/orders/my_orders_controller.dart';
import 'package:sipup_app/screens/customer/payment/payment_status_controller.dart';
import 'package:sipup_app/screens/customer/payment/payment_status_screen.dart';
import 'package:sipup_app/screens/customer/payment/upi_payment_screen.dart';
import 'package:sipup_app/screens/customer/product/product_detail_screen.dart';
import 'package:sipup_app/screens/customer/rating/rate_order_controller.dart';
import 'package:sipup_app/screens/customer/rating/rate_order_screen.dart';
import 'package:sipup_app/screens/customer/shell/customer_shell_controller.dart';
import 'package:sipup_app/screens/customer/shell/customer_shell_screen.dart';
import 'package:sipup_app/screens/customer/subscription/my_subscription_controller.dart';
import 'package:sipup_app/screens/customer/subscription/subscription_plan_controller.dart';
import 'package:sipup_app/screens/customer/subscription/subscription_plan_screen.dart';
import 'package:sipup_app/screens/customer/tracking/order_tracking_controller.dart';
import 'package:sipup_app/screens/customer/tracking/order_tracking_screen.dart';
import 'package:sipup_app/screens/customer_signup/customer_signup.dart';
import 'package:sipup_app/screens/customer_signup/customer_signup_controller.dart';
import 'package:sipup_app/screens/delivery_partner_signup_screen/delivery_partner_signup_controller.dart';
import 'package:sipup_app/screens/delivery_partner_signup_screen/delivery_partner_signup_screen.dart';
import 'package:sipup_app/screens/login_screen/login_controller.dart';
import 'package:sipup_app/screens/login_screen/login_screen.dart';
import 'package:sipup_app/screens/partner/account/partner_bank_screen.dart';
import 'package:sipup_app/screens/partner/delivery/partner_delivery_controller.dart';
import 'package:sipup_app/screens/partner/delivery/partner_delivery_screen.dart';
import 'package:sipup_app/screens/partner/earnings/partner_earnings_controller.dart';
import 'package:sipup_app/screens/partner/history/partner_history_controller.dart';
import 'package:sipup_app/screens/partner/home/partner_home_controller.dart';
import 'package:sipup_app/screens/partner/shell/partner_shell_controller.dart';
import 'package:sipup_app/screens/partner/shell/partner_shell_screen.dart';
import 'package:sipup_app/screens/splash_screen/splash_screen.dart';
import 'package:sipup_app/screens/supplier/dashboard/supplier_dashboard_controller.dart';
import 'package:sipup_app/screens/supplier/orders/supplier_orders_controller.dart';
import 'package:sipup_app/screens/supplier/products/supplier_products_controller.dart';
import 'package:sipup_app/screens/supplier/shell/supplier_shell_controller.dart';
import 'package:sipup_app/screens/supplier/shell/supplier_shell_screen.dart';
import 'package:sipup_app/screens/supplier/tracking/supplier_order_tracking_controller.dart';
import 'package:sipup_app/screens/supplier/tracking/supplier_order_tracking_screen.dart';
import 'package:sipup_app/screens/supplier_signup_screen/supplier_signup_controller.dart';
import 'package:sipup_app/screens/supplier_signup_screen/supplier_signup_screen.dart';

/// Route table. Each page binds its controller, so controllers are created
/// when the route opens and disposed when it closes (no leaks).
class AppPages {
  AppPages._();

  static const Transition _transition = Transition.fadeIn;

  static final List<GetPage<dynamic>> pages = [
    GetPage(name: Routes.splash, page: () => const SipUpSplashScreen()),

    // ---------------- Auth & onboarding ----------------
    GetPage(
      name: Routes.login,
      page: () => const LoginScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => LoginController())),
      transition: _transition,
    ),
    GetPage(
      name: Routes.customerSignup,
      page: () => const CustomerSignUpScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => CustomerSignUpController())),
      transition: _transition,
    ),
    GetPage(
      name: Routes.supplierSignup,
      page: () => const SupplierSignUpScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => SupplierSignUpController())),
      transition: _transition,
    ),
    GetPage(
      name: Routes.partnerSignup,
      page: () => const DeliveryPartnerSignUpScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => DeliveryPartnerSignUpController())),
      transition: _transition,
    ),
    GetPage(
      name: Routes.applicationReview,
      page: () => const PartnerApplicationReviewScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => ApplicationReviewController())),
      transition: _transition,
    ),

    // ---------------- Customer ----------------
    GetPage(
      name: Routes.customerShell,
      page: () => const CustomerShellScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => CustomerShellController());
        Get.lazyPut(() => CustomerHomeController());
        Get.lazyPut(() => MyOrdersController());
        Get.lazyPut(() => MySubscriptionController());
        Get.lazyPut(() => CustomerAccountController());
      }),
      transition: _transition,
    ),
    GetPage(
      name: Routes.catalog,
      page: () => const CatalogScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => CatalogController())),
    ),
    GetPage(
      name: Routes.checkout,
      page: () => const CheckoutScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => CheckoutController())),
    ),
    GetPage(
      name: Routes.upiPayment,
      page: () => const UpiPaymentScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => UpiPaymentController())),
    ),
    GetPage(
      name: Routes.paymentStatus,
      page: () => const PaymentStatusScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => PaymentStatusController())),
      transition: _transition,
    ),
    GetPage(
      name: Routes.orderTracking,
      page: () => const OrderTrackingScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => OrderTrackingController())),
    ),
    GetPage(
      name: Routes.rateOrder,
      page: () => const RateOrderScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => RateOrderController())),
      transition: _transition,
    ),
    GetPage(
      name: Routes.subscriptionPlan,
      page: () => const SubscriptionPlanScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => SubscriptionPlanController())),
    ),
    // ---------------- Partners ----------------
    GetPage(
      name: Routes.supplierHome,
      page: () => const SupplierShellScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => SupplierShellController());
        Get.lazyPut(() => SupplierDashboardController());
        Get.lazyPut(() => SupplierOrdersController());
        Get.lazyPut(() => SupplierProductsController());
      }),
      transition: _transition,
    ),
    GetPage(
      name: Routes.supplierOrderTracking,
      page: () => const SupplierOrderTrackingScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => SupplierOrderTrackingController())),
    ),
    GetPage(
      name: Routes.partnerHome,
      page: () => const PartnerShellScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => PartnerShellController());
        // Home owns GPS sharing → created with the shell, not lazily.
        Get.put(PartnerHomeController());
        Get.lazyPut(() => PartnerEarningsController());
        Get.lazyPut(() => PartnerHistoryController());
      }),
      transition: _transition,
    ),
    GetPage(
      name: Routes.partnerDelivery,
      page: () => const PartnerDeliveryScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => PartnerDeliveryController())),
    ),
    GetPage(
      name: Routes.partnerBank,
      page: () => const PartnerBankScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => PartnerBankController())),
    ),
    // ---------------- Shared ----------------
    GetPage(
      name: Routes.myRatings,
      page: () => const MyRatingsScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => MyRatingsController())),
    ),
    GetPage(
      name: Routes.notifications,
      page: () => const NotificationsScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => NotificationsController())),
    ),
    GetPage(
      name: Routes.helpSupport,
      page: () => const HelpSupportScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => HelpSupportController())),
    ),
    GetPage(
      name: Routes.legal,
      page: () => const LegalScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => LegalController())),
    ),

    // ---------------- Customer: addresses, shops, account ----------------
    GetPage(
      name: Routes.addressForm,
      page: () => const AddressFormScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => AddressFormController())),
    ),
    GetPage(name: Routes.savedAddresses, page: () => const SavedAddressesScreen()),
    // Shop + product detail own their controllers (they can be stacked).
    GetPage(name: Routes.shopDetail, page: () => const ShopDetailScreen()),
    GetPage(name: Routes.productDetail, page: () => const ProductDetailScreen(), transition: _transition),
    GetPage(
      name: Routes.exploreSubscriptions,
      page: () => const ExploreSubscriptionsScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => ExploreSubscriptionsController())),
    ),
    GetPage(
      name: Routes.editProfile,
      page: () => const EditProfileScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => EditProfileController())),
    ),
    GetPage(
      name: Routes.refunds,
      page: () => const RefundsScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => RefundsController())),
    ),
    GetPage(
      name: Routes.invoices,
      page: () => const InvoicesScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => InvoicesController())),
    ),
    GetPage(
      name: Routes.invoiceDetail,
      page: () => const InvoiceDetailScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => InvoiceDetailController())),
    ),

    // ---------------- Supplier tools ----------------
    GetPage(
      name: Routes.supplierPayouts,
      page: () => const SupplierPayoutsScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => SupplierPayoutsController())),
    ),
    GetPage(
      name: Routes.supplierReports,
      page: () => const SupplierReportsScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => SupplierReportsController())),
    ),
    GetPage(
      name: Routes.supplierStock,
      page: () => const StockUpdateScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => StockUpdateController())),
    ),
    GetPage(
      name: Routes.supplierShopSettings,
      page: () => const ShopSettingsScreen(),
      binding: BindingsBuilder(() => Get.lazyPut(() => ShopSettingsController())),
    ),
  ];
}
