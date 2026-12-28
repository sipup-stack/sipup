import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/account_models.dart';
import 'package:sipup_app/data/repositories/account_repository.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Loads a list once with loading / empty / error states.
class _ListController<T> extends GetxController {
  final Future<List<T>> Function() fetch;
  _ListController(this.fetch);

  final state = ViewState.loading.obs;
  final error = ''.obs;
  final items = <T>[].obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      items.assignAll(await fetch());
      state.value = items.isEmpty ? ViewState.empty : ViewState.success;
    } on ApiException catch (e) {
      error.value = e.message;
      state.value = ViewState.error;
    }
  }
}

class RefundsController extends _ListController<RefundRecord> {
  RefundsController() : super(() => AccountRepository.to.refunds());
}

class InvoicesController extends _ListController<InvoiceSummary> {
  InvoicesController() : super(() => AccountRepository.to.invoices());
}

/// Account → Refunds.
class RefundsScreen extends GetView<RefundsController> {
  const RefundsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() => AppScaffold(
          header: const AppHeader(title: 'Refunds', subtitle: 'Money back to your original payment method'),
          onRefresh: controller.load,
          children: controller.state.value != ViewState.success
              ? [
                  StateView(
                    state: controller.state.value,
                    onRetry: controller.load,
                    errorMessage: controller.error.value,
                    emptyIcon: Icons.currency_rupee,
                    emptyTitle: 'No refunds',
                    emptyMessage: 'If an order is cancelled, its refund will show here.',
                    builder: (_) => const SizedBox.shrink(),
                  ),
                ]
              : [
                  const InfoNote('Refunds reach your bank / UPI in 5–7 working days after they are processed.', title: 'Refund time'),
                  for (final r in controller.items) _tile(r),
                ],
        ));
  }

  Widget _tile(RefundRecord r) {
    return AppCard(
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Order #${r.orderNo}', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
              ),
              StatusBadge(r.isDone ? 'Refunded' : 'Processing', tone: r.isDone ? BadgeTone.success : BadgeTone.warning),
            ],
          ),
          SizedBox(height: 4.h),
          Text(r.shop, style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
          SizedBox(height: 10.h),
          KeyValueRow('Amount', r.amount.rupee, emphasize: true),
          KeyValueRow('Started on', DateLabels.full(r.initiatedAt)),
          if (r.processedAt != null) KeyValueRow('Refunded on', DateLabels.full(r.processedAt!)),
          if (r.reason.isNotEmpty) KeyValueRow('Reason', r.reason),
          if (r.reference != null) KeyValueRow('Reference', r.reference!),
          if (!r.isDone && r.eta.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text(r.eta, style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.warningText, fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }
}

/// Account → Invoices.
class InvoicesScreen extends GetView<InvoicesController> {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() => AppScaffold(
          header: const AppHeader(title: 'Invoices', subtitle: 'Orders and subscriptions you paid for'),
          onRefresh: controller.load,
          spacing: 10,
          children: controller.state.value != ViewState.success
              ? [
                  StateView(
                    state: controller.state.value,
                    onRetry: controller.load,
                    errorMessage: controller.error.value,
                    emptyIcon: Icons.receipt_long_outlined,
                    emptyTitle: 'No invoices yet',
                    emptyMessage: 'Invoices of your paid orders show here.',
                    builder: (_) => const SizedBox.shrink(),
                  ),
                ]
              : [
                  for (final i in controller.items)
                    AppCard(
                      padding: EdgeInsets.all(12.w),
                      onTap: () => Get.toNamed(Routes.invoiceDetail, arguments: i.id),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(9.w),
                            decoration: BoxDecoration(color: ColorsPath.pillBackground, borderRadius: BorderRadius.circular(12.r)),
                            child: Icon(i.kind == 'subscription' ? Icons.autorenew : Icons.receipt_long, color: ColorsPath.primary, size: 20.sp),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(i.title, style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                                Text('${i.invoiceNo} · ${DateLabels.short(i.date)}', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
                                if (i.seller.isNotEmpty) Text(i.seller, style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(i.amount.rupee, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                              if (i.status == 'refunded') const StatusBadge('Refunded', tone: BadgeTone.neutral),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
        ));
  }
}

/// One invoice: seller, buyer, items, totals, payment. Copy / share as text.
class InvoiceDetailController extends GetxController {
  final state = ViewState.loading.obs;
  final error = ''.obs;
  final invoice = Rxn<InvoiceDetail>();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      invoice.value = await AccountRepository.to.invoice(Get.arguments.toString());
      state.value = ViewState.success;
    } on ApiException catch (e) {
      error.value = e.message;
      state.value = ViewState.error;
    }
  }

  Future<void> copy() async {
    final i = invoice.value;
    if (i == null) return;
    await Clipboard.setData(ClipboardData(text: i.shareText));
    AppSnackbar.success('Copied', 'Invoice details copied. Paste them in WhatsApp or email.');
  }
}

class InvoiceDetailScreen extends GetView<InvoiceDetailController> {
  const InvoiceDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final i = controller.invoice.value;
      return AppScaffold(
        header: AppHeader(title: i?.invoiceNo ?? 'Invoice'),
        bottomBar: i == null
            ? null
            : BottomActionBar(children: [GradientButton(text: 'Copy invoice', icon: Icons.copy_rounded, onPressed: controller.copy)]),
        children: i == null
            ? [
                StateView(
                  state: controller.state.value,
                  onRetry: controller.load,
                  errorMessage: controller.error.value,
                  builder: (_) => const SizedBox.shrink(),
                ),
              ]
            : [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(child: Text('TAX INVOICE', style: TextStyle(fontSize: 11.sp, letterSpacing: 1, fontWeight: FontWeight.w800, color: ColorsPath.grey))),
                        StatusBadge(i.status == 'refunded' ? 'Refunded' : 'Paid', tone: i.status == 'refunded' ? BadgeTone.neutral : BadgeTone.success),
                      ]),
                      SizedBox(height: 8.h),
                      KeyValueRow('Invoice no.', i.invoiceNo),
                      KeyValueRow('Order / plan', i.referenceNo),
                      KeyValueRow('Date', DateLabels.full(i.date)),
                    ],
                  ),
                ),
                _party('Sold by', i.seller.name, [i.seller.address, if (i.seller.gstin != null) 'GSTIN ${i.seller.gstin}', if (i.seller.phone != null) '+91 ${i.seller.phone}']),
                _party('Billed to', i.buyer.name, [
                  if (i.buyer.company != null) i.buyer.company!,
                  '+91 ${i.buyer.mobile}',
                  i.buyer.address,
                  if (i.buyer.gstin != null) 'GSTIN ${i.buyer.gstin}',
                ]),
                SummaryCard(
                  title: 'Items',
                  rows: [
                    for (final l in i.lines) KeyValueRow('${l.title} × ${l.quantity}', l.amount.rupee),
                    KeyValueRow('Subtotal', i.subtotal.rupee),
                    KeyValueRow('Delivery fee', i.deliveryFee == 0 ? 'FREE' : i.deliveryFee.rupee),
                    if (i.deposit > 0) KeyValueRow('Refundable can deposit', i.deposit.rupee),
                  ],
                  total: KeyValueRow('Total paid', i.total.rupee, emphasize: true),
                  footer: Text('Paid by ${i.paymentMethod.toUpperCase()} via Razorpay${i.paymentId == null ? '' : ' · ${i.paymentId}'}',
                      style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
                ),
              ],
      );
    });
  }

  Widget _party(String title, String name, List<String> lines) {
    return AppCard(
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(), style: TextStyle(fontSize: 10.sp, fontWeight: FontWeight.w800, color: ColorsPath.grey, letterSpacing: 0.6)),
          SizedBox(height: 4.h),
          Text(name, style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
          for (final l in lines.where((l) => l.trim().isNotEmpty)) Text(l, style: TextStyle(fontSize: 11.sp, color: ColorsPath.textSecondary)),
        ],
      ),
    );
  }
}
