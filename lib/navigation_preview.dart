import 'package:flutter/material.dart';

import 'package:trekguard_ai/core/theme/app_theme.dart';
import 'package:trekguard_ai/features/navigation/presentation/pages/navigation_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _NavigationPreviewApp());
}

class _NavigationPreviewApp extends StatelessWidget {
  const _NavigationPreviewApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TrekGuard Map Preview',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: const NavigationPage(showOfflineMapsButton: false),
    );
  }
}
