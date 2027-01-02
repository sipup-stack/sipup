import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/data/models/delivery_address.dart';
import 'package:sipup_app/data/models/user_role.dart';

/// `POST /auth/send-otp` → data. SMS is not live yet, so the API returns the OTP.
class OtpRequest {
  final String mobile;
  /// Only in local testing (no SMS key on the server).
  final String? otp;
  final int length;
  final int expiresInSeconds;

  /// Seconds until a new OTP can be asked for.
  final int resendInSeconds;

  const OtpRequest({required this.mobile, this.otp, this.length = 6, this.expiresInSeconds = 300, this.resendInSeconds = 30});

  factory OtpRequest.fromJson(dynamic json) {
    final j = Json.map(json);
    return OtpRequest(
      mobile: Json.string(j['mobile']),
      otp: Json.stringOrNull(j['otp']),
      length: Json.integer(j['otpLength'], 6),
      expiresInSeconds: Json.integer(j['expiresInSeconds'], 300),
      resendInSeconds: Json.integer(j['resendInSeconds'], 30),
    );
  }
}

/// Logged-in account (`user` in verify-otp, `/auth/me`, `/users/me`).
class AppUser {
  final String id;
  final String mobile;
  final String name;
  final String email;
  final List<String> roles;
  final List<DeliveryAddress> addresses;

  const AppUser({
    required this.id,
    required this.mobile,
    this.name = '',
    this.email = '',
    this.roles = const [],
    this.addresses = const [],
  });

  factory AppUser.fromJson(dynamic json) {
    final j = Json.map(json);
    return AppUser(
      id: Json.string(j['id']),
      mobile: Json.string(j['mobile']),
      name: Json.string(j['name']),
      email: Json.string(j['email']),
      roles: Json.strings(j['roles']),
      addresses: Json.list(j['addresses'], DeliveryAddress.fromJson),
    );
  }
}

/// What to open after login for Supplier / Delivery Partner.
enum NextStep { home, register, underReview, rejected }

class ProfileStatus {
  final bool registered;
  final String? verificationStatus;
  final NextStep nextStep;
  final String? profileId;

  const ProfileStatus({
    this.registered = true,
    this.verificationStatus,
    this.nextStep = NextStep.home,
    this.profileId,
  });

  factory ProfileStatus.fromJson(dynamic json) {
    final j = Json.map(json);
    return ProfileStatus(
      registered: Json.boolean(j['registered'], true),
      verificationStatus: Json.stringOrNull(j['verificationStatus']),
      nextStep: parseNextStep(j['nextStep']),
      profileId: Json.stringOrNull(j['profileId']),
    );
  }

  static NextStep parseNextStep(dynamic value) {
    switch (value?.toString()) {
      case 'register':
        return NextStep.register;
      case 'under_review':
        return NextStep.underReview;
      case 'rejected':
        return NextStep.rejected;
      default:
        return NextStep.home;
    }
  }
}

/// `POST /auth/verify-otp` → data, and `/auth/me` (no token there).
class AuthSession {
  final String token;
  final UserRole role;
  final bool isNewUser;
  final AppUser user;
  final ProfileStatus profile;

  const AuthSession({
    required this.token,
    required this.role,
    required this.user,
    required this.profile,
    this.isNewUser = false,
  });

  factory AuthSession.fromJson(dynamic json, {String? token}) {
    final j = Json.map(json);
    return AuthSession(
      token: token ?? Json.string(j['token']),
      role: UserRoleInfo.fromApi(Json.string(j['role'])) ?? UserRole.customer,
      isNewUser: Json.boolean(j['isNewUser']),
      user: AppUser.fromJson(j['user']),
      profile: ProfileStatus.fromJson(j['profile']),
    );
  }
}
