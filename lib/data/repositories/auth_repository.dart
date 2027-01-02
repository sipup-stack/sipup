import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/data/models/auth_models.dart';
import 'package:sipup_app/data/models/user_role.dart';

/// Mobile + OTP login for every role.
class AuthRepository extends GetxService {
  static AuthRepository get to => Get.find<AuthRepository>();

  AuthRepository(this._api);
  final ApiProvider _api;

  /// Sends an OTP by SMS. Local testing (no SMS key on the server): the API
  /// returns it in [OtpRequest.otp].
  ///
  /// Login ([isSignup] false) works only for a registered number of [role]:
  /// otherwise the API answers 404 "Account not found" and sends no OTP.
  Future<OtpRequest> sendOtp(String mobile, {required UserRole role, bool isSignup = false}) async {
    final res = await _api.post(ApiEndpoints.sendOtp, body: {'mobile': mobile, 'role': role.apiName, 'mode': _mode(isSignup)}, parser: OtpRequest.fromJson);
    return res.data;
  }

  static String _mode(bool isSignup) => isSignup ? 'signup' : 'login';

  /// Verifies the OTP and returns the token + what to open next.
  Future<AuthSession> verifyOtp({
    required String mobile,
    required String otp,
    required UserRole role,
    String? name,
    bool isSignup = false,
  }) async {
    final res = await _api.post(
      ApiEndpoints.verifyOtp,
      body: {
        'mobile': mobile,
        'otp': otp,
        'role': role.apiName,
        'mode': _mode(isSignup),
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      },
      parser: AuthSession.fromJson,
    );
    return res.data;
  }

  /// Current user + profile status for the saved token.
  Future<AuthSession> me(String token) async {
    final res = await _api.get(ApiEndpoints.me, parser: (json) => AuthSession.fromJson(json, token: token));
    return res.data;
  }

  /// "Earn with SipUp": open the supplier / delivery partner app with the same
  /// account (new token for that role; the role is added if new).
  Future<AuthSession> switchRole(UserRole role) async {
    final res = await _api.post(ApiEndpoints.switchRole, body: {'role': role.apiName}, parser: AuthSession.fromJson);
    return res.data;
  }

  /// JWT is stateless; this is best-effort so logout never blocks.
  Future<void> logout() async {
    try {
      await _api.post<dynamic>(ApiEndpoints.logout);
    } catch (_) {}
  }
}
