import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Wrap of pill chips. Works for single or multi select via [isSelected].
/// Active chip = solid blue (Figma style).
///
/// [isSelected] runs right here in the constructor, not later in [build].
/// That way, when a ChipGroup sits inside `Obx(() => ChipGroup(...))` and
/// `isSelected` reads an Rx value, GetX sees the read and rebuilds on change
/// (otherwise GetX throws "improper use of a GetX has been detected").
class ChipGroup extends StatelessWidget {
  final List<String> options;
  final List<bool> selected;
  final ValueChanged<int> onTap;

  /// When true chips scroll horizontally in one line instead of wrapping.
  final bool scrollable;

  ChipGroup({
    super.key,
    required this.options,
    required bool Function(int index) isSelected,
    required this.onTap,
    this.scrollable = false,
  }) : selected = [for (var i = 0; i < options.length; i++) isSelected(i)];

  @override
  Widget build(BuildContext context) {
    final chips = [
      for (var i = 0; i < options.length; i++)
        _Chip(label: options[i], selected: selected[i], onTap: () => onTap(i)),
    ];

    if (scrollable) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            for (final chip in chips)
              Padding(padding: EdgeInsets.only(right: 8.w), child: chip),
          ],
        ),
      );
    }
    return Wrap(spacing: 8.w, runSpacing: 8.h, children: chips);
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? ColorsPath.primary : ColorsPath.white,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? ColorsPath.primary : ColorsPath.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5.sp,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? ColorsPath.white : ColorsPath.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Equal-width segmented tabs ("Active | Past | Bulk & Custom").
class SegmentedTabs extends StatelessWidget {
  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const SegmentedTabs({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: ColorsPath.lightGrey.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(30.r),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(vertical: 9.h),
                  decoration: BoxDecoration(
                    color: i == selectedIndex ? ColorsPath.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(30.r),
                  ),
                  child: Text(
                    options[i],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: i == selectedIndex ? FontWeight.w700 : FontWeight.w500,
                      color: i == selectedIndex ? ColorsPath.white : ColorsPath.grey,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
