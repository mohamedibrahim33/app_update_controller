import 'package:flutter/material.dart';

import '../controller/update_from_json_file.dart';
// import '../controller/update_controller_from_api.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkUpdate();
    });
  }

  Future<void> _checkUpdate() async {
    // Wait for 2 seconds to simulate splash delay or initialization
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    await AppUpdateController.checkUpdate(
      context,
      onNext: _handleNextNavigation,
    );
  }

  void _handleNextNavigation() {
    // TODO: Navigate to the next screen (e.g., Home or Login)
    debugPrint("Navigation to next screen triggered.");
    // Example: Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text("Splash Screen")));
  }
}
