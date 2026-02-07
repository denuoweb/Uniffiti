import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uniffiti_ui_primitives/ui_primitives.dart';

import 'src/config/firebase_bootstrap.dart';
import 'src/pages/device_registration_page.dart';
import 'src/pages/new_report_page.dart';
import 'src/pages/welcome_verify_page.dart';
import 'src/services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.initialize();
  runApp(const UniffitiMobileApp());
}

class UniffitiMobileApp extends StatefulWidget {
  const UniffitiMobileApp({super.key});

  @override
  State<UniffitiMobileApp> createState() => _UniffitiMobileAppState();
}

class _UniffitiMobileAppState extends State<UniffitiMobileApp> {
  final AuthService _authService = AuthService();
  bool _handledInitialLink = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_handledInitialLink) {
      return;
    }
    _handledInitialLink = true;
    _authService.handlePossibleEmailLink();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Uniffiti Mobile',
      theme: AppTheme.build(),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.data == null) {
            return WelcomeVerifyPage(authService: _authService);
          }

          return DeviceRegistrationPage(
            authService: _authService,
            onRegistered: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => NewReportPage(authService: _authService),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
