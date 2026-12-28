import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/core/utils/after_build.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Stock: − [ typed number ] +. Type big numbers directly instead of tapping +
/// many times. [onChanged] fires on +/- and when typing is done.
class StockEditor extends StatefulWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final int step;

  const StockEditor({super.key, required this.value, required this.onChanged, this.step = 1});

  @override
  State<StockEditor> createState() => _StockEditorState();
}

class _StockEditorState extends State<StockEditor> {
  late final TextEditingController _text = TextEditingController(text: '${widget.value}');
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      // Focus is often lost while a new route / sheet is being built:
      // commit after the frame so no Obx is changed during build.
      if (!_focus.hasFocus) runAfterBuild(() {
        if (mounted) _commit();
      });
    });
  }

  @override
  void didUpdateWidget(covariant StockEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus && oldWidget.value != widget.value) _text.text = '${widget.value}';
  }

  void _commit() {
    final n = int.tryParse(_text.text.trim());
    if (n == null || n < 0) {
      _text.text = '${widget.value}';
      return;
    }
    if (n != widget.value) widget.onChanged(n);
  }

  void _step(int delta) {
    final current = int.tryParse(_text.text.trim()) ?? widget.value;
    final next = (current + delta).clamp(0, 100000);
    _text.text = '$next';
    widget.onChanged(next);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Widget _btn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: Container(
          width: 32.w,
          height: 32.w,
          decoration: BoxDecoration(color: ColorsPath.pillBackground, borderRadius: BorderRadius.circular(10.r)),
          child: Icon(icon, size: 16.sp, color: ColorsPath.primary),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _btn(Icons.remove, () => _step(-widget.step)),
        SizedBox(width: 6.w),
        SizedBox(
          width: 64.w,
          height: 34.h,
          child: TextField(
            controller: _text,
            focusNode: _focus,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            onSubmitted: (_) => _commit(),
            style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary),
            decoration: InputDecoration(
              contentPadding: EdgeInsets.zero,
              filled: true,
              fillColor: ColorsPath.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r), borderSide: const BorderSide(color: ColorsPath.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r), borderSide: const BorderSide(color: ColorsPath.border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r), borderSide: const BorderSide(color: ColorsPath.primary, width: 1.5)),
            ),
          ),
        ),
        SizedBox(width: 6.w),
        _btn(Icons.add, () => _step(widget.step)),
      ],
    );
  }
}
