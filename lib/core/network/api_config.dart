/// Server address. Override at run time without touching code:
///
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.5:5000
///
/// Defaults: Android emulator reaches the laptop on 10.0.2.2,
/// iOS simulator on localhost. A real phone needs the laptop's Wi-Fi IP.
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  static String get apiUrl => '$baseUrl/api';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 60); // uploads

  /// Uploaded files come back as "/uploads/x.jpg" – make them loadable.
  ///
  /// The API builds absolute links from its own BASE_URL ("http://localhost:5000/
  /// uploads/x.jpg"). A phone / emulator can't open "localhost", so any link
  /// that points to /uploads/ is re-based on [baseUrl], the address the app
  /// already uses to reach the API.
  static String fileUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    final at = path.indexOf('/uploads/');
    if (at != -1) return '$baseUrl${path.substring(at)}';
    if (path.startsWith('http')) return path;
    return '$baseUrl${path.startsWith('/') ? '' : '/'}$path';
  }
}
