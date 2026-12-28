import 'package:get/get.dart';

/// Reusable form validators. Each returns a `FormFieldValidator<String>`.
class Validators {
  Validators._();

  static String? Function(String?) requiredField(String message) {
    return (value) =>
        (value == null || value.trim().isEmpty) ? message : null;
  }

  static String? Function(String?) minLength(
    int length, {
    required String emptyMessage,
    required String shortMessage,
  }) {
    return (value) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) return emptyMessage;
      if (text.length < length) return shortMessage;
      return null;
    };
  }

  static String? mobile(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Please enter mobile number';
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(text)) {
      return 'Enter valid 10-digit mobile number';
    }
    return null;
  }

  static String? optionalEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isNotEmpty && !GetUtils.isEmail(text)) {
      return 'Enter valid email address';
    }
    return null;
  }

  /// Full name as printed on Aadhaar: first and last name, letters only.
  static String? fullName(String? value) {
    final text = (value ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text.isEmpty) return 'Enter your full name as on Aadhaar';
    if (!RegExp(r"^[\p{L}\p{M}][\p{L}\p{M}.' -]*$", unicode: true).hasMatch(text)) return 'Use letters only, as on Aadhaar';
    if (!text.contains(' ')) return 'Enter first and last name, as on Aadhaar';
    return null;
  }

  static String? pincode(String? value) {
    final text = value?.trim() ?? '';
    if (!RegExp(r'^\d{6}$').hasMatch(text)) return 'Enter valid pincode';
    return null;
  }

  static String? optionalGstin(String? value) {
    final text = value?.trim().toUpperCase() ?? '';
    if (text.isEmpty) return null;
    if (!RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z][A-Z\d]Z[A-Z\d]$').hasMatch(text)) {
      return 'Enter valid 15-character GSTIN';
    }
    return null;
  }

  /// Indian registration number, e.g. CG04AB1234, CG 04 A 1234 or 22BH1234AA.
  static String? vehicleNumber(String? value) {
    final text = (value ?? '').replaceAll(' ', '').toUpperCase();
    if (text.isEmpty) return 'Enter vehicle number';
    final standard = RegExp(r'^[A-Z]{2}\d{1,2}[A-Z]{0,3}\d{4}$');
    final bharat = RegExp(r'^\d{2}BH\d{4}[A-Z]{1,2}$');
    if (!standard.hasMatch(text) && !bharat.hasMatch(text)) {
      return 'Enter valid vehicle number (e.g. CG04 AB 1234)';
    }
    return null;
  }

  static bool isValidMobile(String value) => mobile(value) == null;
}
