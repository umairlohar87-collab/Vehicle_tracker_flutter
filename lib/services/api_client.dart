import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';

/// The backend answered with an error status.
class ApiException implements Exception {
  final int status;

  /// Machine-readable code from the body's `error` field, e.g.
  /// INVALID_CREDENTIALS, PENDING_APPROVAL, PLATE_EXISTS.
  final String code;
  final String message;

  const ApiException(this.status, this.code, this.message);

  @override
  String toString() => message;
}

/// The backend could not be reached (no network, DNS, timeout, 502/503/504).
class BackendUnreachableException implements Exception {
  final Object? cause;
  const BackendUnreachableException([this.cause]);

  @override
  String toString() => 'Service unavailable — start backend and retry';
}

/// HTTP transport for the Vehicle Tracker backend.
///
/// - Sends `Authorization: Bearer <token>` once [token] is set.
/// - A 401 on an authenticated call fires [onUnauthorized] (central logout).
/// - Any network failure fires [onUnreachable] (hard backend gate).
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  final http.Client _http = http.Client();

  String? token;
  void Function()? onUnauthorized;
  void Function()? onUnreachable;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$apiRoot$path').replace(queryParameters: query);

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  /// GET /api/health with the short startup timeout. Never throws.
  Future<bool> health() async {
    try {
      final res = await _http.get(_uri('/api/health')).timeout(kHealthTimeout);
      if (res.statusCode != 200) return false;
      final body = jsonDecode(res.body);
      return body is Map && body['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send(() => _http.get(_uri(path, query), headers: _headers));

  Future<dynamic> post(String path, [Object? body]) =>
      _send(() => _http.post(_uri(path), headers: _headers, body: jsonEncode(body ?? const {})));

  Future<dynamic> patch(String path, Object body) =>
      _send(() => _http.patch(_uri(path), headers: _headers, body: jsonEncode(body)));

  Future<dynamic> delete(String path) => _send(() => _http.delete(_uri(path), headers: _headers));

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final hadToken = token != null;
    http.Response res;
    try {
      res = await request().timeout(kApiTimeout);
    } on SocketException catch (e) {
      throw _unreachable(e);
    } on TimeoutException catch (e) {
      throw _unreachable(e);
    } on http.ClientException catch (e) {
      throw _unreachable(e);
    } on HandshakeException catch (e) {
      throw _unreachable(e);
    }

    // A proxy in front of a stopped backend answers with these.
    if (res.statusCode == 502 || res.statusCode == 503 || res.statusCode == 504) {
      throw _unreachable('HTTP ${res.statusCode}');
    }

    dynamic body;
    if (res.body.isNotEmpty) {
      try {
        body = jsonDecode(res.body);
      } on FormatException {
        body = null;
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return body;

    final map = body is Map ? body : const {};
    final code = (map['error'] ?? 'HTTP_${res.statusCode}').toString();
    final message = (map['message'] ?? _defaultMessage(res.statusCode)).toString();

    if (res.statusCode == 401 && hadToken) onUnauthorized?.call();
    throw ApiException(res.statusCode, code, message);
  }

  BackendUnreachableException _unreachable(Object cause) {
    onUnreachable?.call();
    return BackendUnreachableException(cause);
  }

  static String _defaultMessage(int status) => switch (status) {
        400 => 'Some fields need attention.',
        401 => 'Please log in again.',
        403 => 'You are not allowed to do this.',
        404 => 'Not found.',
        409 => 'This already exists.',
        _ => 'Something went wrong. Please try again.',
      };
}

/// A user-facing message for any error thrown by the API layer.
String apiErrorMessage(Object e) => switch (e) {
      ApiException() => e.message,
      BackendUnreachableException() => e.toString(),
      _ => 'Something went wrong. Please try again.',
    };
