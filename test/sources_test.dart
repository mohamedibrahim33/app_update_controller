import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:app_update_controller/app_update_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Bundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(utf8.encode('{"ios":{"maintenance_mode":true}}'));
}

void main() {
  final uri = Uri.parse('https://example.org/config');
  Future<UpdateResult> check(UpdateSource source, {bool strict = false}) =>
      AppUpdateController(
        source: source,
        policy: UpdatePolicy(blockOnFailure: strict),
        timeout: const Duration(milliseconds: 100),
      ).check(platform: UpdatePlatform.ios, version: '1.0.0');

  test('bundled JSON and custom callbacks', () async {
    expect(
      (await check(assetSource('rules', bundle: _Bundle()))).status,
      UpdateStatus.maintenance,
    );
    expect((await check(() => '{"ios":{}}')).status, UpdateStatus.current);
  });
  test('remote config reads activated or cached value', () async {
    var activated = false;
    final result = await check(
      remoteConfigSource(
        key: 'rules',
        fetchAndActivate: () async {
          activated = true;
          return false;
        },
        getString: (key) {
          expect(key, 'rules');
          expect(activated, isTrue);
          return '{"ios":{"latest_version":"1.1.0"}}';
        },
      ),
    );
    expect(result.status, UpdateStatus.optional);
  });
  test('network failure and timeout permit configurable recovery', () async {
    String offline() => throw const SocketException('offline');
    expect((await check(offline)).blocksAccess, isFalse);
    expect((await check(offline, strict: true)).blocksAccess, isTrue);
    expect((await check(offline)).failure, UpdateFailure.source);
    expect(
      (await check(() => Completer<String>().future)).failure,
      UpdateFailure.timeout,
    );
    expect((await check(() => '[]')).failure, UpdateFailure.invalidConfig);
  });
  test('REST uses GET, UTF-8 and no redirects', () async {
    final source = restSource(
      uri,
      client: MockClient((req) async {
        expect(req.url, uri);
        expect(req.method, 'GET');
        expect(req.followRedirects, isFalse);
        return http.Response.bytes(
          utf8.encode(
            '{"ios":{"maintenance_mode":true,"maintenance_message":"صيانة"}}',
          ),
          200,
        );
      }),
    );
    expect((await check(source)).message, 'صيانة');
  });
  test(
    'REST rejects unsafe endpoints, HTTP errors and oversized input',
    () async {
      for (final endpoint in [
        'http://example.org',
        'https://name@example.org',
        '/path',
      ]) {
        expect(() => restSource(Uri.parse(endpoint)), throwsArgumentError);
      }
      for (final status in [302, 404, 503]) {
        expect(
          (await check(
            restSource(
              uri,
              client: MockClient((_) async => http.Response('{}', status)),
            ),
          )).failure,
          UpdateFailure.source,
        );
      }
      expect(
        (await check(
          restSource(
            uri,
            client: MockClient(
              (_) async => http.Response(' ' * 65536 + '{"ios":{}}', 200),
            ),
          ),
        )).failure,
        UpdateFailure.invalidConfig,
      );
    },
  );
  test('REST timeouts do not close an injected client', () async {
    var calls = 0;
    final client = MockClient((_) async {
      if (++calls == 1) return Completer<http.Response>().future;
      return http.Response('{"ios":{}}', 200);
    });
    addTearDown(client.close);
    final source = restSource(
      uri,
      client: client,
      timeout: const Duration(milliseconds: 20),
    );
    expect((await check(source)).failure, UpdateFailure.timeout);
    expect((await check(source)).status, UpdateStatus.current);
    expect(calls, 2);
  });
  test('refresh failures never silently reuse cached policy', () async {
    final source = remoteConfigSource(
      key: 'policy',
      getString: (_) => fail('unexpected read'),
      fetchAndActivate: () async => throw const SocketException('offline'),
    );
    expect((await check(source, strict: true)).failure, UpdateFailure.source);
  });
}
