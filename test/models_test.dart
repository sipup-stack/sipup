// JSON → model parsing against the real API response shapes.

import 'package:flutter_test/flutter_test.dart';
import 'package:sipup_app/data/models/rating_summary.dart';
import 'package:sipup_app/data/models/product_detail.dart';
import 'package:sipup_app/data/models/bank_info.dart';
import 'package:sipup_app/core/utils/validators.dart';
import 'package:sipup_app/data/models/delivery_address.dart';
import 'package:sipup_app/data/models/account_models.dart';

import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/data/models/auth_models.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/data/models/partner_models.dart';
import 'package:sipup_app/data/models/payment_models.dart';
import 'package:sipup_app/data/models/product.dart';
import 'package:sipup_app/data/models/subscription.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/data/models/tracking_models.dart';
import 'package:sipup_app/data/models/user_role.dart';

void main() {
  test('Product: catalog item with SKU id and bulk category', () {
    final p = Product.fromJson({
      'id': 'bulk-500-24',
      'brand': 'Bulk',
      'sizeMl': 500,
      'price': 220,
      'category': 'bulkCase',
      'unitsPerCase': 24,
    });
    expect(p.id, 'bulk-500-24');
    expect(p.isBulkCase, isTrue);
    expect(p.title, '500ml · Case of 24');
  });

  test('CustomerOrder: API view incl. status enum and reorder items', () {
    final o = CustomerOrder.fromJson({
      'id': 'SU123456789',
      'orderId': '66f0c0ffee0000000000abcd',
      'type': 'customPackaging',
      'lines': [
        {'title': 'Kinley Water 1L', 'quantity': 2, 'amount': 40},
      ],
      'amount': 55,
      'deliveryFee': 15,
      'placedAt': '2026-12-08T06:30:00.000Z',
      'status': 'onTheWay',
      'apiStatus': 'on_the_way',
      'supplierName': 'Shree Ganesh Water Supply',
      'riderName': null,
      'deliveryCode': '4821',
      'address': 'B-12, Shankar Nagar',
      'canPay': true,
      'reorderItems': [
        {'productId': 'kinley-1000', 'quantity': 2},
      ],
    });
    expect(o.type, OrderType.customPackaging);
    expect(o.status, OrderStatus.onTheWay);
    expect(o.status.isTrackable, isTrue);
    expect(o.canPay, isTrue);
    expect(o.hasRider, isFalse);
    expect(o.reorderItems.single.productId, 'kinley-1000');
    expect(o.placedAt.isUtc, isFalse); // shown in local time
  });

  test('Unknown status falls back safely instead of crashing', () {
    final o = CustomerOrder.fromJson({'id': 'X', 'status': 'something_new', 'type': 'retail'});
    expect(o.status, OrderStatus.placed);
    expect(o.lines, isEmpty);
  });

  test('WaterSupplier: month keys arrive as strings', () {
    final s = WaterSupplier.fromJson({
      'id': 's1',
      'name': 'Neer Water Point',
      'distanceKm': 1.1,
      'rating': 4.5,
      'canPriceByMonths': {'3': 50, '6': 48, '12': 45},
      'jarPriceByMonths': {},
    });
    expect(s.priceFor(CanType.can20L, 6), 48);
    expect(s.priceFor(CanType.jar5L, 6), 0); // no jar plan → 0, not a crash
  });

  test('ActiveSubscription: server next delivery and skipped days', () {
    final sub = ActiveSubscription.fromJson({
      'id': 'SUB10001',
      'subscriptionId': 'abc',
      'canType': 'can20L',
      'units': 2,
      'frequency': 'alternateDays',
      'timeSlot': '7–9 AM',
      'months': 3,
      'startDate': '2026-12-01T00:00:00.000Z',
      'pricePerUnit': 45,
      'deposit': 300,
      'totalPaid': 4350,
      'totalDeliveries': 45,
      'skippedDates': ['2026-12-11'],
      'nextDelivery': '2026-12-13',
      'status': 'active',
    });
    expect(sub.frequency, DeliveryFrequency.alternateDays);
    expect(sub.totalDeliveries, 45);
    expect(sub.isSkipped(DateTime(2026, 12, 11)), isTrue);
    expect(sub.nextDelivery, DateTime(2026, 12, 13));
    expect(sub.supplier.name, WaterSupplier.unknown.name);
  });

  test('HomeFeed: guest response has no orders', () {
    final feed = HomeFeed.fromJson({
      'readyToCart': [
        {
          'id': '64b000000000000000000009',
          'brand': 'Other Brands',
          'sizeMl': 500,
          'price': 10,
          'mrp': 12,
          'category': 'bottle',
          'rating': 4.6,
          'supplier': {'id': 's1', 'name': 'Shree Ganesh', 'distanceKm': 0.4, 'isShopOpen': true},
        },
      ],
      'banners': [
        {'id': 'b1', 'title': 'Hi', 'colors': ['#0A84FF', '#00C6FF']},
      ],
      'brands': [
        {'id': 'can', 'name': '20L Can', 'isCategory': true},
      ],
      'serviceability': {'status': 'available', 'serviceable': true, 'message': '2 shops near you', 'shopsNearby': 2},
      'subscriptionSuppliers': [],
      'activeOrder': null,
      'shopsNearby': 3,
    });
    final p = feed.readyToCart.single;
    expect(p.price, 10);
    expect(p.discountPercent, 17);
    expect(p.shopName, 'Shree Ganesh');
    expect(p.shop!.distanceLabel, '400 m');
    expect(p.isAvailable, isTrue);
    expect(feed.banners.single.colors.first, 0xFF0A84FF);
    expect(feed.brands.single.isCategory, isTrue);
    expect(feed.serviceability.serviceable, isTrue);
    expect(feed.activeOrder, isNull);
    expect(feed.shopsNearby, 3);
  });

  test('Product: closed shop cannot be added', () {
    final p = Product.fromJson({
      'id': 'x',
      'brand': 'Bisleri',
      'sizeMl': 20000,
      'sizeLabel': '20L Can',
      'price': 45,
      'category': 'can',
      'supplier': {'id': 's1', 'name': 'Neer', 'isShopOpen': false},
    });
    expect(p.isAvailable, isFalse);
    expect(p.title, 'Bisleri 20L Can');
  });

  test('DeliveryAddress: full address line and JSON', () {
    final a = DeliveryAddress.fromJson({
      'id': 'a1',
      'label': 'Home',
      'house': 'B-12',
      'building': 'Green Valley',
      'street': 'Avanti Rd',
      'area': 'Shankar Nagar',
      'landmark': 'Sai Mandir',
      'city': 'Raipur',
      'state': 'Chhattisgarh',
      'pincode': '492007',
      'lat': 21.25,
      'lng': 81.65,
      'isDefault': true,
    });
    expect(a.fullLine, 'B-12, Green Valley, Avanti Rd, Near Sai Mandir, Shankar Nagar, Raipur, Chhattisgarh - 492007');
    expect(a.shortLine, 'Shankar Nagar, Raipur');
    expect(a.toJson()['pincode'], '492007');
    expect(a.isDefault, isTrue);
  });

  test('PlaceResult from OpenStreetMap reverse geocoding', () {
    final p = PlaceResult.fromNominatim({
      'lat': '21.2514',
      'lon': '81.6553',
      'display_name': 'Avanti Vihar, Shankar Nagar, Raipur, Chhattisgarh, 492007, India',
      'address': {'road': 'Avanti Vihar Road', 'suburb': 'Shankar Nagar', 'city': 'Raipur', 'state': 'Chhattisgarh', 'postcode': '492 007', 'country': 'India'},
    });
    expect(p.area, 'Shankar Nagar');
    expect(p.city, 'Raipur');
    expect(p.pincode, '492007');
    expect(p.lat, closeTo(21.2514, 1e-6));
  });

  test('Supplier monthly report and statement', () {
    final r = SupplierMonthlyReport.fromJson({
      'month': '2026-12',
      'label': 'December 2026',
      'totals': {'earnings': 1500, 'delivered': 20, 'activeSubscribers': 4},
      'byType': {'retail': {'orders': 18, 'earnings': 1300}, 'bulk': {'orders': 2, 'earnings': 200}, 'subscription': {'orders': 0, 'earnings': 0, 'cans': 0}},
      'daily': [
        {'date': '2026-12-01', 'day': 1, 'orders': 2, 'earnings': 150},
      ],
      'topProducts': [
        {'title': 'Bisleri Water 1L', 'quantity': 30, 'sales': 600, 'earnings': 600},
      ],
      'previousMonth': {'earnings': 1000, 'changePercent': 50},
    });
    expect(r.earnings, 1500);
    expect(r.byType['retail']!.orders, 18);
    expect(r.topProducts.single.quantity, 30);
    expect(r.changePercent, 50);

    final s = PayoutStatement.fromJson({
      'summary': {'totalEarned': 900, 'paidOut': 500, 'unsettled': 400, 'balance': 400},
      'entries': [
        {'id': 'o1', 'date': '2026-12-10T10:00:00Z', 'kind': 'credit', 'title': 'Order #1', 'amount': 100, 'balance': 400},
        {'id': 'p1', 'date': '2026-12-01T10:00:00Z', 'kind': 'debit', 'title': 'Payout', 'amount': 500, 'balance': 300},
      ],
    });
    expect(s.balance, 400);
    expect(s.entries.first.isCredit, isTrue);
    expect(s.entries.last.isDebit, isTrue);
  });

  test('Invoice share text', () {
    final i = InvoiceDetail.fromJson({
      'invoiceNo': 'INV-SU1',
      'referenceNo': 'SU1',
      'date': '2026-12-10T10:00:00Z',
      'seller': {'name': 'Shree Ganesh'},
      'buyer': {'name': 'Rahul', 'mobile': '9876543210', 'address': 'B-12'},
      'lines': [
        {'title': 'Bisleri Water 1L', 'quantity': 3, 'unitPrice': 20, 'amount': 60},
      ],
      'subtotal': 60,
      'deliveryFee': 10,
      'deposit': 0,
      'total': 70,
      'payment': {'method': 'upi'},
    });
    expect(i.shareText, contains('Total paid ₹70'));
    expect(i.lines.single.quantity, 3);
  });

  test('AuthSession: delivery_partner role and next step', () {
    final s = AuthSession.fromJson({
      'token': 'jwt',
      'role': 'delivery_partner',
      'isNewUser': true,
      'user': {'id': 'u1', 'mobile': '9876501234', 'roles': ['delivery_partner'], 'addresses': []},
      'profile': {'registered': false, 'nextStep': 'register'},
    });
    expect(s.role, UserRole.deliveryPartner);
    expect(s.profile.nextStep, NextStep.register);
  });

  test('PaymentVerification: result enum and order', () {
    final v = PaymentVerification.fromJson({
      'result': 'pending',
      'gatewayOrderId': 'order_mock_1',
      'amount': 60,
      'purpose': 'order',
    });
    expect(v.result, PaymentResult.pending);
    expect(v.order, isNull);
  });

  test('SupplierOrder: kind and status enums', () {
    final o = SupplierOrder.fromJson({
      'id': 'SU1',
      'orderId': 'db1',
      'customerName': 'Rahul',
      'items': ['Bisleri 1 L × 6'],
      'amount': 90,
      'kind': 'subscription',
      'status': 'readyForPickup',
      'placedAt': '2026-12-08T06:30:00.000Z',
      'partnerName': 'Ravi',
    });
    expect(o.kind, SupplierOrderKind.subscription);
    expect(o.status, SupplierOrderStatus.readyForPickup);
    expect(o.isTrackable, isTrue);
  });

  test('PartnerOrder: pickup and drop points for the map', () {
    final o = PartnerOrder.fromJson({
      'id': 'SU1',
      'orderId': 'db1',
      'kind': 'retail',
      'status': 'picked_up',
      'items': ['Kinley 1 L × 2'],
      'earning': 25,
      'distanceKm': 0.8,
      'pickup': {'shopName': 'Shree Ganesh', 'address': 'Shankar Nagar', 'lat': 21.25, 'lng': 81.65},
      'drop': {'name': 'Rahul', 'mobile': '9876543210', 'address': 'B-12', 'lat': 21.26, 'lng': 81.66},
      'placedAt': '2026-12-08T06:30:00.000Z',
    });
    expect(o.status, PartnerOrderStatus.pickedUp);
    expect(o.status.isWithPartner, isTrue);
    expect(o.pickup!.name, 'Shree Ganesh');
    expect(o.drop.place.point!.latitude, 21.26);
  });

  test('OrderTracking: no rider until real GPS arrives', () {
    final t = OrderTracking.fromJson({
      'orderId': 'db1',
      'orderNo': 'SU1',
      'status': 'packed',
      'apiStatus': 'accepted',
      'pickup': {'name': 'Shop', 'lat': 21.25, 'lng': 81.65},
      'drop': {'name': 'Home', 'address': 'B-12', 'lat': null, 'lng': null},
      'partner': null,
      'rider': null,
    });
    expect(t.rider, isNull);
    expect(t.drop.point, isNull);
    expect(t.pickup!.point, isNotNull);
  });

  test('Json.day keeps the local calendar date', () {
    expect(Json.day(DateTime(2026, 1, 5, 23, 30)), '2026-01-05');
  });

  test('CustomerOrder: confirmed status + Flipkart-style timeline', () {
    final o = CustomerOrder.fromJson({
      'id': 'SU1',
      'type': 'retail',
      'status': 'confirmed',
      'timeline': [
        {'status': 'placed', 'at': '2026-12-14T10:00:00Z'},
        {'status': 'confirmed', 'at': '2026-12-14T10:03:00Z', 'note': 'Confirmed by SipUp'},
      ],
    });
    expect(o.status, OrderStatus.confirmed);
    expect(o.timeline.length, 2);
    expect(o.reachedAt(OrderStatus.confirmed)?.toUtc(), DateTime.parse('2026-12-14T10:03:00Z'));
    expect(o.reachedAt(OrderStatus.packed), isNull);
    expect(OrderStatus.confirmed.isTrackable, isTrue);
  });

  test('SupplierOrderStatus: confirmed orders sit in the New tab', () {
    expect(SupplierOrderStatus.accepted.isNew, isTrue);
    expect(SupplierOrderStatus.accepted.isActive, isFalse);
    expect(SupplierOrderStatus.readyForPickup.isActive, isTrue);
  });

  test('DeliveryStop: no GPS pins any more, landmark + pincode parsed', () {
    final stop = DeliveryStop.fromJson({'name': 'A', 'address': 'B', 'landmark': 'Sai Mandir', 'pincode': '492007'});
    expect(stop.exact, isFalse);
    expect(stop.landmark, 'Sai Mandir');
    expect(stop.pincode, '492007');
  });

  test('DeliveryRequest: popup data and timer', () {
    final expires = DateTime.now().add(const Duration(seconds: 90));
    final r = DeliveryRequest.fromJson({
      'orderId': 'o1',
      'orderNo': 'SU123',
      'kind': 'retail',
      'items': ['Bisleri 1 L × 2'],
      'itemsCount': 2,
      'earning': 25,
      'pickup': {'shopName': 'Shree Ganesh', 'address': 'Main Road'},
      'drop': {'area': 'Shankar Nagar', 'address': 'B-12, Shankar Nagar', 'landmark': 'Sai Mandir', 'pincode': '492007'},
      'packed': false,
      'expiresAt': expires.toIso8601String(),
      'timeoutSec': 120,
    });
    expect(r.orderNo, 'SU123');
    expect(r.shopName, 'Shree Ganesh');
    expect(r.dropPincode, '492007');
    expect(r.secondsLeft(), inInclusiveRange(85, 90));
    expect(r.secondsLeft(expires.add(const Duration(seconds: 5))), 0);
  });

  test('CustomerOrder: 7-step tracker from the API', () {
    final o = CustomerOrder.fromJson({
      'id': 'SU1',
      'status': 'packed',
      'riderName': 'Ravi',
      'tracker': {
        'current': 'packed',
        'steps': [
          {'key': 'placed', 'label': 'Order placed', 'done': true, 'at': '2026-12-15T10:00:00Z'},
          {'key': 'confirmed', 'label': 'Order confirmed', 'done': true, 'at': '2026-12-15T10:02:00Z'},
          {'key': 'partnerAssigned', 'label': 'Delivery partner assigned', 'done': true, 'at': '2026-12-15T10:03:00Z'},
          {'key': 'packed', 'label': 'Ready for pickup', 'done': true, 'at': '2026-12-15T10:06:00Z'},
          {'key': 'pickedUp', 'label': 'Picked up from shop', 'done': false},
          {'key': 'onTheWay', 'label': 'Out for delivery', 'done': false},
          {'key': 'delivered', 'label': 'Delivered', 'done': false},
        ],
      },
    });
    expect(o.tracker, isNotNull);
    expect(o.tracker!.steps.length, 7);
    expect(o.tracker!.steps[2].key, 'partnerAssigned');
    expect(o.tracker!.isCancelled, isFalse);
    expect(o.partnerAssigned, isTrue);
  });

  test('PayoutStatement: pending = earned − received', () {
    final s = PayoutStatement.fromJson({'summary': {'totalSales': 1000, 'totalEarned': 700, 'paidOut': 500}});
    expect(s.totalSales, 1000);
    expect(s.pending, 200);
  });

  group('24 Dec client list', () {
    test('product detail: product, shop, reviews and other shops', () {
      final d = ProductDetail.fromJson({
        'id': 'p1', 'brand': 'Bisleri', 'sizeMl': 1000, 'sizeLabel': '1L', 'price': 18, 'mrp': 20, 'inStock': 5,
        'images': ['http://localhost:5000/uploads/a.jpg'], 'description': 'Sealed', 'inStockNow': true,
        'supplier': {'id': 's1', 'name': 'Ganesh', 'isShopOpen': true},
        'highlights': [{'label': 'Brand', 'value': 'Bisleri'}],
        'shop': {'photo': null, 'ratingCount': 3, 'deliversToYou': false},
        'reviews': [{'name': 'Rahul', 'stars': 5}],
        'otherShops': [{'productId': 'p2', 'shopName': 'Neer', 'price': 19}],
      });
      expect(d.product.discountPercent, 10);
      expect(d.product.shopName, 'Ganesh');
      expect(d.images.single.endsWith('/uploads/a.jpg'), isTrue);
      expect(d.images.single.contains('localhost'), isFalse);
      expect(d.deliversToYou, isFalse);
      expect(d.highlights.single.value, 'Bisleri');
      expect(d.reviews.single.stars, 5);
      expect(d.otherShops.single.shopName, 'Neer');
    });

    test('UPI payment states on an order', () {
      CustomerOrder order(String? review) =>
          CustomerOrder.fromJson({'id': 'SU1', 'type': 'retail', 'status': 'placed', 'paymentReview': review});
      expect(order(null).statusLabel, 'Ordered');
      expect(order('waiting').statusLabel, 'Checking payment');
      expect(order('waiting').needsUtr, isFalse);
      expect(order('rejected').needsUtr, isTrue);
      expect(order('unpaid').needsUtr, isTrue);
      // A live status event means the payment was confirmed.
      expect(order('waiting').copyWith(status: OrderStatus.placed).paymentReview, isNull);
    });

    test('UPI payee is read only for upi_app payments', () {
      expect(PaymentOrder.fromJson({'gatewayOrderId': 'g', 'amount': 100}).upi, isNull);
      final p = PaymentOrder.fromJson({'gatewayOrderId': 'g', 'amount': 100, 'upi': {'payeeVpa': 'sipup@bank', 'payeeName': 'SipUp'}});
      expect(p.upi!.vpa, 'sipup@bank');
    });

    test('bank info and rating summary', () {
      final b = BankInfo.fromJson({'accountNumber': 'XXXX1234', 'branchName': 'Raipur', 'mobile': '9876543210', 'isSet': true});
      expect(b.branchName, 'Raipur');
      expect(b.cancelledCheque, isNull);
      final r = RatingSummary.fromJson({'rating': 4.5, 'ratingCount': 2, 'reviews': [{'orderNo': 'SU1', 'stars': 5}, {'orderNo': 'SU2', 'stars': 4}]});
      expect(r.countOf(5), 1);
      expect(r.reviews.first.orderNo, 'SU1');
    });

    test('full name as on Aadhaar', () {
      expect(Validators.fullName('Ravi'), isNotNull);
      expect(Validators.fullName('Ravi 2'), isNotNull);
      expect(Validators.fullName('Ravi Kumar Sahu'), isNull);
      expect(Validators.fullName('रवि कुमार'), isNull);
    });
  });
}
