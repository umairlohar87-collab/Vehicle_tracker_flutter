// Backend health gate, exercised over real sockets.
//
// Run with the URL the fake backend below listens on:
//   flutter test test/health_gate_test.dart --dart-define=API_BASE_URL=http://127.0.0.1:18080
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_tracker_flutter/config.dart';
import 'package:vehicle_tracker_flutter/providers/auth_provider.dart';
import 'package:vehicle_tracker_flutter/services/api_client.dart';

const _port = 18080;

/// A stand-in backend whose /api/health answers [status].
Future<HttpServer> _backend({int status = 200}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, _port);
  server.listen((req) {
    req.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode({'ok': status == 200}))
      ..close();
  });
  return server;
}

void main() {
  // AuthProvider resets the navigator through a GlobalKey, which needs a
  // widgets binding even outside a widget test. The test binding also stubs
  // every HTTP call with a 400; these tests need real sockets, so drop it.
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  final configured = apiBaseUrl == 'http://127.0.0.1:$_port';
  final skip = configured ? null : 'needs --dart-define=API_BASE_URL=http://127.0.0.1:$_port';

  group('ApiClient.health', () {
    test('true when the backend answers {ok: true}', () async {
      final server = await _backend();
      addTearDown(() => server.close(force: true));
      expect(await ApiClient.instance.health(), isTrue);
    }, skip: skip);

    test('false when nothing is listening (backend down)', () async {
      expect(await ApiClient.instance.health(), isFalse);
    }, skip: skip);

    test('false when the backend answers 500', () async {
      final server = await _backend(status: 500);
      addTearDown(() => server.close(force: true));
      expect(await ApiClient.instance.health(), isFalse);
    }, skip: skip);
  });

  group('AuthProvider gate', () {
    test('backend down at startup -> serviceUnavailable', () async {
      final auth = AuthProvider();
      await auth.bootstrap();
      expect(auth.status, AuthStatus.serviceUnavailable);
    }, skip: skip);

    test('backend dropping mid-session sends a signed-in user to the gate', () async {
      final auth = AuthProvider()..status = AuthStatus.signedIn;
      ApiClient.instance.onUnreachable?.call();
      expect(auth.status, AuthStatus.serviceUnavailable);
    }, skip: skip);

    test('an API call with the backend down raises BackendUnreachableException', () async {
      final auth = AuthProvider()..status = AuthStatus.signedIn;
      await expectLater(
        ApiClient.instance.get('/api/vehicles'),
        throwsA(isA<BackendUnreachableException>()),
      );
      expect(auth.status, AuthStatus.serviceUnavailable);
    }, skip: skip);
  });
}
