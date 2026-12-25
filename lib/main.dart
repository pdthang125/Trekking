import 'dart:async';
import 'dart:io';

import 'features/navigation/data/datasources/offline_tile_store.dart';
import 'features/navigation/data/demo_session.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/di/injection_container.dart' as di;
import 'core/network/sync_service.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/env/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var syncAvailable = false;
  try {
    if (!Env.supabaseUrl.contains('YOUR_PROJECT')) {
      await Supabase.initialize(
        url: Env.supabaseUrl,
        anonKey: Env.supabaseAnonKey,
      );
      syncAvailable = true;
    } else {
      debugPrint(
          'ℹ️ [Offline Mode] Supabase URL chưa thiết lập. Khởi động ở chế độ 100% Ngoại tuyến.');
    }
  } catch (e) {
    debugPrint(
        '⚠️ Không thể kết nối Supabase, chuyển sang chế độ ngoại tuyến: $e');
  }

  // Initialize Dependency Injection
  try {
    await di.init();
    // Khởi động lắng nghe kết nối mạng để tự động đồng bộ ngầm
    if (syncAvailable) di.sl<SyncService>().startListening();
    // Tải sẵn gói bản đồ Đà Nẵng ngay khi mở app để không bao giờ mất nền bản đồ
    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      unawaited(OfflineTileStore.ensureDaNangPreloaded());
    }
  } catch (e) {
    debugPrint('ℹ️ DI Init status: $e');
  }

  runApp(const TrekGuardApp());
}

class TrekGuardApp extends StatelessWidget {
  const TrekGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'TrekGuard AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      // Ưu tiên Dark Mode tương phản cao ngoài trời — đồng bộ chữ sáng / nền tối trên mọi màn hình
      themeMode: ThemeMode.dark,
      routerConfig: AppRouter.router,
      builder: (context, child) => ValueListenableBuilder<DemoSession?>(
          valueListenable: DemoSession.current,
          child: child,
          builder: (context, demo, child) => Column(children: [
                if (demo != null)
                  Material(
                      color: Colors.orange,
                      child: SafeArea(
                          bottom: false,
                          child: Center(
                              child: Text('ĐANG MÔ PHỎNG  •  Dữ liệu tạm',
                                  style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold))))),
                Expanded(key: const ValueKey('router'), child: child!)
              ])),
    );
  }
}
