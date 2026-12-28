import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// [–  2  +] stepper used for cart items, cans, bulk cases.
class QuantityStepper extends StatelessWidget {
  final int value;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;
  final double size;

  const QuantityStepper({
    super.key,
    required this.value,
    this.onIncrement,
    this.onDecrement,
    this.size = 26,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: ColorsPath.pillBackground,
        borderRadius: BorderRadius.circular(30.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _button(Icons.remove, onDecrement, filled: false),
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: 26.w),
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w800,
                color: ColorsPath.textPrimary,
              ),
            ),
          ),
          _button(Icons.add, onIncrement, filled: true),
        ],
      ),
    );
  }

  Widget _button(IconData icon, VoidCallback? onTap, {required bool filled}) {
    return Material(
      color: filled ? ColorsPath.primary : ColorsPath.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          height: size.w,
          width: size.w,
          child: Icon(
            icon,
            size: 15.sp,
            color: filled ? ColorsPath.white : ColorsPath.primary,
          ),
        ),
      ),
    );
  }
}

/// Round "+" add button that turns into a [QuantityStepper] once added.
class AddToCartControl extends StatelessWidget {
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const AddToCartControl({
    super.key,
    required this.quantity,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
      child: _control(),
    );
  }

  Widget _control() {
    if (quantity > 0) {
      return QuantityStepper(
        key: const ValueKey('stepper'),
        value: quantity,
        onIncrement: onAdd,
        onDecrement: onRemove,
        size: 24,
      );
    }
    return Material(
      key: const ValueKey('add'),
      color: ColorsPath.primary,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          HapticFeedback.lightImpact();
          onAdd();
        },
        child: SizedBox(
          height: 32.w,
          width: 32.w,
          child: Icon(Icons.add, color: ColorsPath.white, size: 18.sp),
        ),
      ),
    );
  }
}
