import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

class NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const NavItem({required this.icon, required this.activeIcon, required this.label});
}

/// Bottom navigation used by every role shell (Customer / Supplier / Partner).
/// The blue pill slides to the selected tab.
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
        boxShadow: [BoxShadow(color: ColorsPath.navySurface.withValues(alpha: 0.09), blurRadius: 20, offset: const Offset(0, -5))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(8.w, 7.h, 8.w, 5.h),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 30.h,
                child: AnimatedAlign(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: Alignment(items.length < 2 ? 0 : -1 + 2 * currentIndex / (items.length - 1), 0),
                child: FractionallySizedBox(
                  widthFactor: 1 / items.length,
                  child: Center(
                    child: Container(
                      height: 30.h,
                      width: 54.w,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue]),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                    ),
                  ),
                ),
              ),
              ),
              Row(
                children: [
                  for (var i = 0; i < items.length; i++) Expanded(child: _tab(items[i], i == currentIndex, () => onTap(i))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(NavItem item, bool active, VoidCallback onTap) {
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!active) HapticFeedback.selectionClick();
          onTap();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 30.h,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  active ? item.activeIcon : item.icon,
                  key: ValueKey(active),
                  size: 21.sp,
                  color: active ? ColorsPath.white : ColorsPath.hintText,
                ),
              ),
            ),
            SizedBox(height: 3.h),
            Text(
              item.label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 9.5.sp,
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                color: active ? ColorsPath.primary : ColorsPath.hintText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
