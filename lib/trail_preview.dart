
import 'package:flutter/material.dart';
import 'features/trail/presentation/pages/trail_page.dart';

void main() {
  runApp(const TrailPreviewApp());
}

class TrailPreviewApp extends StatelessWidget {
  const TrailPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      home: const TrailPage(),
    );
  }
}
