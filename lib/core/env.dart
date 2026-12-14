/// Client configuration. Provider credentials belong only in the backend
/// environment and must never be embedded in the Flutter application.
class Env {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://web-production-f7470.up.railway.app',
  );
}
