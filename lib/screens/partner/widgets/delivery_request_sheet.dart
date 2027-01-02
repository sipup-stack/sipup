import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/expandable_text/expandable_text.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/partner_models.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// What the partner chose on the popup.
enum RequestAnswer { accept, reject, timeout }

/// Ola-style "New delivery" popup: earning, shop → customer area + pincode,
/// items and a countdown. Accept / Reject. Closes itself when the timer ends.
class DeliveryRequestSheet extends StatefulWidget {
  final DeliveryRequest request;
  final int queued;

  const DeliveryRequestSheet({super.key, required this.request, this.queued = 0});

  /// Shows the popup and returns the answer (timeout when the timer ends).
  static Future<RequestAnswer> show(DeliveryRequest request, {int queued = 0}) async {
    HapticFeedback.heavyImpact();
    final answer = await Get.bottomSheet<dynamic>(
      DeliveryRequestSheet(request: request, queued: queued),
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
    return answer is RequestAnswer ? answer : RequestAnswer.timeout;
  }

  @override
  State<DeliveryRequestSheet> createState() => _DeliveryRequestSheetState();
}

class _DeliveryRequestSheetState extends State<DeliveryRequestSheet> {
  late int _left = widget.request.secondsLeft();
  Timer? _timer;

  int get _total => widget.request.timeoutSec <= 0 ? 120 : widget.request.timeoutSec;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = widget.request.secondsLeft();
      if (!mounted) return;
      setState(() => _left = left);
      if (left <= 0) _close(RequestAnswer.timeout);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _close(RequestAnswer a) {
    _timer?.cancel();
    if (Get.isBottomSheetOpen ?? false) Get.back(result: a);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final progress = (_left / _total).clamp(0.0, 1.0);
    return PopScope(
      canPop: false,
      child: Container(
        decoration: BoxDecoration(color: ColorsPath.white, borderRadius: BorderRadius.vertical(top: Radius.circular(26.r))),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header with the earning and the timer
              Container(
                padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 14.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue]),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
                ),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('NEW DELIVERY REQUEST', style: TextStyle(fontSize: 10.sp, letterSpacing: 0.8, fontWeight: FontWeight.w800, color: ColorsPath.navyMutedText)),
                      SizedBox(height: 4.h),
                      Text('Earn ${r.earning.rupee}', style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.w900, color: ColorsPath.white)),
                      SizedBox(height: 2.h),
                      Text('Order #${r.orderNo}${r.isBulk ? ' · Bulk' : ''}', style: TextStyle(fontSize: 11.sp, color: ColorsPath.white.withValues(alpha: 0.85))),
                    ]),
                  ),
                  SizedBox(
                    width: 58.w,
                    height: 58.w,
                    child: Stack(alignment: Alignment.center, children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 5,
                          backgroundColor: ColorsPath.white.withValues(alpha: 0.25),
                          valueColor: const AlwaysStoppedAnimation(ColorsPath.white),
                        ),
                      ),
                      Text('${_left}s', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w900, color: ColorsPath.white)),
                    ]),
                  ),
                ]),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 6.h),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _stop(Icons.storefront, ColorsPath.navySurface, 'Pick up', r.shopName.isEmpty ? 'Shop' : r.shopName, r.shopAddress),
                  Align(alignment: Alignment.centerLeft, child: Container(margin: EdgeInsets.only(left: 15.w), height: 14.h, width: 2, color: ColorsPath.border)),
                  _stop(
                    Icons.location_on,
                    ColorsPath.error,
                    'Deliver to · ${r.dropPincode}',
                    r.dropArea.isEmpty ? 'Customer' : r.dropArea,
                    [r.dropAddress, if (r.dropLandmark.isNotEmpty) 'Near ${r.dropLandmark}'].join('\n'),
                  ),
                  SizedBox(height: 12.h),
                  Wrap(spacing: 6.w, runSpacing: 6.h, children: [
                    StatusBadge('${r.itemsCount} item${r.itemsCount == 1 ? '' : 's'}', tone: BadgeTone.neutral),
                    StatusBadge(r.packed ? 'Packed · ready' : 'Shop is packing', tone: r.packed ? BadgeTone.success : BadgeTone.warning),
                    if (r.timeSlot != null) StatusBadge(r.timeSlot!, tone: BadgeTone.info),
                  ]),
                  if (r.items.isNotEmpty) ...[
                    SizedBox(height: 8.h),
                    ExpandableText(r.items.join(' · '), lines: 2, style: TextStyle(fontSize: 11.sp, color: ColorsPath.textSecondary)),
                  ],
                  if (widget.queued > 0) ...[
                    SizedBox(height: 8.h),
                    Text('${widget.queued} more request${widget.queued > 1 ? 's' : ''} waiting', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey, fontWeight: FontWeight.w600)),
                  ],
                ]),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 14.h),
                child: Row(children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: () => _close(RequestAnswer.reject),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ColorsPath.error,
                        side: const BorderSide(color: ColorsPath.error),
                        minimumSize: Size.fromHeight(48.h),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30.r)),
                      ),
                      child: Text('Reject', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    flex: 3,
                    child: GradientButton(text: 'Accept', icon: Icons.check_circle_outline, onPressed: () => _close(RequestAnswer.accept)),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stop(IconData icon, Color color, String label, String title, String subtitle) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CircleAvatar(radius: 16.r, backgroundColor: color.withValues(alpha: 0.1), child: Icon(icon, size: 17.sp, color: color)),
      SizedBox(width: 10.w),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(), style: TextStyle(fontSize: 9.5.sp, letterSpacing: 0.5, fontWeight: FontWeight.w800, color: ColorsPath.grey)),
          Text(title, style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
          if (subtitle.trim().isNotEmpty)
            ExpandableText(subtitle, lines: 3, style: TextStyle(fontSize: 11.sp, color: ColorsPath.textSecondary, height: 1.3)),
        ]),
      ),
    ]);
  }
}
