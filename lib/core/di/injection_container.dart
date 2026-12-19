import '../database/app_database.dart';
import '../../features/navigation/data/gpx_library.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/navigation/data/track_recorder.dart';
import '../../features/navigation/data/datasources/trip_local_datasource.dart';
import '../../features/navigation/data/datasources/navigation_local_datasource.dart';
import 'injection_container.config.dart';

final GetIt sl = GetIt.instance;

@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
)
Future<void> init() async {
  // ─── External / Third-party dependencies ─────────────────────
  // Connectivity — phát hiện trạng thái mạng
  sl.registerLazySingleton<Connectivity>(() => Connectivity());

  // Supabase — chỉ đăng ký nếu đã được khởi tạo thành công (tránh lỗi ở Offline mode)
  try {
    sl.registerLazySingleton<SupabaseClient>(() => Supabase.instance.client);
  } catch (_) {
    // Supabase chưa khởi tạo → bỏ qua, app chạy offline mode
  }

  // ─── Run injectable generated code ───────────────────────────
  await sl.init();
  sl.registerLazySingleton<GpxLibrary>(() => GpxLibrary(sl<AppDatabase>()));
  sl.registerLazySingleton<TrackRecorder>(() => TrackRecorder(
      sl<TripLocalDatasource>(), sl<NavigationLocalDatasource>()));
}
