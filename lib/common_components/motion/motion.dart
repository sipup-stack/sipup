import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Small motion kit shared by every screen. All of it respects the phone's
/// "Remove animations" accessibility setting.
bool _reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Shrinks a little while pressed (cards, buttons, product tiles). Only listens
/// to the raw pointer, so taps and scrolling of [child] keep working.
class Pressable extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final double scale;

  const Pressable({super.key, required this.child, this.enabled = true, this.scale = 0.97});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  Offset? _down;

  void _set(Offset? value) {
    if (mounted && (_down == null) != (value == null)) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Listener(
      onPointerDown: (e) => _set(e.position),
      onPointerMove: (e) {
        final start = _down;
        if (start != null && (e.position - start).distance > 12) _set(null); // scrolling
      },
      onPointerUp: (_) => _set(null),
      onPointerCancel: (_) => _set(null),
      child: AnimatedScale(
        scale: _down != null && !_reduceMotion(context) ? widget.scale : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Fades and slides [child] up once, when it first appears. [index] staggers a list.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  final double offset;

  const FadeSlideIn({super.key, required this.child, this.index = 0, this.offset = 14});

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  static const _move = 300;
  late final int _delay = widget.index.clamp(0, 7) * 45;
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: Duration(milliseconds: _move + _delay));
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(_delay / (_move + _delay), 1, curve: Curves.easeOutCubic),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (_reduceMotion(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: AnimatedBuilder(
        animation: _curve,
        builder: (_, child) => Transform.translate(offset: Offset(0, (1 - _curve.value) * widget.offset), child: child),
        child: widget.child,
      ),
    );
  }
}

/// Pops in with a small bounce (payment result icon, badges).
class PopIn extends StatelessWidget {
  final Widget child;

  const PopIn({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.elasticOut,
      builder: (_, value, child) => Transform.scale(scale: value, child: child),
      child: child,
    );
  }
}

/// Moving light band over placeholder shapes while a screen loads.
class Shimmer extends StatefulWidget {
  final Widget child;

  const Shimmer({super.key, required this.child});

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (rect) {
          final x = _controller.value * 3 - 1.5;
          return LinearGradient(
            begin: Alignment(x - 1, 0),
            end: Alignment(x + 1, 0),
            colors: const [ColorsPath.lightBorder, ColorsPath.white, ColorsPath.lightBorder],
          ).createShader(rect);
        },
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Placeholder block used inside [Shimmer].
class SkeletonBox extends StatelessWidget {
  final double height;
  final double? width;
  final double radius;

  const SkeletonBox({super.key, required this.height, this.width, this.radius = 10});

  @override
  Widget build(BuildContext context) => Container(
        height: height.h,
        width: width?.w ?? double.infinity,
        decoration: BoxDecoration(color: ColorsPath.lightBorder, borderRadius: BorderRadius.circular(radius.r)),
      );
}

/// Three card-shaped placeholders: what most SipUp screens look like once loaded.
class SkeletonCards extends StatelessWidget {
  final int count;

  const SkeletonCards({super.key, this.count = 3});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Column(
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: EdgeInsets.only(bottom: 14.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SkeletonBox(height: 64, width: 64, radius: 16),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 4.h),
                        const SkeletonBox(height: 13),
                        SizedBox(height: 9.h),
                        const SkeletonBox(height: 11, width: 150),
                        SizedBox(height: 9.h),
                        const SkeletonBox(height: 11, width: 90),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
