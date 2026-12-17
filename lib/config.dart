/// Backend base URL, fixed at build time:
///
///   flutter run --dart-define=API_BASE_URL=https://vehicle-tracker-8f9z.vercel.app
///   flutter build apk --release --dart-define=API_BASE_URL=https://vehicle-tracker-8f9z.vercel.app
///
/// Never hardcoded and never localhost. An empty value stops the app at start
/// (see [isApiConfigured] in main.dart).
const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

bool get isApiConfigured => apiBaseUrl.trim().isNotEmpty;

/// [apiBaseUrl] without a trailing slash.
String get apiRoot {
  final url = apiBaseUrl.trim();
  if (url.isEmpty) {
    throw StateError('API_BASE_URL is not set. Build with --dart-define=API_BASE_URL=https://...');
  }
  return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}

/// Health check timeout for the startup gate.
const Duration kHealthTimeout = Duration(seconds: 5);

/// Timeout for every other API call.
const Duration kApiTimeout = Duration(seconds: 20);

/// How often the live map polls the vehicle's location.
const Duration kLivePollInterval = Duration(seconds: 10);
