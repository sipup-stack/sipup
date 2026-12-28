import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/bar_chart/bar_chart.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Supplier monthly report with a month picker (last 12 months).
class SupplierReportsController extends GetxController {
  final _repo = SupplierRepository.to;
  final state = ViewState.loading.obs;
  final error = ''.obs;
  final months = <ReportMonth>[].obs;
  final month = RxnString();
  final report = Rxn<SupplierMonthlyReport>();

  @override
  void onInit() {
    super.onInit();
    _init();
  }

  Future<void> _init() async {
    try {
      months.assignAll(await _repo.reportMonths());
    } catch (_) {}
    await load(months.isEmpty ? null : months.first.month);
  }

  Future<void> load(String? m) async {
    month.value = m;
    state.value = ViewState.loading;
    try {
      report.value = await _repo.monthlyReport(month: m);
      state.value = ViewState.success;
    } on ApiException catch (e) {
      error.value = e.message;
      state.value = ViewState.error;
    }
  }
}

class SupplierReportsScreen extends GetView<SupplierReportsController> {
  const SupplierReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final r = controller.report.value;
      return AppScaffold(
        header: const AppHeader(title: 'Monthly report'),
        onRefresh: () => controller.load(controller.month.value),
        children: [
          if (controller.months.isNotEmpty) _monthPicker(),
          if (controller.state.value != ViewState.success || r == null)
            StateView(
              state: controller.state.value == ViewState.success ? ViewState.loading : controller.state.value,
              onRetry: () => controller.load(controller.month.value),
              errorMessage: controller.error.value,
              builder: (_) => const SizedBox.shrink(),
            )
          else
            ..._report(r),
        ],
      );
    });
  }

  Widget _monthPicker() {
    return SizedBox(
      height: 64.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: controller.months.length,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (_, i) {
          final m = controller.months[i];
          final selected = m.month == controller.month.value;
          return GestureDetector(
            onTap: () => controller.load(m.month),
            child: Container(
              width: 92.w,
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: selected ? ColorsPath.primary : ColorsPath.white,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: selected ? ColorsPath.primary : ColorsPath.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(m.label, style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800, color: selected ? ColorsPath.white : ColorsPath.textPrimary)),
                  Text(m.earnings.rupee, style: TextStyle(fontSize: 10.5.sp, color: selected ? ColorsPath.white : ColorsPath.grey)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _report(SupplierMonthlyReport r) {
    final change = r.changePercent;
    return [
      Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue]),
          borderRadius: BorderRadius.circular(22.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.label.toUpperCase(), style: TextStyle(fontSize: 10.sp, letterSpacing: 0.6, fontWeight: FontWeight.w800, color: ColorsPath.white.withValues(alpha: 0.85))),
            Text(r.earnings.rupee, style: TextStyle(fontSize: 28.sp, fontWeight: FontWeight.w900, color: ColorsPath.white)),
            Row(children: [
              Text('Your earnings · ${r.delivered} delivered orders', style: TextStyle(fontSize: 11.sp, color: ColorsPath.white)),
              const Spacer(),
              if (change != null)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(color: ColorsPath.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10.r)),
                  child: Text('${change >= 0 ? '▲' : '▼'} ${change.abs()}% vs last month',
                      style: TextStyle(fontSize: 10.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
                ),
            ]),
          ],
        ),
      ),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8.h,
        crossAxisSpacing: 8.w,
        childAspectRatio: 1.3,
        children: [
          _stat('Orders received', '${r.ordersReceived}'),
          _stat('Delivered', '${r.delivered}'),
          _stat('Rejected / cancelled', '${r.rejected + r.cancelled}'),
          _stat('Sales (customer paid)', r.sales.rupee),
          _stat('Units sold', '${r.unitsSold}'),
          _stat('Avg per order', r.averageOrderEarning.rupee),
          _stat('20L cans delivered', '${r.subscriptionCans}'),
          _stat('New subscribers', '${r.newSubscribers}'),
          _stat('Active subscribers', '${r.activeSubscribers}'),
        ],
      ),
      const SectionTitle('Daily earnings'),
      AppCard(
        child: SimpleBarChart(
          bars: [for (final d in r.daily) (label: '${d.day}', value: d.earnings)],
          format: (v) => v.rupee,
        ),
      ),
      if (r.bestDay != null)
        Text('Best day: ${r.bestDay!.day} ${r.label.split(' ').first} – ${r.bestDay!.earnings.rupee} from ${r.bestDay!.orders} orders',
            style: TextStyle(fontSize: 11.sp, color: ColorsPath.textSecondary, fontWeight: FontWeight.w600)),
      const SectionTitle('Orders by type'),
      AppCard(
        child: Column(
          children: [
            for (final e in [('Retail', 'retail'), ('Bulk', 'bulk'), ('20L subscription', 'subscription')])
              _typeRow(e.$1, r.byType[e.$2]?.orders ?? 0, r.byType[e.$2]?.earnings ?? 0, r.earnings),
          ],
        ),
      ),
      if (r.topProducts.isNotEmpty) ...[
        const SectionTitle('Top products'),
        AppCard(
          padding: EdgeInsets.symmetric(vertical: 4.h),
          child: Column(
            children: [
              for (var i = 0; i < r.topProducts.length; i++)
                ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 13.r,
                    backgroundColor: ColorsPath.pillBackground,
                    child: Text('${i + 1}', style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary)),
                  ),
                  title: Text(r.topProducts[i].title, style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700)),
                  subtitle: Text('${r.topProducts[i].quantity} units · sales ${r.topProducts[i].sales.rupee}', style: TextStyle(fontSize: 10.5.sp)),
                  trailing: Text(r.topProducts[i].earnings.rupee, style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.statusGreen)),
                ),
            ],
          ),
        ),
      ],
      SizedBox(height: 10.h),
    ];
  }

  Widget _stat(String label, String value) => AppCard(
        padding: EdgeInsets.all(10.w),
        radius: 14,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, maxLines: 1, style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w900, color: ColorsPath.textPrimary))),
            SizedBox(height: 2.h),
            Text(label, maxLines: 2, style: TextStyle(fontSize: 9.5.sp, color: ColorsPath.grey, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _typeRow(String label, int orders, int earnings, int total) {
    final share = total == 0 ? 0.0 : earnings / total;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text('$label · $orders orders', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700))),
            Text(earnings.rupee, style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w800)),
          ]),
          SizedBox(height: 4.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(6.r),
            child: LinearProgressIndicator(value: share, minHeight: 6.h, backgroundColor: ColorsPath.progressTrack),
          ),
        ],
      ),
    );
  }
}
