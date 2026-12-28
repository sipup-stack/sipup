/// Every backend path in one place (relative to `/api`).
/// Repositories use these; screens and controllers never build URLs.
class ApiEndpoints {
  ApiEndpoints._();

  // ---- Auth ----
  static const sendOtp = '/auth/send-otp';
  static const verifyOtp = '/auth/verify-otp';
  static const me = '/auth/me';
  static const logout = '/auth/logout';
  static const switchRole = '/auth/switch-role';

  // ---- Customer profile & addresses ----
  static const profile = '/users/me';
  static const pushToken = '/users/me/push-token';
  static const addresses = '/users/me/addresses';
  static String address(String id) => '/users/me/addresses/$id';
  static String primaryAddress(String id) => '/users/me/addresses/$id/primary';

  // ---- Catalog (public, token optional) ----
  static const config = '/catalog/config';
  static const home = '/catalog/home';
  static const products = '/catalog/products';
  static String product(String id) => '/catalog/products/$id';
  static const bulkProducts = '/catalog/bulk-products';
  static const subscriptionSuppliers = '/catalog/subscription-suppliers';
  static const serviceability = '/catalog/serviceability';
  static const brands = '/catalog/brands';
  static const banners = '/catalog/banners';
  static const supplierBrandSuggestions = '/catalog/supplier-brands';
  static String shop(String id) => '/catalog/suppliers/$id';

  // ---- Notifications (bell icon, every role) ----
  static const notifications = '/notifications';
  static const notificationsUnread = '/notifications/unread-count';
  static const notificationsReadAll = '/notifications/read-all';
  static String notificationRead(String id) => '/notifications/$id/read';

  // ---- Help & support, legal ----
  static const help = '/support/help';
  static const supportTickets = '/support/tickets';
  static String legal(String key) => '/support/legal/$key';

  // ---- Customer orders ----
  static const orders = '/orders';
  static const orderQuote = '/orders/quote';
  static String order(String id) => '/orders/$id';
  static String orderTracking(String id) => '/orders/$id/tracking';
  static String payQuote(String id) => '/orders/$id/pay';
  static String cancelOrder(String id) => '/orders/$id/cancel';
  static String rateOrder(String id) => '/orders/$id/rate';

  // ---- Subscriptions ----
  static const subscriptions = '/subscriptions';
  static const subscriptionQuote = '/subscriptions/quote';
  static const activeSubscription = '/subscriptions/active';
  static String subscription(String id) => '/subscriptions/$id';
  static String skipDelivery(String id) => '/subscriptions/$id/skip';
  static String pauseSubscription(String id) => '/subscriptions/$id/pause';
  static String resumeSubscription(String id) => '/subscriptions/$id/resume';
  static String cancelSubscription(String id) => '/subscriptions/$id/cancel';

  // ---- Payments (mock Razorpay on the server for now) ----
  static const verifyPayment = '/payments/verify';
  static const upiSubmit = '/payments/upi-submit';
  static String paymentStatus(String gatewayOrderId) => '/payments/$gatewayOrderId';
  static const refunds = '/payments/refunds';
  static const invoices = '/payments/invoices';
  static String invoice(String id) => '/payments/invoices/$id';

  // ---- Supplier ----
  static const supplierRegister = '/suppliers/register';
  static const supplierMe = '/suppliers/me';
  static const supplierShopStatus = '/suppliers/me/shop-status';
  static const supplierDashboard = '/suppliers/me/dashboard';
  static const supplierProducts = '/suppliers/me/products';
  static String supplierProduct(String id) => '/suppliers/me/products/$id';
  static String supplierProductStock(String id) => '/suppliers/me/products/$id/stock';
  static const supplierStock = '/suppliers/me/stock';
  static const supplierStatement = '/suppliers/me/statement';
  static const supplierReportMonthly = '/suppliers/me/reports/monthly';
  static const supplierReportMonths = '/suppliers/me/reports/months';
  static const supplierSubscriptions = '/suppliers/me/subscriptions';
  static const supplierOrders = '/suppliers/me/orders';
  static String supplierOrderAction(String id, String action) => '/suppliers/me/orders/$id/$action';
  static String supplierOrderTracking(String id) => '/suppliers/me/orders/$id/tracking';
  static const supplierSubscriptionPrices = '/suppliers/me/subscription-prices';
  static const supplierPlan = '/suppliers/me/plan';
  static const supplierPlanPay = '/suppliers/me/plan/pay';
  static const supplierPromotion = '/suppliers/me/promotion';
  static const supplierRatings = '/suppliers/me/ratings';
  static const supplierPayouts = '/suppliers/me/payouts';

  // ---- Delivery partner ----
  static const partnerRegister = '/partners/register';
  static const partnerMe = '/partners/me';
  static const partnerStatus = '/partners/me/status';
  static const partnerAssigned = '/partners/me/assigned';
  static const partnerRequests = '/partners/me/requests';
  static String partnerRequestAction(String id, String action) => '/partners/me/requests/$id/$action';
  static const partnerActive = '/partners/me/active';
  static String partnerOrderAction(String id, String action) => '/partners/me/orders/$id/$action';
  static const partnerRatings = '/partners/me/ratings';
  static const partnerHistory = '/partners/me/history';
  static const partnerEarnings = '/partners/me/earnings';
}
