import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/core/services/location_service.dart';
import 'package:sipup_app/core/services/payment_service.dart';
import 'package:sipup_app/core/services/realtime_service.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/storage/local_storage_service.dart';
import 'package:sipup_app/data/repositories/account_repository.dart';
import 'package:sipup_app/data/repositories/auth_repository.dart';
import 'package:sipup_app/data/repositories/catalog_repository.dart';
import 'package:sipup_app/data/repositories/order_repository.dart';
import 'package:sipup_app/data/repositories/partner_repository.dart';
import 'package:sipup_app/data/repositories/payment_repository.dart';
import 'package:sipup_app/data/repositories/subscription_repository.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/data/repositories/user_repository.dart';
import 'package:sipup_app/screens/customer/cart/cart_controller.dart';

/// App-wide singletons. [LocalStorageService] is registered in `main()`
/// (it needs async init); everything else is wired here.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    final storage = LocalStorageService.to;

    // ---- Core ----
    final api = Get.put(ApiProvider(storage: storage), permanent: true);
    final realtime = Get.put(RealtimeService(), permanent: true);
    Get.put(LocationService(), permanent: true);
    Get.put(PaymentService(), permanent: true);

    // ---- Repositories (one per feature, all share ApiProvider) ----
    Get.put(AuthRepository(api), permanent: true);
    Get.put(UserRepository(api), permanent: true);
    Get.put(CatalogRepository(api), permanent: true);
    Get.put(OrderRepository(api), permanent: true);
    Get.put(SubscriptionRepository(api), permanent: true);
    Get.put(PaymentRepository(api), permanent: true);
    Get.put(AccountRepository(api, realtime), permanent: true);
    // Role panels: created on first use.
    Get.lazyPut(() => SupplierRepository(api), fenix: true);
    Get.lazyPut(() => PartnerRepository(api), fenix: true);

    // ---- Session (needs the repositories above) ----
    Get.put(SessionService(storage: storage, api: api, realtime: realtime), permanent: true);
    Get.put(CartController(), permanent: true);
  }
}
