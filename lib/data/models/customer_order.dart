import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/json_utils.dart';

enum OrderType { retail, bulk, subscription, customPackaging }

enum OrderStatus {
  placed,
  confirmed,
  packed,
  pickedUp,
  onTheWay,
  delivered,
  scheduled,
  quoteInReview,
  cancelled,
}

extension OrderTypeLabel on OrderType {
  String get label {
    switch (this) {
      case OrderType.retail:
        return 'Retail';
      case OrderType.bulk:
        return 'Bulk / Corporate';
      case OrderType.subscription:
        return 'Subscription';
      case OrderType.customPackaging:
        return 'Custom Packaging';
    }
  }
}

extension OrderStatusUi on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.placed:
        return 'Ordered';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.packed:
        return 'Packed';
      case OrderStatus.pickedUp:
        return 'Picked up';
      case OrderStatus.onTheWay:
        return 'On the way';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.scheduled:
        return 'Scheduled';
      case OrderStatus.quoteInReview:
        return 'Quote in review';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  BadgeTone get tone {
    switch (this) {
      case OrderStatus.delivered:
        return BadgeTone.success;
      case OrderStatus.scheduled:
        return BadgeTone.warning;
      case OrderStatus.quoteInReview:
        return BadgeTone.violet;
      case OrderStatus.cancelled:
        return BadgeTone.error;
      default:
        return BadgeTone.info;
    }
  }

  /// Orders whose status timeline is still moving.
  bool get isTrackable =>
      this == OrderStatus.placed ||
      this == OrderStatus.confirmed ||
      this == OrderStatus.packed ||
      this == OrderStatus.pickedUp ||
      this == OrderStatus.onTheWay;
}

/// One reached step of the order timeline (`timeline` in the API).
class OrderTimelineEntry {
  final OrderStatus status;
  final DateTime at;
  final String note;

  const OrderTimelineEntry({required this.status, required this.at, this.note = ''});

  factory OrderTimelineEntry.fromJson(dynamic json) {
    final j = Json.map(json);
    return OrderTimelineEntry(
      status: Json.enumByName(OrderStatus.values, j['status'], OrderStatus.placed),
      at: Json.date(j['at']),
      note: Json.string(j['note']),
    );
  }
}

/// One step of the 7-step tracker sent by the API (`tracker.steps`):
/// placed, confirmed, packed, partnerAssigned, pickedUp, onTheWay, delivered.
/// "Delivery partner assigned" can come before or after "Ready for pickup";
/// the API already sends the steps in the order they happened.
class TrackerStep {
  final String key;
  final String label;
  final bool done;
  final DateTime? at;

  const TrackerStep({required this.key, required this.label, this.done = false, this.at});

  factory TrackerStep.fromJson(dynamic json) {
    final j = Json.map(json);
    return TrackerStep(
      key: Json.string(j['key']),
      label: Json.string(j['label']),
      done: Json.boolean(j['done']),
      at: Json.dateOrNull(j['at']),
    );
  }
}

/// `tracker` in the API: steps + cancellation (refund) info.
class OrderTracker {
  final List<TrackerStep> steps;
  final String current;
  final DateTime? cancelledAt;
  final String cancelReason;
  final bool isCancelled;

  const OrderTracker({this.steps = const [], this.current = '', this.cancelledAt, this.cancelReason = '', this.isCancelled = false});

  static OrderTracker? fromJsonOrNull(dynamic json) {
    if (json is! Map) return null;
    final j = Json.map(json);
    final c = j['cancelled'];
    return OrderTracker(
      steps: Json.list(j['steps'], TrackerStep.fromJson),
      current: Json.string(j['current']),
      isCancelled: c is Map,
      cancelledAt: c is Map ? Json.dateOrNull(c['at']) : null,
      cancelReason: c is Map ? Json.string(c['reason']) : '',
    );
  }
}

class OrderLine {
  final String title;
  final int quantity;
  final int amount;

  const OrderLine({required this.title, required this.quantity, required this.amount});

  factory OrderLine.fromJson(dynamic json) {
    final j = Json.map(json);
    return OrderLine(
      title: Json.string(j['title']),
      quantity: Json.integer(j['quantity'], 1),
      amount: Json.integer(j['amount']),
    );
  }
}

/// Cart line for "Reorder" (`productId` is the catalog SKU).
class ReorderItem {
  final String productId;
  final int quantity;

  const ReorderItem({required this.productId, required this.quantity});

  factory ReorderItem.fromJson(dynamic json) {
    final j = Json.map(json);
    return ReorderItem(productId: Json.string(j['productId']), quantity: Json.integer(j['quantity'], 1));
  }

  Map<String, dynamic> toJson() => {'productId': productId, 'quantity': quantity};
}

class CustomerOrder {
  /// Order number shown to people (e.g. "SU123456712").
  final String id;

  /// Database id used in API paths and live tracking.
  final String orderId;
  final OrderType type;
  final List<OrderLine> lines;
  final int amount;
  final int subtotal;
  final int deliveryFee;
  final DateTime placedAt;
  final OrderStatus status;

  /// Raw API status (e.g. "ready_for_pickup") for finer UI decisions.
  final String apiStatus;
  final String supplierName;
  final String? riderName;
  final String? riderVehicle;
  final String? riderMobile;
  final String deliveryCode;
  final DateTime? scheduledFor;
  final String? timeSlot;
  final String address;
  final int? rating;
  final int deliveryMinutes;

  /// Custom packaging quote is ready and can be paid.
  final bool canPay;
  final List<ReorderItem> reorderItems;

  /// When each step was reached (Flipkart-style timeline).
  final List<OrderTimelineEntry> timeline;

  /// 7-step tracker from the API (null for subscription days / old servers).
  final OrderTracker? tracker;

  /// A delivery partner accepted (or was assigned by SipUp).
  final bool partnerAssigned;

  /// UPI app payment: `unpaid` (UTR not sent), `waiting` (SipUp is checking),
  /// `rejected` (send the UTR again) or null.
  final String? paymentReview;
  final String paymentReviewNote;
  final String gatewayOrderId;
  final String paymentStatus;
  final String supplierArea;

  /// Refund of a cancelled order (0 = none) and its state (processing / processed).
  final int refundAmount;
  final String refundStatus;

  const CustomerOrder({
    required this.id,
    this.orderId = '',
    required this.type,
    required this.lines,
    required this.amount,
    this.subtotal = 0,
    this.deliveryFee = 0,
    required this.placedAt,
    required this.status,
    this.apiStatus = '',
    required this.supplierName,
    required this.address,
    this.riderName,
    this.riderVehicle,
    this.riderMobile,
    this.deliveryCode = '',
    this.scheduledFor,
    this.timeSlot,
    this.rating,
    this.deliveryMinutes = 12,
    this.canPay = false,
    this.reorderItems = const [],
    this.timeline = const [],
    this.tracker,
    this.partnerAssigned = false,
    this.paymentReview,
    this.paymentReviewNote = '',
    this.gatewayOrderId = '',
    this.paymentStatus = '',
    this.supplierArea = '',
    this.refundAmount = 0,
    this.refundStatus = '',
  });

  /// `GET /orders`, `/orders/:id`, home `activeOrder` / `lastDelivered`.
  factory CustomerOrder.fromJson(dynamic json) {
    final j = Json.map(json);
    return CustomerOrder(
      id: Json.string(j['id']),
      orderId: Json.string(j['orderId']),
      type: Json.enumByName(OrderType.values, j['type'], OrderType.retail),
      lines: Json.list(j['lines'], OrderLine.fromJson),
      amount: Json.integer(j['amount']),
      subtotal: Json.integer(j['subtotal']),
      deliveryFee: Json.integer(j['deliveryFee']),
      placedAt: Json.date(j['placedAt']),
      status: Json.enumByName(OrderStatus.values, j['status'], OrderStatus.placed),
      apiStatus: Json.string(j['apiStatus']),
      supplierName: Json.string(j['supplierName']),
      riderName: Json.stringOrNull(j['riderName']),
      riderVehicle: Json.stringOrNull(j['riderVehicle']),
      riderMobile: Json.stringOrNull(j['riderMobile']),
      deliveryCode: Json.string(j['deliveryCode']),
      scheduledFor: Json.dateOrNull(j['scheduledFor']),
      timeSlot: Json.stringOrNull(j['timeSlot']),
      address: Json.string(j['address']),
      rating: Json.integerOrNull(j['rating']),
      deliveryMinutes: Json.integer(j['deliveryMinutes'], 12),
      canPay: Json.boolean(j['canPay']),
      reorderItems: Json.list(j['reorderItems'], ReorderItem.fromJson),
      timeline: Json.list(j['timeline'], OrderTimelineEntry.fromJson),
      tracker: OrderTracker.fromJsonOrNull(j['tracker']),
      partnerAssigned: Json.boolean(j['partnerAssigned']) || (Json.stringOrNull(j['riderName'])?.isNotEmpty ?? false),
      paymentReview: Json.stringOrNull(j['paymentReview']),
      paymentReviewNote: Json.string(j['paymentReviewNote']),
      gatewayOrderId: Json.string(j['gatewayOrderId']),
      paymentStatus: Json.string(j['paymentStatus']),
      supplierArea: Json.string(j['supplierArea']),
      refundAmount: Json.integer(Json.map(j['refund'])['amount']),
      refundStatus: Json.string(Json.map(j['refund'])['status']),
    );
  }

  /// Customer has to send (or correct) the UTR.
  bool get needsUtr => paymentReview == 'unpaid' || paymentReview == 'rejected';

  /// Badge text and colour; UPI payments being checked are not "Ordered" yet.
  String get statusLabel => switch (paymentReview) {
        'unpaid' => 'Payment pending',
        'waiting' => 'Checking payment',
        'rejected' => 'Payment not found',
        _ => status.label,
      };

  BadgeTone get statusTone => switch (paymentReview) {
        'unpaid' || 'waiting' => BadgeTone.warning,
        'rejected' => BadgeTone.error,
        _ => status.tone,
      };

  String get itemsSummary =>
      lines.map((line) => '${line.title} × ${line.quantity}').join(' · ');

  bool get isActive =>
      status != OrderStatus.delivered && status != OrderStatus.cancelled;

  bool get isBulkOrCustom =>
      type == OrderType.bulk || type == OrderType.customPackaging;

  /// Time a step was reached, or null.
  DateTime? reachedAt(OrderStatus step) {
    for (final t in timeline) {
      if (t.status == step) return t.at;
    }
    return null;
  }

  /// A delivery partner is assigned.
  bool get hasRider => riderName != null && riderName!.isNotEmpty;

  CustomerOrder copyWith({OrderStatus? status, String? apiStatus, int? rating, String? riderName}) {
    return CustomerOrder(
      id: id,
      orderId: orderId,
      type: type,
      lines: lines,
      amount: amount,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      placedAt: placedAt,
      status: status ?? this.status,
      apiStatus: apiStatus ?? this.apiStatus,
      supplierName: supplierName,
      address: address,
      riderName: riderName ?? this.riderName,
      riderVehicle: riderVehicle,
      riderMobile: riderMobile,
      deliveryCode: deliveryCode,
      scheduledFor: scheduledFor,
      timeSlot: timeSlot,
      rating: rating ?? this.rating,
      deliveryMinutes: deliveryMinutes,
      canPay: canPay,
      reorderItems: reorderItems,
      timeline: timeline,
      tracker: tracker,
      partnerAssigned: partnerAssigned || (riderName?.isNotEmpty ?? false),
      // A status event means the payment is settled: drop the UPI review state.
      paymentReview: status == null ? paymentReview : null,
      paymentReviewNote: paymentReviewNote,
      gatewayOrderId: gatewayOrderId,
      paymentStatus: paymentStatus,
      supplierArea: supplierArea,
      refundAmount: refundAmount,
      refundStatus: refundStatus,
    );
  }
}
