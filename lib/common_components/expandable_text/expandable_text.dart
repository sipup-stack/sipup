import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Text that may be cut with "…": tap it to read everything, tap again to close.
/// Use it on cards that do not open a detail screen. With [showToggle] a
/// "Read more / Read less" link is shown for long text (product description).
class ExpandableText extends StatefulWidget {
  final String text;
  final int lines;
  final TextStyle? style;
  final bool showToggle;

  const ExpandableText(this.text, {super.key, this.lines = 1, this.style, this.showToggle = false});

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    // About 45 characters fit on one line of a full-width card.
    final long = widget.text.length > widget.lines * 45 || '\n'.allMatches(widget.text).length >= widget.lines;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _open = !_open),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.topLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.text,
              maxLines: _open ? null : widget.lines,
              overflow: _open ? null : TextOverflow.ellipsis,
              style: widget.style,
            ),
            if (widget.showToggle && long)
              Padding(
                padding: EdgeInsets.only(top: 4.h),
                child: Text(
                  _open ? 'Read less' : 'Read more',
                  style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
