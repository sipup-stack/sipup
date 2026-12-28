import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Single place for everything the app keeps on the device.
///
/// * Auth token → [FlutterSecureStorage] (Keychain / Android Keystore).
/// * User id, role, mobile, recent searches, preferences → SharedPreferences.
///
/// Call [init] once in `main()` before `runApp`. The token is cached in memory
/// so the API interceptor can read it synchronously.
class LocalStorageService extends GetxService {
  static LocalStorageService get to => Get.find<LocalStorageService>();

  LocalStorageService({FlutterSecureStorage? secureStorage})
      : _secure = secureStorage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secure;
  late SharedPreferences _prefs;

  // ---- Keys ----
  static const _kToken = 'auth_token';
  static const _kUserId = 'user_id';
  static const _kRole = 'user_role';
  static const _kMobile = 'user_mobile';
  static const _kName = 'user_name';
  static const _kRecentSearches = 'recent_searches';
  static const _kPreferences = 'user_preferences';
  static const _kSelectedAddressId = 'selected_address_id';
  static const _kBrowsePincode = 'browse_pincode';

  static const int maxRecentSearches = 8;

  String? _token;

  Future<LocalStorageService> init() async {
    _prefs = await SharedPreferences.getInstance();
    try {
      _token = await _secure.read(key: _kToken);
    } catch (_) {
      // Keystore can fail after an app reinstall – start logged out.
      _token = null;
      try {
        await _secure.deleteAll();
      } catch (_) {}
    }
    return this;
  }

  // ---------------------------------------------------------------------------
  // Session
  // ---------------------------------------------------------------------------

  String? get token => _token;
  String? get userId => _prefs.getString(_kUserId);
  String? get role => _prefs.getString(_kRole);
  String? get mobile => _prefs.getString(_kMobile);
  String? get name => _prefs.getString(_kName);
  bool get hasSession => (_token?.isNotEmpty ?? false) && role != null;

  Future<void> saveSession({
    required String token,
    required String userId,
    required String role,
    required String mobile,
    String? name,
  }) async {
    _token = token;
    await _secure.write(key: _kToken, value: token);
    await Future.wait([
      _prefs.setString(_kUserId, userId),
      _prefs.setString(_kRole, role),
      _prefs.setString(_kMobile, mobile),
      if (name != null) _prefs.setString(_kName, name),
    ]);
  }

  Future<void> saveName(String name) => _prefs.setString(_kName, name);

  String? get selectedAddressId => _prefs.getString(_kSelectedAddressId);
  Future<void> saveSelectedAddressId(String? id) => id == null
      ? _prefs.remove(_kSelectedAddressId)
      : _prefs.setString(_kSelectedAddressId, id);

  /// Pincode typed on Home when no saved address is used (kept after logout).
  String get browsePincode => _prefs.getString(_kBrowsePincode) ?? '';
  Future<void> saveBrowsePincode(String pincode) => _prefs.setString(_kBrowsePincode, pincode);

  /// Logout: removes token and user data. Preferences (e.g. language) stay.
  Future<void> clearSession() async {
    _token = null;
    await _secure.delete(key: _kToken);
    await Future.wait([
      _prefs.remove(_kUserId),
      _prefs.remove(_kRole),
      _prefs.remove(_kMobile),
      _prefs.remove(_kName),
      _prefs.remove(_kSelectedAddressId),
      _prefs.remove(_kRecentSearches),
    ]);
  }

  // ---------------------------------------------------------------------------
  // Recent searches (catalog)
  // ---------------------------------------------------------------------------

  List<String> get recentSearches => _prefs.getStringList(_kRecentSearches) ?? const [];

  Future<void> addRecentSearch(String query) async {
    final text = query.trim();
    if (text.length < 2) return;
    final list = [
      text,
      ...recentSearches.where((q) => q.toLowerCase() != text.toLowerCase()),
    ].take(maxRecentSearches).toList();
    await _prefs.setStringList(_kRecentSearches, list);
  }

  Future<void> clearRecentSearches() => _prefs.remove(_kRecentSearches);

  // ---------------------------------------------------------------------------
  // Preferences (small key → value map, JSON encoded)
  // ---------------------------------------------------------------------------

  Map<String, dynamic> get preferences {
    final raw = _prefs.getString(_kPreferences);
    if (raw == null) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  T? preference<T>(String key) {
    final value = preferences[key];
    return value is T ? value : null;
  }

  Future<void> setPreference(String key, Object? value) {
    final map = preferences;
    value == null ? map.remove(key) : map[key] = value;
    return _prefs.setString(_kPreferences, jsonEncode(map));
  }
}
