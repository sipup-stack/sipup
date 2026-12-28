import 'package:sipup_app/core/utils/json_utils.dart';

/// Bell icon item (`GET /notifications`).
class AppNotification {
  final String id;

  /// order | subscription | payment | refund | verification | payout | support | stock | promo | system
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    this.body = '',
    this.data = const {},
    this.isRead = false,
    required this.createdAt,
  });

  factory AppNotification.fromJson(dynamic json) {
    final j = Json.map(json);
    return AppNotification(
      id: Json.string(j['id']),
      type: Json.string(j['type'], 'system'),
      title: Json.string(j['title']),
      body: Json.string(j['body']),
      data: Json.map(j['data']),
      isRead: Json.boolean(j['isRead']),
      createdAt: Json.date(j['createdAt']),
    );
  }

  AppNotification read() =>
      AppNotification(id: id, type: type, title: title, body: body, data: data, isRead: true, createdAt: createdAt);

  String? get orderId => Json.stringOrNull(data['orderId']);
}

/// One FAQ entry.
class FaqItem {
  final String question;
  final String answer;

  const FaqItem(this.question, this.answer);

  factory FaqItem.fromJson(dynamic json) {
    final j = Json.map(json);
    return FaqItem(Json.string(j['q']), Json.string(j['a']));
  }
}

/// `GET /support/help` – banner, FAQ and contacts.
class HelpContent {
  final String bannerTitle;
  final String bannerSubtitle;
  final List<({String label, String email})> emails;
  final String phone;
  final String whatsapp;
  final String hours;
  final List<FaqItem> faq;

  const HelpContent({
    this.bannerTitle = 'How can we help you?',
    this.bannerSubtitle = '',
    this.emails = const [],
    this.phone = '',
    this.whatsapp = '',
    this.hours = '',
    this.faq = const [],
  });

  factory HelpContent.fromJson(dynamic json) {
    final j = Json.map(json);
    final banner = Json.map(j['banner']);
    return HelpContent(
      bannerTitle: Json.string(banner['title'], 'How can we help you?'),
      bannerSubtitle: Json.string(banner['subtitle']),
      emails: Json.list(j['emails'], (e) {
        final m = Json.map(e);
        return (label: Json.string(m['label']), email: Json.string(m['email']));
      }),
      phone: Json.string(j['phone']),
      whatsapp: Json.string(j['whatsapp']),
      hours: Json.string(j['hours']),
      faq: Json.list(j['faq'], FaqItem.fromJson),
    );
  }
}

/// Terms / privacy page (`GET /support/legal/:key`).
class LegalDocument {
  final String title;
  final String updatedOn;
  final List<({String heading, String body})> sections;

  const LegalDocument({required this.title, this.updatedOn = '', this.sections = const []});

  factory LegalDocument.fromJson(dynamic json) {
    final j = Json.map(json);
    return LegalDocument(
      title: Json.string(j['title']),
      updatedOn: Json.string(j['updatedOn']),
      sections: Json.list(j['sections'], (s) {
        final m = Json.map(s);
        return (heading: Json.string(m['heading']), body: Json.string(m['body']));
      }),
    );
  }

  String get plainText => sections.map((s) => '${s.heading}\n${s.body}').join('\n\n');
}

/// Help & support query.
class SupportTicket {
  final String id;
  final String ticketNo;
  final String subject;
  final String message;
  final String status;
  final List<({String by, String message, DateTime at})> replies;
  final DateTime createdAt;

  const SupportTicket({
    required this.id,
    required this.ticketNo,
    required this.subject,
    required this.message,
    required this.status,
    this.replies = const [],
    required this.createdAt,
  });

  factory SupportTicket.fromJson(dynamic json) {
    final j = Json.map(json);
    return SupportTicket(
      id: Json.string(j['id']),
      ticketNo: Json.string(j['ticketNo']),
      subject: Json.string(j['subject']),
      message: Json.string(j['message']),
      status: Json.string(j['status'], 'open'),
      replies: Json.list(j['replies'], (r) {
        final m = Json.map(r);
        return (by: Json.string(m['by']), message: Json.string(m['message']), at: Json.date(m['at']));
      }),
      createdAt: Json.date(j['createdAt']),
    );
  }

  String get statusLabel => {'open': 'Open', 'in_progress': 'In progress', 'resolved': 'Resolved'}[status] ?? status;
}

/// Account → Refunds.
class RefundRecord {
  final String orderId;
  final String orderNo;
  final String shop;
  final int amount;

  /// processing | processed
  final String status;
  final String reason;
  final String? reference;
  final DateTime initiatedAt;
  final DateTime? processedAt;
  final String eta;

  const RefundRecord({
    required this.orderId,
    required this.orderNo,
    required this.shop,
    required this.amount,
    required this.status,
    this.reason = '',
    this.reference,
    required this.initiatedAt,
    this.processedAt,
    this.eta = '',
  });

  bool get isDone => status == 'processed';

  factory RefundRecord.fromJson(dynamic json) {
    final j = Json.map(json);
    return RefundRecord(
      orderId: Json.string(j['orderId']),
      orderNo: Json.string(j['orderNo']),
      shop: Json.string(j['shop']),
      amount: Json.integer(j['amount']),
      status: Json.string(j['status'], 'processing'),
      reason: Json.string(j['reason']),
      reference: Json.stringOrNull(j['reference']),
      initiatedAt: Json.date(j['initiatedAt']),
      processedAt: Json.dateOrNull(j['processedAt']),
      eta: Json.string(j['eta']),
    );
  }
}

/// Account → Invoices list row.
class InvoiceSummary {
  final String id;
  final String kind;
  final String invoiceNo;
  final String referenceNo;
  final String title;
  final String seller;
  final int amount;
  final DateTime date;
  final String status;

  const InvoiceSummary({
    required this.id,
    required this.kind,
    required this.invoiceNo,
    required this.referenceNo,
    required this.title,
    required this.seller,
    required this.amount,
    required this.date,
    required this.status,
  });

  factory InvoiceSummary.fromJson(dynamic json) {
    final j = Json.map(json);
    return InvoiceSummary(
      id: Json.string(j['id']),
      kind: Json.string(j['kind']),
      invoiceNo: Json.string(j['invoiceNo']),
      referenceNo: Json.string(j['referenceNo']),
      title: Json.string(j['title']),
      seller: Json.string(j['seller']),
      amount: Json.integer(j['amount']),
      date: Json.date(j['date']),
      status: Json.string(j['status'], 'paid'),
    );
  }
}

/// `GET /payments/invoices/:id`.
class InvoiceDetail {
  final String invoiceNo;
  final String referenceNo;
  final DateTime date;
  final String status;
  final ({String name, String address, String? gstin, String? phone}) seller;
  final ({String name, String mobile, String address, String? company, String? gstin}) buyer;
  final List<({String title, int quantity, int unitPrice, int amount})> lines;
  final int subtotal;
  final int deliveryFee;
  final int deposit;
  final int total;
  final String paymentMethod;
  final String? paymentId;

  const InvoiceDetail({
    required this.invoiceNo,
    required this.referenceNo,
    required this.date,
    required this.status,
    required this.seller,
    required this.buyer,
    required this.lines,
    required this.subtotal,
    required this.deliveryFee,
    required this.deposit,
    required this.total,
    required this.paymentMethod,
    this.paymentId,
  });

  factory InvoiceDetail.fromJson(dynamic json) {
    final j = Json.map(json);
    final s = Json.map(j['seller']);
    final b = Json.map(j['buyer']);
    final p = Json.map(j['payment']);
    return InvoiceDetail(
      invoiceNo: Json.string(j['invoiceNo']),
      referenceNo: Json.string(j['referenceNo']),
      date: Json.date(j['date']),
      status: Json.string(j['status'], 'paid'),
      seller: (name: Json.string(s['name']), address: Json.string(s['address']), gstin: Json.stringOrNull(s['gstin']), phone: Json.stringOrNull(s['phone'])),
      buyer: (
        name: Json.string(b['name']),
        mobile: Json.string(b['mobile']),
        address: Json.string(b['address']),
        company: Json.stringOrNull(b['company']),
        gstin: Json.stringOrNull(b['gstin']),
      ),
      lines: Json.list(j['lines'], (l) {
        final m = Json.map(l);
        return (title: Json.string(m['title']), quantity: Json.integer(m['quantity']), unitPrice: Json.integer(m['unitPrice']), amount: Json.integer(m['amount']));
      }),
      subtotal: Json.integer(j['subtotal']),
      deliveryFee: Json.integer(j['deliveryFee']),
      deposit: Json.integer(j['deposit']),
      total: Json.integer(j['total']),
      paymentMethod: Json.string(p['method'], 'upi'),
      paymentId: Json.stringOrNull(p['paymentId']),
    );
  }

  /// Plain-text copy to share.
  String get shareText {
    final buf = StringBuffer()
      ..writeln('SipUp – Tax invoice $invoiceNo')
      ..writeln('Order: $referenceNo')
      ..writeln('Seller: ${seller.name}')
      ..writeln('Billed to: ${buyer.name} (${buyer.mobile})')
      ..writeln('');
    for (final l in lines) {
      buf.writeln('${l.title} × ${l.quantity}  ₹${l.amount}');
    }
    buf
      ..writeln('Subtotal ₹$subtotal')
      ..writeln('Delivery ₹$deliveryFee');
    if (deposit > 0) buf.writeln('Refundable deposit ₹$deposit');
    buf.writeln('Total paid ₹$total (${paymentMethod.toUpperCase()} via Razorpay)');
    return buf.toString();
  }
}

/// "Earn with SipUp" state from `GET /users/me`.
class EarnStatus {
  final bool supplierRegistered;
  final String? supplierStatus;
  final bool partnerRegistered;
  final String? partnerStatus;

  const EarnStatus({
    this.supplierRegistered = false,
    this.supplierStatus,
    this.partnerRegistered = false,
    this.partnerStatus,
  });

  factory EarnStatus.fromJson(dynamic json) {
    final j = Json.map(json);
    final s = Json.map(j['supplier']);
    final p = Json.map(j['deliveryPartner']);
    return EarnStatus(
      supplierRegistered: Json.boolean(s['registered']),
      supplierStatus: Json.stringOrNull(s['status']),
      partnerRegistered: Json.boolean(p['registered']),
      partnerStatus: Json.stringOrNull(p['status']),
    );
  }
}

/// A place from map search / reverse geocoding (OpenStreetMap Nominatim).
class PlaceResult {
  final double lat;
  final double lng;
  final String title;
  final String subtitle;
  final String house;
  final String street;
  final String area;
  final String city;
  final String state;
  final String country;
  final String pincode;

  const PlaceResult({
    required this.lat,
    required this.lng,
    required this.title,
    this.subtitle = '',
    this.house = '',
    this.street = '',
    this.area = '',
    this.city = '',
    this.state = '',
    this.country = 'India',
    this.pincode = '',
  });

  /// Nominatim `jsonv2` result (search or reverse).
  factory PlaceResult.fromNominatim(dynamic json) {
    final j = Json.map(json);
    final a = Json.map(j['address']);
    String pick(List<String> keys) {
      for (final k in keys) {
        final v = Json.string(a[k]);
        if (v.isNotEmpty) return v;
      }
      return '';
    }

    final area = pick(['suburb', 'neighbourhood', 'quarter', 'residential', 'village', 'hamlet']);
    final city = pick(['city', 'town', 'municipality', 'county', 'state_district']);
    final street = pick(['road', 'pedestrian', 'street']);
    final name = Json.string(j['name']);
    final display = Json.string(j['display_name']);
    return PlaceResult(
      lat: Json.decimal(j['lat']),
      lng: Json.decimal(j['lon']),
      title: name.isNotEmpty ? name : (area.isNotEmpty ? area : display.split(',').first),
      subtitle: display,
      house: pick(['house_number', 'building']),
      street: street,
      area: area.isNotEmpty ? area : street,
      city: city,
      state: pick(['state']),
      country: pick(['country']).isEmpty ? 'India' : pick(['country']),
      pincode: pick(['postcode']).replaceAll(' ', ''),
    );
  }

  String get shortLine => [area, city].where((p) => p.isNotEmpty).toSet().join(', ');
}
