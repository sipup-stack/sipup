import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Simple vertical bar chart (supplier monthly report). Tap a bar to see its value.
class SimpleBarChart extends StatefulWidget {
  final List<({String label, int value})> bars;
  final double height;
  final String Function(int value) format;

  /// Show every Nth label under the bars (daily charts have 30 bars).
  final int labelEvery;

  const SimpleBarChart({super.key, required this.bars, required this.format, this.height = 150, this.labelEvery = 5});

  @override
  State<SimpleBarChart> createState() => _SimpleBarChartState();
}

class _SimpleBarChartState extends State<SimpleBarChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final maxValue = widget.bars.fold<int>(0, (m, b) => b.value > m ? b.value : m);
    final sel = _selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 18.h,
          child: sel == null
              ? Text('Tap a bar for details', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey))
              : Text('${widget.bars[sel].label}: ${widget.format(widget.bars[sel].value)}',
                  style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary)),
        ),
        SizedBox(height: 6.h),
        SizedBox(
          height: widget.height.h,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < widget.bars.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selected = i),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: widget.bars.length > 20 ? 1.w : 4.w),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 350),
                          height: maxValue == 0 ? 2.h : (widget.bars[i].value / maxValue * widget.height).h.clamp(2.h, widget.height.h),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: i == sel
                                  ? [ColorsPath.navySurface, ColorsPath.primary]
                                  : [ColorsPath.primary, ColorsPath.aquaBlue],
                            ),
                            borderRadius: BorderRadius.vertical(top: Radius.circular(4.r)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 4.h),
        Row(
          children: [
            for (var i = 0; i < widget.bars.length; i++)
              Expanded(
                child: Text(
                  i % widget.labelEvery == 0 || i == widget.bars.length - 1 ? widget.bars[i].label : '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  softWrap: false,
                  style: TextStyle(fontSize: 8.5.sp, color: ColorsPath.grey),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
