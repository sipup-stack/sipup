import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:pinput/pinput.dart';

import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Checks the OTP with the API. Return null when it is correct, or an
/// error message to show inside the sheet (it stays open for a retry).
typedef OtpVerifier = Future<String?> Function(String otp);

/// Requests a new OTP. Returns the code only in local testing (no SMS key on
/// the server), so it can be filled in. Throws [ApiException] if it fails.
typedef OtpResender = Future<String?> Function();

/// "Enter the code we sent by SMS". Verifies by itself when the last digit is
/// typed; the phone keyboard can offer the code from the SMS.
class OtpVerificationSheet extends StatefulWidget {
  final String phoneNumber;
  final int length;
  final int resendSeconds;
  final String? initialOtp;
  final OtpVerifier onVerify;
  final OtpResender onResend;

  const OtpVerificationSheet({
    super.key,
    required this.phoneNumber,
    required this.onVerify,
    required this.onResend,
    this.length = 6,
    this.resendSeconds = 30,
    this.initialOtp,
  });

  /// Returns the verified OTP, or null if the user closed the sheet.
  static Future<String?> show({
    required String phoneNumber,
    required OtpVerifier onVerify,
    required OtpResender onResend,
    int length = 6,
    int resendSeconds = 30,
    String? initialOtp,
  }) async {
    final result = await Get.bottomSheet<dynamic>(
      OtpVerificationSheet(
        phoneNumber: phoneNumber,
        length: length,
        resendSeconds: resendSeconds,
        initialOtp: initialOtp,
        onVerify: onVerify,
        onResend: onResend,
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
    return result is String ? result : null;
  }

  @override
  State<OtpVerificationSheet> createState() => _OtpVerificationSheetState();
}

class _OtpVerificationSheetState extends State<OtpVerificationSheet> {
  final _otp = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  late int _wait = widget.resendSeconds;
  bool _verifying = false;
  bool _resending = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _fill(widget.initialOtp);
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otp.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _fill(String? code) {
    if (code != null && code.length == widget.length) _otp.text = code;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_wait <= 1) timer.cancel();
      setState(() => _wait = _wait > 0 ? _wait - 1 : 0);
    });
  }

  Future<void> _verify() async {
    if (_verifying || _otp.text.length != widget.length) return;
    final code = _otp.text;
    setState(() {
      _verifying = true;
      _error = null;
      _notice = null;
    });
    String? error;
    try {
      error = await widget.onVerify(code);
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    }
    if (!mounted) return;
    if (error == null) {
      HapticFeedback.mediumImpact();
      Get.back(result: code);
      return;
    }
    HapticFeedback.heavyImpact();
    setState(() {
      _verifying = false;
      _error = error;
      _otp.clear();
    });
    _focus.requestFocus();
  }

  Future<void> _resend() async {
    if (_resending || _wait > 0) return;
    setState(() {
      _resending = true;
      _error = null;
      _notice = null;
    });
    try {
      final code = await widget.onResend();
      if (!mounted) return;
      setState(() {
        _otp.clear();
        _fill(code);
        _wait = widget.resendSeconds;
        _notice = 'A new OTP is on its way by SMS.';
      });
      _startTimer();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not send a new OTP. Please try again.');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cell = widget.length > 4 ? 46.0 : 58.0;
    final theme = PinTheme(
      width: cell.w,
      height: 54.h,
      textStyle: TextStyle(fontFamily: 'Poppins', fontSize: 21.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary),
      decoration: BoxDecoration(
        color: ColorsPath.backgroundGradientEnd,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: ColorsPath.border, width: 1.3),
      ),
    );
    PinTheme bordered(Color color) => theme.copyWith(
          decoration: theme.decoration!.copyWith(color: ColorsPath.white, border: Border.all(color: color, width: 1.8)),
        );

    return Container(
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 18.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 4,
                width: 42.w,
                decoration: BoxDecoration(color: ColorsPath.lightGrey, borderRadius: BorderRadius.circular(4)),
              ),
              SizedBox(height: 16.h),
              Container(
                height: 58.w,
                width: 58.w,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue]),
                ),
                child: Icon(Icons.sms_outlined, color: ColorsPath.white, size: 27.sp),
              ),
              SizedBox(height: 12.h),
              Text('Verify your number', style: TextStyle(fontSize: 19.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
              SizedBox(height: 4.h),
              Text(
                'Enter the ${widget.length}-digit OTP sent by SMS to',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.grey),
              ),
              InkWell(
                onTap: _verifying ? null : () => Get.back<void>(),
                borderRadius: BorderRadius.circular(8.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.phoneNumber, style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                      SizedBox(width: 5.w),
                      Icon(Icons.edit_outlined, size: 15.sp, color: ColorsPath.primary),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Pinput(
                controller: _otp,
                focusNode: _focus,
                length: widget.length,
                autofocus: true,
                enabled: !_verifying,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                separatorBuilder: (_) => SizedBox(width: 7.w),
                defaultPinTheme: theme,
                focusedPinTheme: bordered(ColorsPath.primary),
                submittedPinTheme: bordered(ColorsPath.primary.withValues(alpha: 0.55)),
                errorPinTheme: bordered(ColorsPath.error),
                forceErrorState: _error != null,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onCompleted: (_) => _verify(),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                child: _error == null && _notice == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: EdgeInsets.only(top: 10.h),
                        child: Text(
                          _error ?? _notice!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w600,
                            color: _error != null ? ColorsPath.error : ColorsPath.statusGreen,
                          ),
                        ),
                      ),
              ),
              SizedBox(height: 18.h),
              GradientButton(text: 'Verify & continue', isLoading: _verifying, onPressed: _verify),
              SizedBox(height: 10.h),
              TextButton(
                onPressed: _wait > 0 || _resending ? null : _resend,
                child: Text(
                  _resending
                      ? 'Sending…'
                      : _wait > 0
                          ? 'Resend OTP in 0:${_wait.toString().padLeft(2, '0')}'
                          : 'Resend OTP',
                  style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
