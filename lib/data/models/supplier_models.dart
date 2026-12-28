import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/json_utils.dart';

/// Product a supplier lists: brand, size, MRP, price in app, stock and photos.
/// [earningPerUnit] is what the supplier gets per unit (app price minus SipUp commission).
class SupplierProduct {
  final String id;
  final String brand;
  final String size;
  final int sizeMl;
  final int? mrp;
  final int? appPrice;
  final int earningPerUnit;
  final int stock;
  final bool isActive;
  final String description;
  final List<String> images;
  final double rating;
  final int ratingCount;

  const SupplierProduct({
    required this.id,
    required this.brand,
    required this.size,
    this.sizeMl = 0,
    this.mrp,
    this.appPrice,
    this.earningPerUnit = 0,
    required this.stock,
    this.isActive = true,
    this.description = '',
    this.images = const [],
    this.rating = 0,
    this.ratingCount = 0,
  });

  /// `GET /suppliers/me/products`.
  factory SupplierProduct.fromJson(dynamic json) {
    final j = Json.map(json);
    return SupplierProduct(
      id: Json.string(j['id']),
      brand: Json.string(j['brand']),
      size: Json.string(j['size']),
      sizeMl: Json.integer(j['sizeMl']),
      mrp: Json.integerOrNull(j['mrp']),
      appPrice: Json.integerOrNull(j['appPrice']),
      earningPerUnit: Json.integer(j['earningPerUnit'] ?? j['wholesalePrice']),
      stock: Json.integer(j['stock']),
      isActive: Json.boolean(j['isActive'], true),
      description: Json.string(j['description']),
      images: Json.urls(j['images']),
      rating: Json.decimal(j['rating']),
      ratingCount: Json.integer(j['ratingCount']),
    );
  }

  static const int lowStockLimit = 10;

  /// Older code used the wholesale price; it is now the supplier's earning per unit.
  int get wholesalePrice => earningPerUnit;

  String get title => '$brand $size';
  String? get image => images.isEmpty ? null : images.first;
  bool get isLowStock => stock > 0 && stock <= lowStockLimit;
  bool get isOutOfStock => stock == 0;
  bool get isCan => size.contains('20L') || size.contains('5L') || sizeMl >= 5000;

  SupplierProduct copyWith({int? stock, bool? isActive}) {
    return SupplierProduct(
      id: id,
      brand: brand,
      size: size,
      sizeMl: sizeMl,
      mrp: mrp,
      appPrice: appPrice,
      earningPerUnit: earningPerUnit,
      stock: stock ?? this.stock,
      isActive: isActive ?? this.isActive,
      description: description,
      images: images,
      rating: rating,
      ratingCount: ratingCount,
    );
  }
}

enum SupplierOrderKind { retail, subscription, bulk }

extension SupplierOrderKindX on SupplierOrderKind {
  String get label {
    switch (this) {
      case SupplierOrderKind.retail:
        return 'Retail';
      case SupplierOrderKind.subscription:
        return '20L Subscription';
      case SupplierOrderKind.bulk:
        return 'Bulk';
    }
  }

  BadgeTone get tone {
    switch (this) {
      case SupplierOrderKind.retail:
        return BadgeTone.info;
      case SupplierOrderKind.subscription:
        return BadgeTone.violet;
      case SupplierOrderKind.bulk:
        return BadgeTone.neutral;
    }
  }
}

/// Order lifecycle as seen by the supplier.
/// new → accepted (packing) → ready for pickup → picked up → delivered.
enum SupplierOrderStatus { newOrder, accepted, readyForPickup, pickedUp, delivered, rejected }

extension SupplierOrderStatusX on SupplierOrderStatus {
  String get label {
    switch (this) {
      case SupplierOrderStatus.newOrder:
        return 'New';
      case SupplierOrderStatus.accepted:
        return 'To pack';
      case SupplierOrderStatus.readyForPickup:
        return 'Ready for pickup';
      case SupplierOrderStatus.pickedUp:
        return 'Out for delivery';
      case SupplierOrderStatus.delivered:
        return 'Delivered';
      case SupplierOrderStatus.rejected:
        return 'Rejected';
    }
  }

  BadgeTone get tone {
    switch (this) {
      case SupplierOrderStatus.newOrder:
        return BadgeTone.warning;
      case SupplierOrderStatus.accepted:
      case SupplierOrderStatus.readyForPickup:
      case SupplierOrderStatus.pickedUp:
        return BadgeTone.info;
      case SupplierOrderStatus.delivered:
        return BadgeTone.success;
      case SupplierOrderStatus.rejected:
        return BadgeTone.error;
    }
  }

  /// "New" tab: confirmed by SipUp and waiting to be packed (or a 20L day to deliver).
  bool get isNew => this == SupplierOrderStatus.newOrder || this == SupplierOrderStatus.accepted;

  /// "Active" tab: packed and with the delivery partner.
  bool get isActive => this == SupplierOrderStatus.readyForPickup || this == SupplierOrderStatus.pickedUp;

  bool get isClosed => this == SupplierOrderStatus.delivered || this == SupplierOrderStatus.rejected;
}

class SupplierOrder {
  /// Order number shown to people.
  final String id;

  /// Database id used in API paths.
  final String orderId;
  final String customerName;
  final String? customerMobile;
  final String area;
  final String address;
  final double distanceKm;
  final List<String> items;
  final int amount;
  final SupplierOrderKind kind;
  final SupplierOrderStatus status;
  final DateTime placedAt;
  final DateTime? scheduledFor;
  final String? timeSlot;
  final String? partnerName;

  /// What the customer paid (amount = supplier's share).
  final int customerPaid;

  const SupplierOrder({
    required this.id,
    this.orderId = '',
    required this.customerName,
    this.customerMobile,
    required this.area,
    this.address = '',
    this.scheduledFor,
    this.timeSlot,
    this.partnerName,
    this.customerPaid = 0,
    required this.distanceKm,
    required this.items,
    required this.amount,
    required this.kind,
    required this.status,
    required this.placedAt,
  });

  /// `GET /suppliers/me/orders` (orders[]) and order actions.
  factory SupplierOrder.fromJson(dynamic json) {
    final j = Json.map(json);
    return SupplierOrder(
      id: Json.string(j['id']),
      orderId: Json.string(j['orderId']),
      customerName: Json.string(j['customerName'], 'Customer'),
      customerMobile: Json.stringOrNull(j['customerMobile']),
      area: Json.string(j['area']),
      address: Json.string(j['address']),
      distanceKm: Json.decimal(j['distanceKm']),
      items: Json.strings(j['items']),
      amount: Json.integer(j['amount']),
      customerPaid: Json.integer(j['customerPaid']),
      kind: Json.enumByName(SupplierOrderKind.values, j['kind'], SupplierOrderKind.retail),
      status: Json.enumByName(SupplierOrderStatus.values, j['status'], SupplierOrderStatus.newOrder),
      placedAt: Json.date(j['placedAt']),
      scheduledFor: Json.dateOrNull(j['scheduledFor']),
      timeSlot: Json.stringOrNull(j['timeSlot']),
      partnerName: Json.stringOrNull(j['partnerName']),
    );
  }

  String get itemsLine => items.join(' · ');

  /// A delivery partner is on the way (map tracking is useful).
  bool get isTrackable => status == SupplierOrderStatus.pickedUp ||
      (status == SupplierOrderStatus.readyForPickup && partnerName != null);

  SupplierOrder copyWith({SupplierOrderStatus? status}) {
    return SupplierOrder(
      id: id,
      orderId: orderId,
      customerName: customerName,
      customerMobile: customerMobile,
      address: address,
      scheduledFor: scheduledFor,
      timeSlot: timeSlot,
      partnerName: partnerName,
      customerPaid: customerPaid,
      area: area,
      distanceKm: distanceKm,
      items: items,
      amount: amount,
      kind: kind,
      status: status ?? this.status,
      placedAt: placedAt,
    );
  }
}

enum PayoutStatus { paid, processing }

class SupplierPayout {
  final String id;
  final String? reference;
  final DateTime date;
  final int amount;
  final int orders;
  final PayoutStatus status;

  const SupplierPayout({
    this.id = '',
    this.reference,
    required this.date,
    required this.amount,
    required this.orders,
    required this.status,
  });

  /// `GET /suppliers/me/payouts` (payouts[]).
  factory SupplierPayout.fromJson(dynamic json) {
    final j = Json.map(json);
    return SupplierPayout(
      id: Json.string(j['id']),
      reference: Json.stringOrNull(j['reference']),
      date: Json.date(j['date']),
      amount: Json.integer(j['amount']),
      orders: Json.integer(j['orders']),
      status: Json.enumByName(PayoutStatus.values, j['status'], PayoutStatus.processing),
    );
  }
}


/// One line of the payout statement (bank-statement style).
class StatementEntry {
  final String id;
  final DateTime date;

  /// credit (delivered order) | debit (payout sent) | pending (payout processing)
  final String kind;
  final String title;
  final String subtitle;
  final int amount;
  final int balance;

  const StatementEntry({
    required this.id,
    required this.date,
    required this.kind,
    required this.title,
    this.subtitle = '',
    required this.amount,
    this.balance = 0,
  });

  bool get isCredit => kind == 'credit';
  bool get isDebit => kind == 'debit';

  factory StatementEntry.fromJson(dynamic json) {
    final j = Json.map(json);
    return StatementEntry(
      id: Json.string(j['id']),
      date: Json.date(j['date']),
      kind: Json.string(j['kind'], 'credit'),
      title: Json.string(j['title']),
      subtitle: Json.string(j['subtitle']),
      amount: Json.integer(j['amount']),
      balance: Json.integer(j['balance']),
    );
  }
}

/// `GET /suppliers/me/statement` – Payouts screen.
class PayoutStatement {
  /// Item value customers paid for this shop's delivered orders.
  final int totalSales;
  final int totalEarned;
  final int paidOut;
  final int processing;
  final int unsettled;
  final int balance;
  final int deliveredOrders;
  final String payoutCycle;
  final List<StatementEntry> entries;
  final List<({DateTime? date, String title, int amount})> fees;

  /// Still owed by SipUp (earned − received).
  int get pending => totalEarned - paidOut < 0 ? 0 : totalEarned - paidOut;

  const PayoutStatement({
    this.totalSales = 0,
    this.totalEarned = 0,
    this.paidOut = 0,
    this.processing = 0,
    this.unsettled = 0,
    this.balance = 0,
    this.deliveredOrders = 0,
    this.payoutCycle = '',
    this.entries = const [],
    this.fees = const [],
  });

  factory PayoutStatement.fromJson(dynamic json) {
    final j = Json.map(json);
    final s = Json.map(j['summary']);
    return PayoutStatement(
      totalSales: Json.integer(s['totalSales']),
      totalEarned: Json.integer(s['totalEarned']),
      paidOut: Json.integer(s['paidOut']),
      processing: Json.integer(s['processing']),
      unsettled: Json.integer(s['unsettled']),
      balance: Json.integer(s['balance']),
      deliveredOrders: Json.integer(s['deliveredOrders']),
      payoutCycle: Json.string(s['payoutCycle']),
      entries: Json.list(j['entries'], StatementEntry.fromJson),
      fees: Json.list(j['fees'], (f) {
        final m = Json.map(f);
        return (date: Json.dateOrNull(m['date']), title: Json.string(m['title']), amount: Json.integer(m['amount']));
      }),
    );
  }
}

/// A day bar in the monthly report chart.
class ReportDay {
  final String date;
  final int day;
  final int orders;
  final int earnings;

  const ReportDay({required this.date, required this.day, this.orders = 0, this.earnings = 0});

  factory ReportDay.fromJson(dynamic json) {
    final j = Json.map(json);
    return ReportDay(
      date: Json.string(j['date']),
      day: Json.integer(j['day']),
      orders: Json.integer(j['orders']),
      earnings: Json.integer(j['earnings']),
    );
  }
}

/// `GET /suppliers/me/reports/monthly?month=2026-12`.
class SupplierMonthlyReport {
  final String month;
  final String label;
  final int ordersReceived;
  final int delivered;
  final int rejected;
  final int cancelled;
  final int earnings;
  final int sales;
  final int unitsSold;
  final int averageOrderEarning;
  final int newSubscribers;
  final int activeSubscribers;
  final Map<String, ({int orders, int earnings})> byType;
  final int subscriptionCans;
  final List<ReportDay> daily;
  final ReportDay? bestDay;
  final List<({String title, int quantity, int sales, int earnings})> topProducts;
  final int previousEarnings;
  final int? changePercent;

  const SupplierMonthlyReport({
    required this.month,
    required this.label,
    this.ordersReceived = 0,
    this.delivered = 0,
    this.rejected = 0,
    this.cancelled = 0,
    this.earnings = 0,
    this.sales = 0,
    this.unitsSold = 0,
    this.averageOrderEarning = 0,
    this.newSubscribers = 0,
    this.activeSubscribers = 0,
    this.byType = const {},
    this.subscriptionCans = 0,
    this.daily = const [],
    this.bestDay,
    this.topProducts = const [],
    this.previousEarnings = 0,
    this.changePercent,
  });

  factory SupplierMonthlyReport.fromJson(dynamic json) {
    final j = Json.map(json);
    final t = Json.map(j['totals']);
    final types = Json.map(j['byType']);
    final prev = Json.map(j['previousMonth']);
    ({int orders, int earnings}) typeOf(String key) {
      final m = Json.map(types[key]);
      return (orders: Json.integer(m['orders']), earnings: Json.integer(m['earnings']));
    }

    return SupplierMonthlyReport(
      month: Json.string(j['month']),
      label: Json.string(j['label']),
      ordersReceived: Json.integer(t['ordersReceived']),
      delivered: Json.integer(t['delivered']),
      rejected: Json.integer(t['rejected']),
      cancelled: Json.integer(t['cancelled']),
      earnings: Json.integer(t['earnings']),
      sales: Json.integer(t['sales']),
      unitsSold: Json.integer(t['unitsSold']),
      averageOrderEarning: Json.integer(t['averageOrderEarning']),
      newSubscribers: Json.integer(t['newSubscribers']),
      activeSubscribers: Json.integer(t['activeSubscribers']),
      byType: {for (final k in ['retail', 'bulk', 'subscription']) k: typeOf(k)},
      subscriptionCans: Json.integer(Json.map(types['subscription'])['cans']),
      daily: Json.list(j['daily'], ReportDay.fromJson),
      bestDay: j['bestDay'] == null ? null : ReportDay.fromJson(j['bestDay']),
      topProducts: Json.list(j['topProducts'], (p) {
        final m = Json.map(p);
        return (
          title: Json.string(m['title']),
          quantity: Json.integer(m['quantity']),
          sales: Json.integer(m['sales']),
          earnings: Json.integer(m['earnings']),
        );
      }),
      previousEarnings: Json.integer(prev['earnings']),
      changePercent: Json.integerOrNull(prev['changePercent']),
    );
  }
}

/// Month picker row: `GET /suppliers/me/reports/months`.
class ReportMonth {
  final String month;
  final String label;
  final int orders;
  final int earnings;

  const ReportMonth({required this.month, required this.label, this.orders = 0, this.earnings = 0});

  factory ReportMonth.fromJson(dynamic json) {
    final j = Json.map(json);
    return ReportMonth(
      month: Json.string(j['month']),
      label: Json.string(j['label']),
      orders: Json.integer(j['orders']),
      earnings: Json.integer(j['earnings']),
    );
  }
}
