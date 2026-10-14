/// Where the app finds the PassPoint backend.
///
/// The live backend on Vercel is used by default. To point a build somewhere
/// else (for example the backend running on your computer), pass:
///   flutter run --dart-define=API_BASE_URL=http://192.168.0.10:4000
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://passpoint-backend.vercel.app',
  );

  /// How long to wait for an answer. Generous, because the database sleeps
  /// when unused and takes a few seconds to wake.
  static const Duration timeout = Duration(seconds: 30);
}
