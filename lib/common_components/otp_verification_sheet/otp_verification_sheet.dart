
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pinput/pinput.dart';

/// Checks the OTP with the API. Return null when it is correct, or an
/// error message to show inside the sheet (it stays open for a retry).
typedef OtpVerifier = Future<String?> Function(String otp);

/// Requests a new OTP. Returns the code when the API sends it back
/// (testing mode, no SMS yet) so it can be filled in.
typedef OtpResender = Future<String?> Function();

class OtpVerificationSheet extends StatefulWidget {
  final String phoneNumber;
  final String? initialOtp;
  final OtpVerifier? onVerify;
  final OtpResender? onResend;

  const OtpVerificationSheet({
    super.key,
    required this.phoneNumber,
    this.initialOtp,
    this.onVerify,
    this.onResend,
  });

  // GLOBAL GETX BOTTOM SHEET FUNCTION

  /// Returns the verified OTP, or null if the user closed the sheet.
  static Future<String?> show({
    required String phoneNumber,
    String? initialOtp,
    OtpVerifier? onVerify,
    OtpResender? onResend,
  }) {
    return Get.bottomSheet<String>(
      OtpVerificationSheet(
        phoneNumber: phoneNumber,
        initialOtp: initialOtp,
        onVerify: onVerify,
        onResend: onResend,
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      isDismissible: true,
      enableDrag: true,
    );
  }

  @override
  State<OtpVerificationSheet> createState() =>
      _OtpVerificationSheetState();
}

class _OtpVerificationSheetState
    extends State<OtpVerificationSheet> {

  // COLORS

  static const Color primary = Color(0xFF1976ED);
  static const Color cyan = Color(0xFF04B8D8);
  static const Color dark = Color(0xFF142743);
  static const Color grey = Color(0xFF8493AA);
  static const Color border = Color(0xFFDDE7F5);
  static const Color background = Color(0xFFF3F7FF);
  static const Color green = Color(0xFF10A875);

  // CONTROLLERS

  final TextEditingController _otpController =
      TextEditingController();

  final FocusNode _otpFocusNode = FocusNode();

  Timer? _timer;

  int _remainingSeconds = 30;

  bool _isVerifying = false;
  bool _isResending = false;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fillOtp(widget.initialOtp);
    _startTimer();
  }

  /// Testing mode: the API returns the OTP (no SMS yet), so it is pre-filled.
  void _fillOtp(String? otp) {
    if (otp == null || otp.length != 4) return;
    _otpController.text = otp;
  }

  // TIMER

  void _startTimer() {
    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) return;

        if (_remainingSeconds > 0) {
          setState(() {
            _remainingSeconds--;
          });
        } else {
          timer.cancel();
        }
      },
    );
  }

  // OTP INPUT

  void _addDigit(String digit) {
    if (_isVerifying || _otpController.text.length >= 4) {
      return;
    }

    setState(() {
      _errorMessage = null;

      _otpController.text += digit;
    });
  }

  void _removeDigit() {
    if (_isVerifying || _otpController.text.isEmpty) {
      return;
    }

    setState(() {
      _errorMessage = null;

      _otpController.text = _otpController.text.substring(
        0,
        _otpController.text.length - 1,
      );
    });
  }

  // VERIFY OTP

  Future<void> _verifyOtp() async {
    if (_otpController.text.length != 4) {
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      final error = await widget.onVerify?.call(_otpController.text);

      if (!mounted) return;

      if (error != null) {
        setState(() {
          _errorMessage = error;
          _otpController.clear();
        });
        return;
      }

      // Return entered OTP to calling screen.
      Get.back<String>(
        result: _otpController.text,
      );

    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Something went wrong. Try again.';
        _otpController.clear();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  // RESEND OTP

  Future<void> _resendOtp(String channel) async {
    if (_isResending) return;

    if (_remainingSeconds > 0) {
      return;
    }

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    try {
      final code = await widget.onResend?.call();

      if (!mounted) return;

      setState(() {
        _otpController.clear();
        _fillOtp(code);
        _remainingSeconds = 30;
      });

      _startTimer();

      Get.snackbar(
        'OTP sent',
        'A new OTP has been sent on WhatsApp to ${widget.phoneNumber}.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: dark,
        colorText: Colors.white,
        margin: const EdgeInsets.all(15),
      );

    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to resend OTP.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isResending = false;
        });
      }
    }
  }

  // EDIT MOBILE

  void _editMobile() {
    Get.back<String>();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    _otpFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxHeight: screenHeight * 0.88,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(30),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                _buildHeader(),

                _buildOtpSection(),

                _buildResendSection(),

                _buildVerifyButton(),

                _buildSecurityText(),

                _buildNumericKeypad(screenWidth),

              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // HEADER
  // ==========================================

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Color(0xFFF0F3F8),
          ),
        ),
      ),
      child: Column(
        children: [

          // DRAG HANDLE

          Container(
            height: 4,
            width: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFCDD8E7),
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          const SizedBox(height: 13),

          Row(
            children: [

              // SECURITY ICON

              Container(
                height: 46,
                width: 46,
                decoration: const BoxDecoration(
                  color: Color(0xFF079CE0),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x301979ED),
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: Colors.white,
                  size: 23,
                ),
              ),

              const SizedBox(width: 12),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Text(
                      'Verify Mobile',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: dark,
                      ),
                    ),

                    SizedBox(height: 2),

                    Text(
                      'Quick 2-step account security',
                      style: TextStyle(
                        fontSize: 13,
                        color: grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                  ],
                ),
              ),

              // CLOSE BUTTON

              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: background,
                  shape: BoxShape.circle,
                  border: Border.all(color: border),
                ),
                child: IconButton(
                  onPressed: Get.back,
                  icon: const Icon(
                    Icons.close,
                    size: 21,
                    color: Color(0xFF70839D),
                  ),
                ),
              ),

            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // OTP SECTION
  // ==========================================

  Widget _buildOtpSection() {
    final defaultTheme = PinTheme(
      width: 62,
      height: 61,
      textStyle: const TextStyle(
        fontSize: 25,
        fontWeight: FontWeight.w800,
        color: dark,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: border,
          width: 1.3,
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 17, 16, 12),
      child: Column(
        children: [

          // MOBILE TEXT

          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [

              const Text(
                'Enter the 4-digit code sent on WhatsApp to ',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF526681),
                ),
              ),

              Text(
                widget.phoneNumber,
                style: const TextStyle(
                  fontSize: 14,
                  color: dark,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(width: 6),

              GestureDetector(
                onTap: _editMobile,
                child: const Text(
                  'Edit ✎',
                  style: TextStyle(
                    fontSize: 14,
                    color: primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

            ],
          ),

          const SizedBox(height: 20),

          // PINPUT

          Pinput(
            controller: _otpController,
            focusNode: _otpFocusNode,
            length: 4,
            useNativeKeyboard: false,
            showCursor: true,
            autofocus: false,
            keyboardType: TextInputType.number,
            separatorBuilder: (index) =>
                const SizedBox(width: 9),

            defaultPinTheme: defaultTheme,

            focusedPinTheme: defaultTheme.copyWith(
              width: 62,
              height: 61,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: primary,
                  width: 2.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: primary.withValues(alpha: 0.12),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),

            submittedPinTheme: defaultTheme.copyWith(
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: primary,
                  width: 1.8,
                ),
              ),
            ),

            followingPinTheme: defaultTheme.copyWith(
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: border,
                ),
              ),
            ),

            onChanged: (value) {
              setState(() {
                _errorMessage = null;
              });
            },
          ),

          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: const TextStyle(
                color: Colors.red,
                fontSize: 12,
              ),
            ),
          ],

        ],
      ),
    );
  }

  // ==========================================
  // RESEND SECTION
  // ==========================================

  Widget _buildResendSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 5,
      ),
      child: Row(
        children: [

          const Icon(
            Icons.access_time,
            size: 17,
            color: primary,
          ),

          const SizedBox(width: 5),

          Expanded(
            child: Text(
              _remainingSeconds > 0
                  ? 'Resend code in 00:${_remainingSeconds.toString().padLeft(2, '0')}'
                  : 'Resend code now',
              style: const TextStyle(
                fontSize: 13,
                color: dark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          GestureDetector(
            onTap: _remainingSeconds > 0 || _isResending
                ? null
                : () => _resendOtp('whatsapp'),
            child: Row(
              children: [
                Icon(
                  Icons.chat_outlined,
                  color: _remainingSeconds > 0 ? const Color(0xFF9BAAC0) : green,
                  size: 15,
                ),
                const SizedBox(width: 4),
                Text(
                  'Resend OTP',
                  style: TextStyle(
                    color: _remainingSeconds > 0
                        ? const Color(0xFF9BAAC0)
                        : green,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

        ],
      ),
    );
  }

  // ==========================================
  // VERIFY BUTTON
  // ==========================================

  Widget _buildVerifyButton() {
    final canVerify = _otpController.text.length == 4;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Container(
        height: 57,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: canVerify
                ? [primary, cyan]
                : [
                    const Color(0xFF8BA6CB),
                    const Color(0xFF8BA6CB),
                  ],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.23),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: canVerify && !_isVerifying
              ? _verifyOtp
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: _isVerifying
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [

                    Text(
                      'Verify & Proceed',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),

                    SizedBox(width: 10),

                    Icon(
                      Icons.arrow_forward,
                      color: Colors.white,
                      size: 21,
                    ),

                  ],
                ),
        ),
      ),
    );
  }

  // ==========================================
  // SECURITY TEXT
  // ==========================================

  Widget _buildSecurityText() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [

          Icon(
            Icons.verified_outlined,
            color: green,
            size: 15,
          ),

          SizedBox(width: 5),

          Text(
            '100% Secure Instant Verification',
            style: TextStyle(
              fontSize: 12,
              color: grey,
              fontWeight: FontWeight.w600,
            ),
          ),

        ],
      ),
    );
  }

  // ==========================================
  // CUSTOM NUMERIC KEYPAD
  // ==========================================

  Widget _buildNumericKeypad(double screenWidth) {
    final keys = [
      '1', '2', '3',
      '4', '5', '6',
      '7', '8', '9',
      'ABC', '0', 'DELETE',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: const BoxDecoration(
        color: background,
        border: Border(
          top: BorderSide(
            color: Color(0xFFE9EFF8),
          ),
        ),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: keys.length,

        gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.05,
        ),

        itemBuilder: (context, index) {
          final key = keys[index];

          if (key == 'ABC') {
            return const Center(
              child: Text(
                'ABC',
                style: TextStyle(
                  color: Color(0xFF9BAAC0),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            );
          }

          return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _isVerifying
                  ? null
                  : () {
                      if (key == 'DELETE') {
                        _removeDigit();
                      } else {
                        _addDigit(key);
                      }
                    },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: border,
                    width: 1.1,
                  ),
                ),
                child: key == 'DELETE'
                    ? const Icon(
                        Icons.backspace_outlined,
                        color: Color(0xFF526681),
                        size: 22,
                      )
                    : Text(
                        key,
                        style: const TextStyle(
                          fontSize: 21,
                          color: dark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
