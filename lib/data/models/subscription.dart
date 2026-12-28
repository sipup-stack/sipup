import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/utils/json_utils.dart';

enum CanType { can20L, jar5L }

enum DeliveryFrequency { daily, alternateDays, twiceAWeek, weekly }

extension CanTypeInfo on CanType {
  String get label => this == CanType.can20L ? '20 Litre Can' : '5 Litre Jar';
  String get shortLabel => this == CanType.can20L ? '20L Can' : '5L Jar';
  int get depositPerUnit => this == CanType.can20L
      ? AppConstants.depositPer20LCan
      : AppConstants.depositPer5LJar;
}

extension DeliveryFrequencyInfo on DeliveryFrequency {
  String get label {
    switch (this) {
      case DeliveryFrequency.daily:
        return 'Daily';
      case DeliveryFrequency.alternateDays:
        return 'Alternate days';
      case DeliveryFrequency.twiceAWeek:
        return 'Twice a week';
      case DeliveryFrequency.weekly:
        return 'Weekly';
    }
  }

  /// Number of deliveries in a plan of [months] (30-day months).
  int deliveriesIn(int months) {
    final days = months * 30;
    switch (this) {
      case DeliveryFrequency.daily:
        return days;
      case DeliveryFrequency.alternateDays:
        return days ~/ 2;
      case DeliveryFrequency.twiceAWeek:
        return (days / 7 * 2).floor();
      case DeliveryFrequency.weekly:
        return days ~/ 7;
    }
  }

  /// Gap in days between two deliveries (approx. for twice a week).
  int get intervalDays {
    switch (this) {
      case DeliveryFrequency.daily:
        return 1;
      case DeliveryFrequency.alternateDays:
        return 2;
      case DeliveryFrequency.twiceAWeek:
        return 3;
      case DeliveryFrequency.weekly:
        return 7;
    }
  }
}

/// A verified local 20L / 5L supplier who serves subscriptions directly.
class WaterSupplier {
  final String id;
  final String name;
  final String area;
  final double distanceKm;
  final double rating;
  final int reviews;
  final List<String> tags;
  final bool isVerified;
  final bool isNew;
  final String city;
  final String address;
  final String? shopPhoto;
  final bool isShopOpen;
  final bool offersSubscription;
  final double? lat;
  final double? lng;

  /// Price per unit by plan length in months: {3: 45, 6: 43, 12: 40}.
  final Map<int, int> canPriceByMonths;
  final Map<int, int> jarPriceByMonths;

  const WaterSupplier({
    required this.id,
    required this.name,
    required this.area,
    required this.distanceKm,
    required this.rating,
    required this.reviews,
    required this.tags,
    required this.canPriceByMonths,
    required this.jarPriceByMonths,
    this.isVerified = true,
    this.isNew = false,
    this.isPromoted = false,
    this.city = '',
    this.address = '',
    this.shopPhoto,
    this.isShopOpen = true,
    this.offersSubscription = true,
    this.lat,
    this.lng,
  });

  /// "Shankar Nagar, Raipur"
  String get place => [area, city].where((p) => p.isNotEmpty).join(', ');

  /// Lowest 20L can price (12-month plan) for "from ₹40 / can".
  int? get fromPrice => canPriceByMonths.values.isEmpty ? null : canPriceByMonths.values.reduce((a, b) => a < b ? a : b);

  final bool isPromoted;

  /// `GET /catalog/subscription-suppliers` and home `subscriptionSuppliers`.
  factory WaterSupplier.fromJson(dynamic json) {
    final j = Json.map(json);
    return WaterSupplier(
      id: Json.string(j['id']),
      name: Json.string(j['name']),
      area: Json.string(j['area']),
      distanceKm: Json.decimal(j['distanceKm']),
      rating: Json.decimal(j['rating']),
      reviews: Json.integer(j['reviews']),
      tags: Json.strings(j['tags']),
      isVerified: Json.boolean(j['isVerified'], true),
      isNew: Json.boolean(j['isNew']),
      isPromoted: Json.boolean(j['isPromoted']),
      city: Json.string(j['city']),
      address: Json.string(j['address']),
      shopPhoto: Json.url(j['shopPhoto']),
      isShopOpen: Json.boolean(j['isShopOpen'], true),
      offersSubscription: Json.boolean(j['offersSubscription'], true),
      lat: Json.decimalOrNull(j['lat']),
      lng: Json.decimalOrNull(j['lng']),
      canPriceByMonths: _priceTable(j['canPriceByMonths']),
      jarPriceByMonths: _priceTable(j['jarPriceByMonths']),
    );
  }

  /// `{ "3": 45, "6": 43 }` → `{3: 45, 6: 43}` (missing prices are skipped).
  static Map<int, int> _priceTable(dynamic json) {
    final table = <int, int>{};
    Json.map(json).forEach((key, value) {
      final months = int.tryParse(key);
      final price = Json.integerOrNull(value);
      if (months != null && price != null) table[months] = price;
    });
    return table;
  }

  /// Placeholder when the API does not include the supplier.
  static const unknown = WaterSupplier(
    id: '',
    name: 'Local supplier',
    area: '',
    distanceKm: 0,
    rating: 0,
    reviews: 0,
    tags: [],
    canPriceByMonths: {},
    jarPriceByMonths: {},
  );

  int priceFor(CanType type, int months) {
    final table = type == CanType.can20L ? canPriceByMonths : jarPriceByMonths;
    if (table.isEmpty) return 0;
    return table[months] ?? table.values.first;
  }

  String get distanceLabel => distanceKm <= 0
      ? ''
      : distanceKm < 1
          ? '${(distanceKm * 1000).round()} m'
          : '${distanceKm.toStringAsFixed(1)} km';
}

class ActiveSubscription {
  /// Subscription number shown to people (e.g. "SUB12345").
  final String id;

  /// Database id used in API paths.
  final String subscriptionId;
  final CanType canType;
  final int units;
  final DeliveryFrequency frequency;
  final String timeSlot;
  final int months;
  final WaterSupplier supplier;
  final DateTime startDate;
  final int pricePerUnit;
  final int deposit;
  final int totalPaid;
  final int deliveredCount;
  final DateTime? pausedUntil;
  final Set<DateTime> skippedDates;
  final int? serverTotalDeliveries;
  final DateTime? serverNextDelivery;
  final String status;

  const ActiveSubscription({
    required this.id,
    this.subscriptionId = '',
    this.serverTotalDeliveries,
    this.serverNextDelivery,
    this.status = 'active',
    required this.canType,
    required this.units,
    required this.frequency,
    required this.timeSlot,
    required this.months,
    required this.supplier,
    required this.startDate,
    required this.pricePerUnit,
    required this.deposit,
    required this.totalPaid,
    this.deliveredCount = 0,
    this.pausedUntil,
    this.skippedDates = const {},
  });

  /// `GET /subscriptions/active` and the payment result.
  factory ActiveSubscription.fromJson(dynamic json) {
    final j = Json.map(json);
    final supplierJson = Json.mapOrNull(j['supplier']);
    return ActiveSubscription(
      id: Json.string(j['id']),
      subscriptionId: Json.string(j['subscriptionId']),
      canType: Json.enumByName(CanType.values, j['canType'], CanType.can20L),
      units: Json.integer(j['units'], 1),
      frequency: Json.enumByName(DeliveryFrequency.values, j['frequency'], DeliveryFrequency.daily),
      timeSlot: Json.string(j['timeSlot']),
      months: Json.integer(j['months'], AppConstants.minSubscriptionMonths),
      supplier: supplierJson == null ? WaterSupplier.unknown : WaterSupplier.fromJson(supplierJson),
      startDate: Json.date(j['startDate']),
      pricePerUnit: Json.integer(j['pricePerUnit']),
      deposit: Json.integer(j['deposit']),
      totalPaid: Json.integer(j['totalPaid']),
      deliveredCount: Json.integer(j['deliveredCount']),
      pausedUntil: Json.dateOrNull(j['pausedUntil']),
      skippedDates: Json.list(j['skippedDates'], Json.dateOrNull).whereType<DateTime>().toSet(),
      serverTotalDeliveries: Json.integerOrNull(j['totalDeliveries']),
      serverNextDelivery: Json.dateOrNull(j['nextDelivery']),
      status: Json.string(j['status'], 'active'),
    );
  }

  bool get isActive => status == 'active';

  int get totalDeliveries => serverTotalDeliveries ?? frequency.deliveriesIn(months);
  DateTime get endDate => startDate.add(Duration(days: months * 30));
  int get dayNumber => DateTime.now().difference(startDate).inDays + 1;
  double get progress => (dayNumber / (months * 30)).clamp(0.0, 1.0);
  bool get isPaused => pausedUntil != null && pausedUntil!.isAfter(DateTime.now());

  bool isSkipped(DateTime day) =>
      skippedDates.any((d) => d.year == day.year && d.month == day.month && d.day == day.day);

  /// True when a delivery is planned on [day] by the plan's frequency.
  bool isDeliveryDay(DateTime day) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final target = DateTime(day.year, day.month, day.day);
    final diff = target.difference(start).inDays;
    if (diff < 0 || target.isAfter(endDate)) return false;
    return diff % frequency.intervalDays == 0;
  }

  /// Next planned delivery (from the server when available).
  DateTime get nextDelivery => serverNextDelivery ?? _computedNextDelivery;

  /// Next planned delivery after today that is not skipped and not paused.
  DateTime get _computedNextDelivery {
    final today = DateTime.now();
    var day = DateTime(today.year, today.month, today.day).add(const Duration(days: 1));
    for (var i = 0; i < 60; i++) {
      final blockedByPause = pausedUntil != null && !day.isAfter(pausedUntil!);
      if (isDeliveryDay(day) && !isSkipped(day) && !blockedByPause) return day;
      day = day.add(const Duration(days: 1));
    }
    return day;
  }

  ActiveSubscription copyWith({
    int? units,
    DeliveryFrequency? frequency,
    String? timeSlot,
    DateTime? pausedUntil,
    bool clearPause = false,
    Set<DateTime>? skippedDates,
  }) {
    return ActiveSubscription(
      id: id,
      subscriptionId: subscriptionId,
      serverTotalDeliveries: serverTotalDeliveries,
      // Local edits change the schedule → let the app recompute it.
      serverNextDelivery: null,
      status: status,
      canType: canType,
      units: units ?? this.units,
      frequency: frequency ?? this.frequency,
      timeSlot: timeSlot ?? this.timeSlot,
      months: months,
      supplier: supplier,
      startDate: startDate,
      pricePerUnit: pricePerUnit,
      deposit: deposit,
      totalPaid: totalPaid,
      deliveredCount: deliveredCount,
      pausedUntil: clearPause ? null : (pausedUntil ?? this.pausedUntil),
      skippedDates: skippedDates ?? this.skippedDates,
    );
  }
}
