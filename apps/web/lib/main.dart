import 'package:flutter/material.dart';
import 'package:uniffiti_ui_primitives/ui_primitives.dart';

import 'src/config/firebase_bootstrap.dart';
import 'src/pages/university_selection_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.initialize();
  runApp(const UniffitiWebApp());
}

class UniffitiWebApp extends StatelessWidget {
  const UniffitiWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Uniffiti Web',
      theme: AppTheme.build(),
      home: const UniversitySelectionPage(),
    );
  }
}
