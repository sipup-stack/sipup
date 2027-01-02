import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/motion/motion.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Standard page layout: fixed header, scrollable body with even spacing,
/// optional sticky bottom action bar and pull-to-refresh.
/// Keeps every screen's padding, max-width (tablets) and keyboard behaviour
/// identical without copy-pasting Scaffold boilerplate.
class AppScaffold extends StatelessWidget {
  final Widget? header;
  final List<Widget> children;
  final Widget? bottomBar;
  final Future<void> Function()? onRefresh;
  final double spacing;
  final EdgeInsetsGeometry? padding;
  final Color backgroundColor;
  final Widget? floating;

  /// The header paints behind the status bar (light icons) and adds the top
  /// padding itself.
  final bool headerBehindStatusBar;

  const AppScaffold({
    super.key,
    this.header,
    required this.children,
    this.bottomBar,
    this.onRefresh,
    this.spacing = 14,
    this.padding,
    this.backgroundColor = ColorsPath.background,
    this.floating,
    this.headerBehindStatusBar = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget body = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: padding ?? EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 24.h),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 560.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _spaced(children),
          ),
        ),
      ),
    );

    if (onRefresh != null) {
      body = RefreshIndicator(onRefresh: onRefresh!, child: body);
    }

    final page = Scaffold(
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        top: !headerBehindStatusBar,
        bottom: bottomBar == null,
        child: Column(
          children: [
            if (header != null) header!,
            Expanded(
              child: floating == null
                  ? body
                  : Stack(
                      children: [
                        Positioned.fill(child: body),
                        Positioned(left: 0, right: 0, bottom: 0, child: floating!),
                      ],
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: bottomBar,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: headerBehindStatusBar ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: page,
    );
  }

  List<Widget> _spaced(List<Widget> items) {
    final result = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      result.add(FadeSlideIn(key: items[i].key is LocalKey ? items[i].key : null, index: i, child: items[i]));
      if (i < items.length - 1) result.add(SizedBox(height: spacing.h));
    }
    return result;
  }
}

/// White sticky bar at the bottom holding the main CTA(s).
class BottomActionBar extends StatelessWidget {
  final List<Widget> children;

  const BottomActionBar({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ColorsPath.white,
        border: const Border(top: BorderSide(color: ColorsPath.lightBorder)),
        boxShadow: [
          BoxShadow(
            color: ColorsPath.primary.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1) SizedBox(height: 8.h),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Small grey helper line used under CTAs ("UPI & online payment only").
class FootnoteText extends StatelessWidget {
  final String text;
  final IconData? icon;

  const FootnoteText(this.text, {super.key, this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 13.sp, color: ColorsPath.statusGreen),
          SizedBox(width: 5.w),
        ],
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey),
          ),
        ),
      ],
    );
  }
}
