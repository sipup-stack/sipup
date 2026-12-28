import 'package:url_launcher/url_launcher.dart';

import 'package:sipup_app/core/utils/app_snackbar.dart';

/// Opens the phone dialer (rider, customer, shop or support).
class PhoneLauncher {
  PhoneLauncher._();

  static Future<void> call(String? number, {String who = 'this number'}) async {
    final digits = (number ?? '').replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) {
      AppSnackbar.info('Number not available', 'We could not find a phone number for $who.');
      return;
    }
    final uri = Uri(scheme: 'tel', path: digits.startsWith('+') || digits.length != 10 ? digits : '+91$digits');
    if (!await launchUrl(uri)) {
      AppSnackbar.error('Cannot call', 'Please dial $digits from your phone.');
    }
  }
}
