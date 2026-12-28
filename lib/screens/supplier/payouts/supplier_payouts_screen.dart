import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/expandable_text/expandable_text.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Payouts: what the shop earned from SipUp as a statement (credits for
/// delivered orders, debits for payouts sent to the bank, running balance).
class SupplierPayoutsController extends GetxController {
  static const ranges = ['This month', 'Last month', 'Last 3 months', 'All time'];

  final state = ViewState.loading.obs;
  final error = ''.obs;
  final statement = const PayoutStatement().obs;
  final rangeIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  ({DateTime? from, DateTime? to}) get _range {
    final now = DateTime.now();
    switch (rangeIndex.value) {
      case 0:
        return (from: DateTime(now.year, now.month, 1), to: now);
      case 1:
        return (from: DateTime(now.year, now.month - 1, 1), to: DateTime(now.year, now.month, 0));
      case 2:
        return (from: DateTime(now.year, now.month - 2, 1), to: now);
      default:
        return (from: null, to: null);
    }
  }

  Future<void> load() async {
    state.value = ViewState.loading;
    try {
      final r = _range;
      statement.value = await SupplierRepository.to.statement(from: r.from, to: r.to);
      state.value = ViewState.success;
    } on ApiException catch (e) {
      error.value = e.message;
      state.value = ViewState.error;
    }
  }

  void selectRange(int i) {
    rangeIndex.value = i;
    load();
  }
}

class SupplierPayoutsScreen extends GetView<SupplierPayoutsController> {
  const SupplierPayoutsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final s = controller.statement.value;
      return AppScaffold(
        header: const AppHeader(title: 'Payments & statement'),
        onRefresh: controller.load,
        spacing: 10,
        children: [
          _summary(s),
          ChipGroup(
            options: SupplierPayoutsController.ranges,
            scrollable: true,
            isSelected: (i) => i == controller.rangeIndex.value,
            onTap: controller.selectRange,
          ),
          if (controller.state.value != ViewState.success)
            StateView(state: controller.state.value, onRetry: controller.load, errorMessage: controller.error.value, builder: (_) => const SizedBox.shrink())
          else if (s.entries.isEmpty)
            const MessageView(icon: Icons.receipt_long_outlined, title: 'No entries', message: 'Delivered orders and payouts in this period show here.')
          else ...[
            _tableHeader(),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < s.entries.length; i++) ...[
                    _row(s.entries[i]),
                    if (i < s.entries.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
          ],
          if (s.fees.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text('SipUp plan & promotion payments', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w800)),
            for (final f in s.fees)
              Row(children: [
                Expanded(child: Text('${f.title}${f.date == null ? '' : ' · ${DateLabels.short(f.date!)}'}', style: TextStyle(fontSize: 11.sp, color: ColorsPath.textSecondary))),
                Text(f.amount.rupee, style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w700)),
              ]),
          ],
          const InfoNote(
            'SipUp sends your earnings (wholesale price of delivered orders) to the bank account in Shop settings. '
            'Each payment shows here with its bank reference (UTR).',
            title: 'How you get paid',
          ),
        ],
      );
    });
  }

  Widget _summary(PayoutStatement s) {
    Widget cell(String label, int value, {Color? color}) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 10.sp, color: ColorsPath.white.withValues(alpha: 0.85), fontWeight: FontWeight.w700)),
              Text(value.rupee, style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w900, color: color ?? ColorsPath.white)),
            ],
          ),
        );
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(color: ColorsPath.navySurface, borderRadius: BorderRadius.circular(22.r)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PENDING PAYMENT', style: TextStyle(fontSize: 10.sp, letterSpacing: 0.6, color: ColorsPath.navyMutedText, fontWeight: FontWeight.w800)),
          Text(s.pending.rupee, style: TextStyle(fontSize: 26.sp, fontWeight: FontWeight.w900, color: ColorsPath.white)),
          Text('${s.deliveredOrders} delivered orders · all time', style: TextStyle(fontSize: 11.sp, color: ColorsPath.navyMutedText)),
          SizedBox(height: 14.h),
          Row(children: [
            cell('Total sales', s.totalSales),
            cell('Your earnings', s.totalEarned, color: ColorsPath.aquaBlue),
            cell('Received', s.paidOut, color: ColorsPath.statusGreen),
          ]),
        ],
      ),
    );
  }

  Widget _tableHeader() => Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        child: Row(children: [
          Expanded(child: Text('DETAILS', style: _h)),
          SizedBox(width: 70.w, child: Text('AMOUNT', textAlign: TextAlign.right, style: _h)),
          SizedBox(width: 74.w, child: Text('BALANCE', textAlign: TextAlign.right, style: _h)),
        ]),
      );

  TextStyle get _h => TextStyle(fontSize: 9.5.sp, letterSpacing: 0.5, fontWeight: FontWeight.w800, color: ColorsPath.grey);

  Widget _row(StatementEntry e) {
    final color = e.isCredit ? ColorsPath.statusGreen : e.isDebit ? ColorsPath.error : ColorsPath.warningText;
    final sign = e.isCredit ? '+' : e.isDebit ? '−' : '';
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.title, style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary)),
                ExpandableText('${DateLabels.short(e.date)} · ${e.subtitle}', lines: 2,
                    style: TextStyle(fontSize: 9.5.sp, color: ColorsPath.grey)),
              ],
            ),
          ),
          SizedBox(
            width: 70.w,
            child: Text('$sign${e.amount.rupee}', textAlign: TextAlign.right, style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w800, color: color)),
          ),
          SizedBox(
            width: 74.w,
            child: Text(e.balance.rupee, textAlign: TextAlign.right, style: TextStyle(fontSize: 11.sp, color: ColorsPath.textSecondary)),
          ),
        ],
      ),
    );
  }
}
