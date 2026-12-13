import 'dart:convert';

import 'package:pub_semver/pub_semver.dart';

/// Selects one section of the configuration.
enum UpdatePlatform {
  /// Google Play or another Android distribution.
  android,

  /// Apple's mobile platform.
  ios,
}

/// The action to present to the user.
enum UpdateStatus {
  /// No prompt is needed.
  current,

  /// The user may defer this release.
  optional,

  /// The installed release is no longer supported.
  required,

  /// The service is temporarily unavailable.
  maintenance,

  /// A reliable decision could not be made.
  unavailable,
}

/// Sanitized reasons for an unsuccessful check.
enum UpdateFailure {
  /// The selected platform or a field was missing or malformed.
  invalidConfig,

  /// The source did not finish before the deadline.
  timeout,

  /// The source could not supply data.
  source,
}

/// An immutable decision. Inspect [blocksAccess] before entering the app.
final class UpdateResult {
  const UpdateResult._(
    this.status, {
    this.storeUrl,
    this.message,
    this.failure,
    bool blockOnFailure = false,
  }) : blocksAccess =
           status == UpdateStatus.required ||
           status == UpdateStatus.maintenance ||
           (status == UpdateStatus.unavailable && blockOnFailure);

  /// Builds a failure without exposing URLs, payloads or exception details.
  const UpdateResult.unavailable(
    UpdateFailure reason, {
    bool blockOnFailure = false,
  }) : this._(
         UpdateStatus.unavailable,
         failure: reason,
         blockOnFailure: blockOnFailure,
       );

  /// Which UI, if any, the host should show.
  final UpdateStatus status;

  /// Whether the user must resolve the condition before continuing.
  final bool blocksAccess;

  /// Optional HTTPS destination. Validate its host and app ID before launching.
  final Uri? storeUrl;

  /// Optional plain text from the maintenance rule.
  final String? message;

  /// Populated only when the check was unavailable.
  final UpdateFailure? failure;
}

/// Rules shared across checks. Build thresholds are independent of SemVer.
final class UpdatePolicy {
  /// By default a failed check permits entry and optional updates are shown.
  const UpdatePolicy({this.blockOnFailure = false, this.showOptional = true});

  /// Require retry on configuration, network or timeout failures.
  final bool blockOnFailure;

  /// Allow nonblocking update suggestions.
  final bool showOptional;

  /// Evaluates one platform without I/O. Invalid input produces a failure.
  ///
  /// [build] must be a monotonically increasing nonnegative integer when
  /// build rules are configured. SemVer metadata never supplies this value.
  UpdateResult evaluate(
    String json, {
    required UpdatePlatform platform,
    required String version,
    int? build,
  }) {
    try {
      final root = jsonDecode(json);
      if (root is! Map<String, dynamic>) throw const FormatException();
      final rules = root[platform.name];
      if (rules is! Map<String, dynamic>) throw const FormatException();
      final maintenance = rules['maintenance_mode'] ?? false;
      if (maintenance is! bool) throw const FormatException();
      if (maintenance) {
        // Presentation errors must not turn a known block into a failed check.
        final message = rules['maintenance_message'];
        return UpdateResult._(
          UpdateStatus.maintenance,
          message: message is String ? _text(message) : null,
        );
      }
      final installed = _version(version);
      final minimum = _optionalVersion(rules['min_supported_version']);
      final latest = _optionalVersion(rules['latest_version']);
      final blocked = _optionalVersion(rules['exact_blocked_version']);
      final floor = _build(rules['min_supported_build']);
      final newest = _build(rules['latest_build']);
      if ((minimum != null && latest != null && minimum > latest) ||
          (floor != null && newest != null && floor > newest) ||
          (build != null && build < 0)) {
        throw const FormatException();
      }
      final force =
          installed == blocked ||
          (minimum != null && installed < minimum) ||
          (floor != null && build != null && build < floor);
      if (!force && build == null && (floor != null || newest != null)) {
        throw const FormatException();
      }
      final suggest =
          showOptional &&
          ((latest != null && installed < latest) ||
              (newest != null && build != null && build < newest));
      if (!force && !suggest) return const UpdateResult._(UpdateStatus.current);
      // An invalid destination must never weaken an enforced update.
      final raw = rules['store_url'];
      final uri = raw is String ? Uri.tryParse(raw) : null;
      return UpdateResult._(
        force ? UpdateStatus.required : UpdateStatus.optional,
        storeUrl: uri != null && isSecureEndpoint(uri) ? uri : null,
      );
    } on FormatException {
      return UpdateResult.unavailable(
        UpdateFailure.invalidConfig,
        blockOnFailure: blockOnFailure,
      );
    }
  }
}

String? _text(Object? value) {
  if (value == null) return null;
  if (value is! String) throw const FormatException();
  return value.trim().isEmpty ? null : value.trim();
}

int? _build(Object? value) {
  if (value == null || (value is int && value >= 0)) return value as int?;
  throw const FormatException();
}

Version? _optionalVersion(Object? value) {
  final text = _text(value);
  return text == null ? null : _version(text);
}

Version _version(String input) {
  if (input.length > 256) throw const FormatException();
  final parsed = Version.parse(input);
  final core = input.split('+').first;
  final parts = core.split('-').first.split('.');
  final identifiers = [
    ...parts,
    if (parsed.isPreRelease)
      ...core.substring(core.indexOf('-') + 1).split('.'),
  ];
  for (final part in identifiers) {
    if (RegExp(r'^\d+$').hasMatch(part) &&
        ((part.length > 1 && part.startsWith('0')) ||
            int.tryParse(part) == null)) {
      throw const FormatException();
    }
  }
  // pub_semver orders build metadata, whereas SemVer 2.0 ignores it.
  return parsed.build.isEmpty ? parsed : Version.parse(core);
}

/// Requires HTTPS without embedded credentials.
bool isSecureEndpoint(Uri uri) =>
    uri.scheme == 'https' && uri.host.isNotEmpty && uri.userInfo.isEmpty;
