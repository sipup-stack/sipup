import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

class NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const NavItem({required this.icon, required this.activeIcon, required this.label});
}

/// Bottom navigation used by every role shell (Customer / Supplier / Partner).
class RoleBottomNav extends StatelessWidget {
  final List<NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const RoleBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ColorsPath.white,
        border: const Border(top: BorderSide(color: ColorsPath.lightBorder)),
        boxShadow: [
          BoxShadow(
            color: ColorsPath.primary.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 6.h),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(child: _tab(items[i], i == currentIndex, () => onTap(i))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(NavItem item, bool active, VoidCallback onTap) {
    final color = active ? ColorsPath.primary : ColorsPath.hintText;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 4.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: active ? ColorsPath.pillBackground : Colors.transparent,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Icon(active ? item.activeIcon : item.icon, size: 21.sp, color: color),
            ),
            SizedBox(height: 3.h),
            Text(
              item.label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 9.5.sp,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
