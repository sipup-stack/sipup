import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/data/models/delivery_address.dart';
import 'package:sipup_app/data/models/payment_models.dart';
import 'package:sipup_app/data/models/subscription.dart';

/// 20L / 5L subscriptions. [active] is reactive for the My Subscription tab.
class SubscriptionRepository extends GetxService {
  static SubscriptionRepository get to => Get.find<SubscriptionRepository>();

  SubscriptionRepository(this._api);
  final ApiProvider _api;

  final active = Rxn<ActiveSubscription>();

  ActiveSubscription? _parse(dynamic json) => json == null ? null : ActiveSubscription.fromJson(json);

  Future<ActiveSubscription?> fetchActive() async {
    final res = await _api.get(ApiEndpoints.activeSubscription, parser: _parse);
    active.value = res.data;
    return res.data;
  }

  /// Creates the subscription with a pending payment (activated after payment).
  Future<SubscriptionCheckout> create({
    required String supplierId,
    required CanType canType,
    required int units,
    required DeliveryFrequency frequency,
    required int months,
    required String timeSlot,
    required String paymentMethod,
    DeliveryAddress? address,
  }) async {
    final res = await _api.post(
      ApiEndpoints.subscriptions,
      body: {
        'supplierId': supplierId,
        'canType': canType.name,
        'units': units,
        'frequency': frequency.name,
        'months': months,
        'timeSlot': timeSlot,
        'paymentMethod': paymentMethod,
        if (address?.id != null) 'addressId': address!.id,
        if (address != null && address.id == null && !address.isEmpty) 'address': address.toJson(),
      },
      parser: SubscriptionCheckout.fromJson,
    );
    return res.data;
  }

  Future<ActiveSubscription> update(String subscriptionId, {int? units, String? timeSlot}) =>
      _call(() => _api.patch(
            ApiEndpoints.subscription(subscriptionId),
            body: {if (units != null) 'units': units, if (timeSlot != null) 'timeSlot': timeSlot},
            parser: ActiveSubscription.fromJson,
          ));

  Future<ActiveSubscription> skip(String subscriptionId, {DateTime? date}) =>
      _call(() => _api.post(
            ApiEndpoints.skipDelivery(subscriptionId),
            body: {if (date != null) 'date': Json.day(date)},
            parser: ActiveSubscription.fromJson,
          ));

  Future<ActiveSubscription> pause(String subscriptionId, {required int days}) =>
      _call(() => _api.post(
            ApiEndpoints.pauseSubscription(subscriptionId),
            body: {'days': days},
            parser: ActiveSubscription.fromJson,
          ));

  Future<ActiveSubscription> resume(String subscriptionId) => _call(() => _api.post(
        ApiEndpoints.resumeSubscription(subscriptionId),
        parser: ActiveSubscription.fromJson,
      ));

  Future<ActiveSubscription> cancel(String subscriptionId) async {
    final res = await _api.post(
      ApiEndpoints.cancelSubscription(subscriptionId),
      parser: ActiveSubscription.fromJson,
    );
    active.value = null;
    return res.data;
  }

  /// Runs an update and publishes the new state.
  Future<ActiveSubscription> _call(Future<ApiResponse<ActiveSubscription>> Function() request) async {
    final res = await request();
    active.value = res.data;
    return res.data;
  }

  void clear() => active.value = null;
}
