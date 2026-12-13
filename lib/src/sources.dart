import 'dart:typed_data' show BytesBuilder;
import 'package:flutter/foundation.dart' show FlutterError;
import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'policy.dart';

/// Supplies a JSON document. Callbacks may return cached values or fetch them.
typedef UpdateSource = FutureOr<String> Function();

/// Reads a file declared under the host app's Flutter assets.
UpdateSource assetSource(String path, {AssetBundle? bundle}) =>
    () => (bundle ?? rootBundle).loadString(path);

/// Adapts Firebase Remote Config without requiring Firebase in the package.
///
/// Pass the initialized instance's getString and optionally fetchAndActivate.
UpdateSource remoteConfigSource({
  required String key,
  required String Function(String) getString,
  Future<bool> Function()? fetchAndActivate,
}) => () async {
  await fetchAndActivate?.call();
  return getString(key);
};

/// Reads one HTTPS JSON response without redirects. Limit is 64 KiB.
///
/// A supplied [client] remains owned by the caller. Otherwise each request
/// owns and closes its client, including on timeout.
UpdateSource restSource(
  Uri endpoint, {
  http.Client? client,
  Duration timeout = const Duration(seconds: 5),
}) {
  if (!isSecureEndpoint(endpoint) ||
      endpoint.hasFragment ||
      timeout <= Duration.zero) {
    throw ArgumentError('Provide an HTTPS endpoint and a positive timeout.');
  }
  return () async {
    final transport = client ?? http.Client();
    final abort = Completer<void>();
    final request =
        http.AbortableRequest('GET', endpoint, abortTrigger: abort.future)
          ..followRedirects = false
          ..headers['Accept'] = 'application/json';
    Future<String> read() async {
      final response = await transport.send(request);
      if (response.statusCode != 200) {
        await response.stream.listen(null).cancel();
        throw http.ClientException('Configuration request failed');
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response.stream) {
        if (bytes.length + chunk.length > 65536) throw const FormatException();
        bytes.add(chunk);
      }
      return utf8.decode(bytes.takeBytes());
    }

    try {
      return await read().timeout(timeout);
    } finally {
      abort.complete();
      if (client == null) transport.close();
    }
  };
}

/// Loads rules and evaluates them independently of widget lifecycles.
final class AppUpdateController {
  /// Custom sources should also limit their own underlying work.
  const AppUpdateController({
    required this.source,
    this.policy = const UpdatePolicy(),
    this.timeout = const Duration(seconds: 8),
  });

  /// The document provider, called once per check.
  final UpdateSource source;

  /// Decision and failure settings.
  final UpdatePolicy policy;

  /// Deadline for asynchronous source completion.
  final Duration timeout;

  /// Checks an installed version. Does not navigate or log exceptions.
  Future<UpdateResult> check({
    required UpdatePlatform platform,
    required String version,
    int? build,
  }) async {
    try {
      final document = await Future<String>.sync(source).timeout(timeout);
      return policy.evaluate(
        document,
        platform: platform,
        version: version,
        build: build,
      );
    } on TimeoutException {
      return _failure(UpdateFailure.timeout);
    } on FormatException {
      return _failure(UpdateFailure.invalidConfig);
    } on Exception {
      return _failure(UpdateFailure.source);
    } on FlutterError {
      // Missing bundled assets are reported as FlutterError.
      return _failure(UpdateFailure.source);
    }
  }

  UpdateResult _failure(UpdateFailure reason) =>
      UpdateResult.unavailable(reason, blockOnFailure: policy.blockOnFailure);
}
