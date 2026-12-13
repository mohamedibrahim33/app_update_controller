# App Update Controller

[![Verify package](https://github.com/mohamedibrahim33/app_update_controller/actions/workflows/verify.yml/badge.svg?branch=main)](https://github.com/mohamedibrahim33/app_update_controller/actions/workflows/verify.yml)

Decide whether an Android or iOS installation can continue, should see an update suggestion, must upgrade, or is temporarily under maintenance. Use a single JSON document across devices, even when Android and iOS ship on different schedules.

The package provides a decision engine and an optional Material dialog. Your application supplies the installed version, navigation, trusted store destination and any state management. No account, Firebase SDK or store scraping is required.

## Installation

Use Flutter 3.35.7 or later with Dart 3.9.2 or later. To install the hosted package from [pub.dev](https://pub.dev/packages/app_update_controller), run this in your Flutter application.

```sh
flutter pub add app_update_controller
```

To use the same library code directly from GitHub, add this dependency to your app's `pubspec.yaml` and run `flutter pub get`. The revision pins the maintenance fix and works independently of the hosted package.

```yaml
dependencies:
  app_update_controller:
    git:
      url: https://github.com/mohamedibrahim33/app_update_controller.git
      ref: 622223e6d89b93dd525c2c22c39a19e4818c5293
```

[API reference for 1.0.0](https://pub.dev/documentation/app_update_controller/1.0.0/) · [Release notes](https://github.com/mohamedibrahim33/app_update_controller/releases/tag/v1.0.0)

## Quick start

```dart
import 'package:app_update_controller/app_update_controller.dart';

Future<UpdateResult> checkInstalledApp() {
  final controller = AppUpdateController(
    source: () => '{"android":{"min_supported_version":"1.2.0","latest_version":"1.4.0"}}',
  );
  return controller.check(
    platform: UpdatePlatform.android,
    version: '1.3.0',
    build: 42,
  );
}
```

This returns `UpdateStatus.optional`. Change the installed version to `1.1.0` for a required update. In a real app, read the version from your build system or `PackageInfo.fromPlatform()` as in the [example](example/lib/main.dart). Map only supported platforms to `UpdatePlatform`.

## Configuration

```json
{
  "android": {
    "maintenance_mode": false,
    "min_supported_version": "1.2.0",
    "exact_blocked_version": "1.3.1",
    "latest_version": "1.4.0",
    "min_supported_build": 30,
    "latest_build": 44,
    "store_url": "https://play.google.com/store/apps/details?id=com.example.app"
  },
  "ios": {
    "maintenance_mode": true,
    "maintenance_message": "Scheduled maintenance ends at 14:00 UTC."
  }
}
```

Rules are evaluated for the selected platform only. An empty object means no restrictions. Missing platforms and invalid rule types produce `unavailable`. When `maintenance_mode` is true, a missing, blank or non-string message uses the localized fallback and keeps access blocked. Unknown fields, including legacy `meta`, are ignored.

| Order | Condition | Status | Blocks access |
| --- | --- | --- | --- |
| 1 | Maintenance enabled | `maintenance` | Yes |
| 2 | Exact recall, version below minimum or build below minimum | `required` | Yes |
| 3 | Below latest version or build and suggestions enabled | `optional` | No |
| 4 | No rule matched | `current` | No |
| Error | Invalid input, failed load or timeout | `unavailable` | Only with `blockOnFailure: true` |

Use three-component [SemVer](https://semver.org/) values. Prereleases sort before stable releases. Build metadata after `+` is ignored even for exact recalls. Legacy blank version fields disable their rule. Version strings are bounded to 256 characters and numeric identifiers must fit Dart integers.

Build thresholds apply independently across versions and require nonnegative, monotonically increasing integers. Omit them if your iOS builds use dotted numbers or reset on each release. A missing build cannot cancel a known version block. A configured latest threshold must be at least its corresponding minimum.

## Sources and failure handling

```dart
final local = assetSource('assets/json/update_info.json');
final remote = restSource(Uri.https('config.example.org', '/mobile.json'));
final controller = AppUpdateController(
  source: remote,
  policy: const UpdatePolicy(blockOnFailure: true, showOptional: false),
  timeout: const Duration(seconds: 8),
);
```

- **Assets** require a path listed under `flutter.assets` in the host pubspec. Bundled rules only change with a new build.
- **REST** accepts a direct HTTPS GET returning HTTP 200 and at most 64 KiB of UTF-8 JSON. Redirects are disabled. The default request timeout is five seconds. Supply an `http.Client` for custom transport and close it yourself. Add the Android internet permission to your release manifest.
- **Custom sources** return a string or a future of a string. The controller deadline limits waiting. A custom callback must manage cancellation and caching. Keep documents small because parsing runs synchronously.
- **Offline** checks return a sanitized `failure` of `source`, `timeout` or `invalidConfig`. The default permits entry on failure. Strict mode needs a visible retry path. Never treat a client-side update check as authorization.

### Optional Firebase adapter

Initialize [Firebase Remote Config](https://firebase.google.com/docs/remote-config/flutter/get-started) in your app and set a JSON string parameter named `mobile_policy`. With an initialized `remoteConfig` instance, pass both callbacks.

```dart
final source = remoteConfigSource(
  key: 'mobile_policy',
  getString: remoteConfig.getString,
  fetchAndActivate: remoteConfig.fetchAndActivate,
);
```

Omit `fetchAndActivate` to read the last activated value or a configured default. An exception during refresh becomes a failed check. Decide in your app whether cached rules are fresh enough for offline use.

## UI and callbacks

Use this from a gate screen while protected content is still hidden. Import Flutter Material and the package entry point.

```dart
Future<void> presentDecision(
  BuildContext context,
  UpdateResult result, {
  required Future<void> Function() openTrustedStore,
  required VoidCallback retry,
  required VoidCallback enter,
}) async {
  final action = await showUpdateDialog(context, result, canUpdate: true);
  if (!context.mounted) return;
  if (action == UpdateAction.retry) return retry();
  if (action == UpdateAction.update) await openTrustedStore();
  if (context.mounted && !result.blocksAccess) enter();
}
```

Keep a retry control on the gate screen. Recheck on resume after visiting the store. Use a fixed app-specific link or match the exact destination against a local allowlist. An unsafe or missing `store_url` becomes null. Set `canUpdate: false` when no destination is available. A blocking prompt still offers retry.

Pass translated `UpdateStrings` to `showUpdateDialog`. A supplied maintenance message takes precedence over the local fallback. To build a custom screen, render `result.status` and `result.message` directly and use `result.blocksAccess` for navigation. `UpdatePolicy.evaluate` also works synchronously without a controller.

## Example

Run `cd example`, `flutter pub get` and `flutter run` from a repository checkout. Switch between Android and iOS, change the language, try an offline error with strict mode on and off, and inspect the result card. Remote Config is simulated. Pass `--dart-define=CONFIG_URL=https://your-host.example/policy.json` for live REST and `--dart-define=STORE_URL=...` for an official store link. The example is a playground and deliberately keeps the controls accessible.

<img src="screenshots/playground.png" width="280" alt="iOS playground with update scenarios, platform selector and strict mode">

## Choosing a package

| Need | Starting point |
| --- | --- |
| Check store listings or appcasts and show an alert or card | [upgrader](https://pub.dev/packages/upgrader) |
| Compare a store version or use the Relva service | [new_version_plus](https://pub.dev/packages/new_version_plus) |
| Use Google Play's native immediate or flexible update flow | [in_app_update](https://pub.dev/packages/in_app_update) |
| Apply your own platform rules, recalls, build thresholds and downtime | App Update Controller |

## Migration and contributions

The original demo had two static `AppUpdateController.checkUpdate` methods in separate files. Import `package:app_update_controller/app_update_controller.dart`, choose a source, await `check` and move `onNext` into the host's admission branch. Existing JSON keys are retained. Replace partial versions such as `1.2` with `1.2.0`.

See [contribution guidelines](https://github.com/mohamedibrahim33/app_update_controller/blob/main/CONTRIBUTING.md) for checks and [security guidance](https://github.com/mohamedibrahim33/app_update_controller/blob/main/SECURITY.md) for private reports. Licensed under [MIT](LICENSE).
