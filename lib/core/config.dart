import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Runtime configuration sourced from `--dart-define` flags (never hardcoded secrets).
class AppConfig {
  AppConfig._();

  /// Passed at build/run time via `--dart-define=API_BASE_URL=https://...`
  static const String envApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Passed at build/run time via `--dart-define=GOOGLE_MAPS_API_KEY=...`
  static const String googleMapsApiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');

  static String defaultServerUrl() {
    if (envApiBaseUrl.trim().isNotEmpty) {
      return envApiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }
}
