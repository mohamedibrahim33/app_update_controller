import 'dart:convert';
import 'package:app_update_controller/app_update_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  UpdateResult check(
    Map<String, Object?> rules, {
    String version = '1.0.0',
    int? build,
    UpdatePolicy policy = const UpdatePolicy(),
  }) => policy.evaluate(
    jsonEncode({'android': rules}),
    platform: UpdatePlatform.android,
    version: version,
    build: build,
  );

  test('platform isolation, legacy blank fields and missing section', () {
    const json =
        '{"ios":{"exact_blocked_version":"","latest_version":"1.0.0"}}';
    const policy = UpdatePolicy();
    expect(
      policy
          .evaluate(json, platform: UpdatePlatform.ios, version: '1.0.0')
          .status,
      UpdateStatus.current,
    );
    expect(
      policy
          .evaluate(json, platform: UpdatePlatform.android, version: '1.0.0')
          .failure,
      UpdateFailure.invalidConfig,
    );
  });
  test('maintenance takes precedence over all versions', () {
    final result = check({
      'maintenance_mode': true,
      'maintenance_message': 'Closed',
      'min_supported_version': 'broken',
    });
    expect(result.status, UpdateStatus.maintenance);
    expect(result.message, 'Closed');
    expect(result.blocksAccess, isTrue);
  });
  test('an invalid display message cannot cancel maintenance', () {
    for (final message in [
      42,
      {'en': 'Closed'},
      ['text'],
      '   ',
      null,
    ]) {
      final result = check({
        'maintenance_mode': true,
        'maintenance_message': message,
      });
      expect(result.status, UpdateStatus.maintenance, reason: '$message');
      expect(result.blocksAccess, isTrue);
      expect(result.message, isNull);
    }
  });
  test('exact recall overrides suggestions and ignores metadata', () {
    final result = check({
      'exact_blocked_version': '1.0.0+2',
      'latest_version': '1.2.0',
    }, version: '1.0.0+1');
    expect(result.status, UpdateStatus.required);
    expect(result.blocksAccess, isTrue);
  });
  test('SemVer precedence, including numeric pre-release segments', () {
    final versions = [
      '1.0.0-alpha',
      '1.0.0-alpha.1',
      '1.0.0-alpha.beta',
      '1.0.0-beta',
      '1.0.0-beta.2',
      '1.0.0-beta.11',
      '1.0.0-rc.1',
      '1.0.0',
      '1.9.0',
      '1.10.0',
    ];
    for (var i = 1; i < versions.length; i++) {
      expect(
        check({
          'min_supported_version': versions[i],
        }, version: versions[i - 1]).status,
        UpdateStatus.required,
      );
      expect(
        check({'latest_version': versions[i - 1]}, version: versions[i]).status,
        UpdateStatus.current,
      );
    }
    expect(check({'latest_version': '1.0.0+9'}).status, UpdateStatus.current);
  });
  test('independent build floors and optional opt-out', () {
    final rules = {'min_supported_build': 10, 'latest_build': 12};
    expect(check(rules, build: 9).status, UpdateStatus.required);
    expect(check(rules, build: 10).status, UpdateStatus.optional);
    expect(check(rules, build: 12).status, UpdateStatus.current);
    expect(
      check(
        rules,
        build: 11,
        policy: const UpdatePolicy(showOptional: false),
      ).status,
      UpdateStatus.current,
    );
    expect(check(rules).failure, UpdateFailure.invalidConfig);
    expect(
      check({...rules, 'min_supported_version': '2.0.0'}).status,
      UpdateStatus.required,
    );
  });
  test('invalid settings are explicit and respect failure policy', () {
    for (final rules in [
      {'latest_version': '1.0'},
      {'latest_version': '1.01.0'},
      {'latest_version': '1.0.0-alpha.03'},
      {'latest_version': '1.0.0+'},
      {'latest_version': 1},
      {'maintenance_mode': 'false'},
      {'min_supported_version': '3.0.0', 'latest_version': '2.0.0'},
      {'min_supported_build': -1},
      {'latest_build': '5'},
      {'min_supported_build': 5, 'latest_build': 4},
    ]) {
      final result = check(
        rules,
        policy: const UpdatePolicy(blockOnFailure: true),
      );
      expect(
        result.failure,
        UpdateFailure.invalidConfig,
        reason: rules.toString(),
      );
      expect(result.blocksAccess, isTrue);
    }
  });
  test('unsafe or missing links cannot override a block', () {
    for (final url in [
      null,
      42,
      'file:///example',
      'http://example.org',
      'https://a@host',
      'https://',
      'https://[',
    ]) {
      final result = check({
        'store_url': url,
        'min_supported_version': '2.0.0',
      });
      expect(result.storeUrl, isNull);
      expect(result.blocksAccess, isTrue);
    }
    expect(
      check({
        'latest_version': '2.0.0',
        'store_url': 'https://example.org/app',
      }).storeUrl?.host,
      'example.org',
    );
  });
}
