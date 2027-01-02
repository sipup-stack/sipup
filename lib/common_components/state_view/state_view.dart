import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/motion/motion.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Renders loading / error / empty states, or [builder] on success.
class StateView extends StatelessWidget {
  final ViewState state;
  final WidgetBuilder builder;
  final VoidCallback? onRetry;
  final String errorMessage;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;
  final String? emptyActionText;
  final String? emptyArt;
  final VoidCallback? onEmptyAction;

  const StateView({
    super.key,
    required this.state,
    required this.builder,
    this.onRetry,
    this.errorMessage = 'Something went wrong. Please try again.',
    this.emptyTitle = 'Nothing here yet',
    this.emptyMessage = '',
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyActionText,
    this.emptyArt,
    this.onEmptyAction,
  });

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case ViewState.loading:
        return const LoadingView();
      case ViewState.error:
        return MessageView(
          icon: Icons.wifi_off_rounded,
          title: 'Oops!',
          message: errorMessage,
          actionText: onRetry == null ? null : 'Try Again',
          onAction: onRetry,
          tone: ColorsPath.error,
        );
      case ViewState.empty:
        return MessageView(
          icon: emptyIcon,
          art: emptyArt,
          title: emptyTitle,
          message: emptyMessage,
          actionText: emptyActionText,
          onAction: onEmptyAction,
        );
      case ViewState.success:
        return builder(context);
    }
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: const SkeletonCards(),
    );
  }
}

/// Centered icon + title + message + optional CTA (empty / error / info).
class MessageView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionText;
  final VoidCallback? onAction;
  final Color tone;

  /// Picture from [Art] shown instead of the icon.
  final String? art;

  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.message = '',
    this.actionText,
    this.onAction,
    this.tone = ColorsPath.primary,
    this.art,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 28.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (art != null) Floating(child: ArtImage(art!, height: 118.h)) else Container(
            height: 72.w,
            width: 72.w,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34.sp, color: tone),
          ),
          SizedBox(height: 14.h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w800,
              color: ColorsPath.textPrimary,
            ),
          ),
          if (message.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.grey, height: 1.4),
            ),
          ],
          if (actionText != null && onAction != null) ...[
            SizedBox(height: 18.h),
            SizedBox(
              width: 220.w,
              child: GradientButton(text: actionText!, onPressed: onAction, height: 44),
            ),
          ],
        ],
      ),
    );
  }
}
