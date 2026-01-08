import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateController {
  //EndPoints url
  static const String flutterConfig = 'baseUrl/api/flutter/config';

  /// Check for updates and handle navigation.
  /// [onNext] is called if no blocking update/maintenance is found.
  static Future<void> checkUpdate(
    BuildContext context, {
    required VoidCallback onNext,
  }) async {
    try {
      // 1. Fetch config from API
      final dio = Dio();
      final response = await dio.get(flutterConfig);

      if (response.statusCode != 200) {
        onNext();
        return;
      }
      // print(response.data);

      final config = response.data;
      // final jsonString = await rootBundle.loadString(_configPath);
      // final config = jsonDecode(jsonString);

      // 2. Get platform specific config
      final platformConfig = Platform.isAndroid
          ? config['android']
          : config['ios'];
      if (platformConfig == null) {
        onNext();
        return;
      }

      // 3. Check Maintenance Mode
      if (platformConfig['maintenance_mode'] == true) {
        if (context.mounted) {
          _showMaintenanceDialog(
            context,
            platformConfig['maintenance_message'],
          );
        }
        return;
      }

      // 4. Get Current App Version
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      final minSupportedVersion =
          platformConfig['min_supported_version'] as String?;
      final exactBlockedVersion =
          platformConfig['exact_blocked_version'] as String?;
      final latestVersion = platformConfig['latest_version'] as String?;
      final storeUrl = platformConfig['store_url'] as String?;

      // 5. Check exact blocked
      if (exactBlockedVersion != null &&
          exactBlockedVersion.isNotEmpty &&
          currentVersion == exactBlockedVersion) {
        if (context.mounted) {
          _showUpdateDialog(
            context,
            forceUpdate: true,
            storeUrl: storeUrl,
            message: "Version $currentVersion is not supported. Please update.",
          );
        }
        return;
      }

      // 6. Check min supported (Force Update)
      if (minSupportedVersion != null && minSupportedVersion.isNotEmpty) {
        if (_isVersionLower(currentVersion, minSupportedVersion)) {
          if (context.mounted) {
            _showUpdateDialog(
              context,
              forceUpdate: true,
              storeUrl: storeUrl,
              message:
                  "A new critical update is available. You must update to continue.",
            );
          }
          return;
        }
      }

      // 7. Check optional update (Latest Version)
      // This is optional - if latest > current.
      // But we generally only block if < min.
      // If the user wants an "Optional" dialog, we can check latest.
      if (latestVersion != null &&
          latestVersion.isNotEmpty &&
          storeUrl != null) {
        if (_isVersionLower(currentVersion, latestVersion)) {
          if (context.mounted) {
            _showUpdateDialog(
              context,
              forceUpdate: false,
              storeUrl: storeUrl,
              onLater: onNext,
              message: "A new version is available. Would you like to update?",
            );
          }
          return;
        }
      }

      // No issues, proceed
      onNext();
    } catch (e) {
      debugPrint("Error checking update: $e");
      // On error, we usually proceed to allow app usage unless strict
      onNext();
    }
  }

  static bool _isVersionLower(String current, String target) {
    List<int> currentParts = current
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    List<int> targetParts = target
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();

    for (int i = 0; i < 3; i++) {
      int c = i < currentParts.length ? currentParts[i] : 0;
      int t = i < targetParts.length ? targetParts[i] : 0;
      if (c < t) return true;
      if (c > t) return false;
    }
    return false;
  }

  static void _showMaintenanceDialog(BuildContext context, String? message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text("maintenance"),
          content: Text(message ?? "App is under maintenance."),
        ),
      ),
    );
  }

  static void _showUpdateDialog(
    BuildContext context, {
    required bool forceUpdate,
    required String? storeUrl,
    VoidCallback? onLater,
    String? message,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: !forceUpdate,
        child: AlertDialog(
          title: Text("Update Available"),
          content: Text(message ?? "Please update your app."),
          actions: [
            if (!forceUpdate)
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  if (onLater != null) onLater();
                },
                child: Text("Later"),
              ),
            TextButton(
              onPressed: () async {
                if (storeUrl != null) {
                  final uri = Uri.parse(storeUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                }
              },
              child: Text("update Now"),
            ),
          ],
        ),
      ),
    );
  }
}
