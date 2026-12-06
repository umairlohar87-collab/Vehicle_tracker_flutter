import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:http/http.dart' as http;

import '../core/config.dart';

/// Structured exception thrown for failed HTTP calls against the Next.js API.
class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? code;
  final Map<String, List<String>> fieldErrors;

  const ApiException({
    required this.statusCode,
    required this.message,
    this.code,
    this.fieldErrors = const {},
  });

  String? firstFieldError(String field) {
    final errors = fieldErrors[field];
    return (errors != null && errors.isNotEmpty) ? errors.first : null;
  }

  @override
  String toString() => message;
}

/// HTTP client mirroring `VehicleTrackerApp/src/lib/api.ts`.
class ApiClient {
  final http.Client _client;
  String _serverUrl;
  String? _token;
  VoidCallback? onUnauthorized;

  ApiClient({http.Client? client, String? serverUrl})
      : _client = client ?? http.Client(),
        _serverUrl = serverUrl ?? AppConfig.defaultServerUrl();

  String get serverUrl => _serverUrl;

  void setServerUrl(String url) {
    final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
    _serverUrl = trimmed.isEmpty ? AppConfig.defaultServerUrl() : trimmed;
  }

  void setToken(String? token) {
    _token = token;
  }

  String? get token => _token;

  Future<Map<String, dynamic>> get(
    String path, {
    Duration timeout = const Duration(seconds: 20),
    bool auth = true,
  }) {
    return _request('GET', path, timeout: timeout, auth: auth);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Object? body,
    Duration timeout = const Duration(seconds: 20),
    bool auth = true,
  }) {
    return _request('POST', path, body: body ?? const <String, dynamic>{}, timeout: timeout, auth: auth);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    required Object body,
    Duration timeout = const Duration(seconds: 20),
    bool auth = true,
  }) {
    return _request('PATCH', path, body: body, timeout: timeout, auth: auth);
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    Duration timeout = const Duration(seconds: 20),
    bool auth = true,
  }) {
    return _request('DELETE', path, timeout: timeout, auth: auth);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Object? body,
    required Duration timeout,
    required bool auth,
  }) async {
    final uri = Uri.parse('$_serverUrl$path');
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (auth && _token != null && _token!.isNotEmpty)
        'Authorization': 'Bearer $_token',
    };

    late http.Response res;
    try {
      final encoded = body == null ? null : jsonEncode(body);
      switch (method) {
        case 'GET':
          res = await _client.get(uri, headers: headers).timeout(timeout);
        case 'POST':
          res = await _client.post(uri, headers: headers, body: encoded).timeout(timeout);
        case 'PATCH':
          res = await _client.patch(uri, headers: headers, body: encoded).timeout(timeout);
        case 'DELETE':
          res = await _client.delete(uri, headers: headers).timeout(timeout);
        default:
          throw ArgumentError('Unsupported HTTP method: $method');
      }
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        code: 'timeout',
        message: 'The server took too long to answer.',
      );
    } catch (_) {
      throw ApiException(
        statusCode: 0,
        code: 'network',
        message: "Can't reach the server at $_serverUrl. Check your connection.",
      );
    }

    Map<String, dynamic> data = <String, dynamic>{};
    if (res.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
      } catch (_) {
        // Non-JSON response body falls back to empty map.
      }
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (res.statusCode == 401 && auth && _token != null) {
        onUnauthorized?.call();
      }
      final rawFieldErrors = data['fieldErrors'];
      final fieldErrors = <String, List<String>>{};
      if (rawFieldErrors is Map) {
        for (final entry in rawFieldErrors.entries) {
          final key = entry.key.toString();
          if (entry.value is List) {
            final list = (entry.value as List).map((e) => e.toString()).toList();
            if (list.isNotEmpty) fieldErrors[key] = list;
          }
        }
      }

      String? firstField;
      for (final msgs in fieldErrors.values) {
        if (msgs.isNotEmpty) {
          firstField = msgs.first;
          break;
        }
      }

      final message = (data['message'] is String && (data['message'] as String).isNotEmpty)
          ? data['message'] as String
          : firstField ??
              ((data['error'] is String && (data['error'] as String).isNotEmpty)
                  ? data['error'] as String
                  : 'Request failed (${res.statusCode})');

      throw ApiException(
        statusCode: res.statusCode,
        message: message,
        code: data['error'] as String?,
        fieldErrors: fieldErrors,
      );
    }

    return data;
  }
}
