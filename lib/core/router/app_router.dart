import '../../features/navigation/presentation/pages/gpx_library_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/first_aid/presentation/bloc/first_aid_bloc.dart';
import '../../features/first_aid/presentation/pages/first_aid_page.dart';
import '../../features/navigation/data/demo_session.dart';
import '../../features/navigation/data/datasources/offline_tile_store.dart';
import '../../features/navigation/presentation/pages/navigation_page.dart';
import '../../features/navigation/presentation/pages/offline_map_manager_page.dart';
import '../../features/sos/presentation/pages/sos_page.dart';
import '../../features/trail/presentation/pages/trail_page.dart';
import '../../features/trail/presentation/pages/trip_detail_page.dart';
import '../../features/ai_assistant/presentation/pages/ai_assistant_page.dart';
import '../di/injection_container.dart';
import '../pages/home_page.dart';
import '../pages/splash_page.dart';

/// App-wide routing configuration using go_router
class AppRouter {
  AppRouter._();

  static final router = GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.sos,
        name: 'sos',
        builder: (context, state) => const SosPage(),
      ),
      GoRoute(
        path: AppRoutes.offlineMaps,
        name: 'offline_maps',
        builder: (context, state) => OfflineMapManagerPage(
            suggestions: state.extra as List<OfflineMapPack>? ?? const []),
      ),
      GoRoute(
          path: '/gpx',
          builder: (context, state) => GpxLibraryPage(
              importOnOpen: state.uri.queryParameters['pick'] == '1')),
      ShellRoute(
        builder: (context, state, child) => HomeScaffold(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            name: 'home',
            builder: (context, state) => const HomeDashboardPage(),
          ),
          GoRoute(
            path: AppRoutes.firstAid,
            name: 'first_aid',
            builder: (context, state) => BlocProvider<FirstAidBloc>(
              create: (_) =>
                  sl<FirstAidBloc>()..add(const LoadAllGuidesEvent()),
              child: const FirstAidPage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.navigation,
            name: 'navigation',
            builder: (context, state) => NavigationPage(
              key: ValueKey(DemoSession.current.value),
              action: state.uri.queryParameters['action'],
            ),
          ),
          GoRoute(
            path: AppRoutes.trail,
            name: 'trail',
            builder: (context, state) => TrailPage(
              key: ValueKey(DemoSession.current.value),
            ),
            routes: [
              GoRoute(
                path: ':tripId',
                name: 'trip_detail',
                builder: (context, state) => TripDetailPage(
                  tripId: state.pathParameters['tripId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.aiAssistant,
            name: 'ai_assistant',
            builder: (context, state) => const AiAssistantPage(),
          ),
        ],
      ),
    ],
  );
}

/// Route path constants
class AppRoutes {
  AppRoutes._();
  static const String splash = '/';
  static const String home = '/home';
  static const String firstAid = '/first-aid';
  static const String navigation = '/navigation';
  static const String trail = '/trail';
  static const String aiAssistant = '/ai-assistant';
  static const String sos = '/sos';
  static const String offlineMaps = '/offline-maps';
}

/// Bottom navigation shell wrapper
class HomeScaffold extends StatefulWidget {
  final Widget child;
  const HomeScaffold({super.key, required this.child});

  @override
  State<HomeScaffold> createState() => _HomeScaffoldState();
}

class _HomeScaffoldState extends State<HomeScaffold> {
  final _tabs = const [
    (path: AppRoutes.home, icon: Icons.dashboard_rounded, label: 'Trang chủ'),
    (
      path: AppRoutes.firstAid,
      icon: Icons.medical_services_rounded,
      label: 'Sơ Cứu'
    ),
    (path: AppRoutes.navigation, icon: Icons.map_rounded, label: 'Bản Đồ'),
    (path: AppRoutes.trail, icon: Icons.terrain_rounded, label: 'Lộ Trình'),
    (
      path: AppRoutes.aiAssistant,
      icon: Icons.auto_awesome_rounded,
      label: 'AI'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabs
            .indexWhere(
                (t) => GoRouterState.of(context).uri.path.startsWith(t.path))
            .clamp(0, _tabs.length - 1)
            .toInt(),
        onDestinationSelected: (index) {
          context.go(_tabs[index].path);
        },
        destinations: _tabs
            .map((tab) => NavigationDestination(
                  icon: Icon(tab.icon),
                  label: tab.label,
                ))
            .toList(),
      ),
    );
  }
}
