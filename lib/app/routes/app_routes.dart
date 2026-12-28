/// All named routes of the app. Use `Get.toNamed(Routes.x)` – never push
/// widgets directly, so navigation stays in one place.
abstract class Routes {
  Routes._();

  // Onboarding & auth
  static const splash = '/';
  static const login = '/login';
  static const customerSignup = '/customer-signup';
  static const supplierSignup = '/supplier-signup';
  static const partnerSignup = '/partner-signup';
  static const applicationReview = '/application-review';

  // Shared (every role)
  static const notifications = '/notifications';
  static const helpSupport = '/help';
  static const legal = '/legal';

  /// Supplier / delivery partner: ratings and reviews from customers.
  static const myRatings = '/my-ratings';

  // Customer
  static const customerShell = '/customer';
  static const catalog = '/customer/catalog';
  static const productDetail = '/customer/product';
  static const checkout = '/customer/checkout';
  static const upiPayment = '/customer/upi-payment';
  static const paymentStatus = '/customer/payment-status';
  static const orderTracking = '/customer/order-tracking';
  static const rateOrder = '/customer/rate-order';
  static const subscriptionPlan = '/customer/subscription-plan';
  static const exploreSubscriptions = '/customer/explore-subscriptions';
  static const shopDetail = '/customer/shop';
  static const addressForm = '/customer/address-form';
  static const savedAddresses = '/customer/addresses';
  static const editProfile = '/customer/profile';
  static const refunds = '/customer/refunds';
  static const invoices = '/customer/invoices';
  static const invoiceDetail = '/customer/invoice';

  // Supplier
  static const supplierHome = '/supplier';
  static const supplierOrderTracking = '/supplier/order-tracking';
  static const supplierPayouts = '/supplier/payouts';
  static const supplierReports = '/supplier/reports';
  static const supplierStock = '/supplier/stock';
  static const supplierShopSettings = '/supplier/shop-settings';

  // Delivery partner
  static const partnerHome = '/delivery-partner';
  static const partnerBank = '/delivery-partner/bank';
  static const partnerDelivery = '/delivery-partner/delivery';
}
