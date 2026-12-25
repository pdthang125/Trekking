import 'package:injectable/injectable.dart';
import 'package:logger/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/first_aid/data/datasources/first_aid_local_datasource.dart';
import '../../features/navigation/data/datasources/navigation_local_datasource.dart';
import '../../features/navigation/data/datasources/navigation_remote_datasource.dart';
import '../../features/navigation/data/datasources/trip_local_datasource.dart';
import '../../features/navigation/data/datasources/trip_remote_datasource.dart';
import '../../features/sos/data/datasources/sos_local_datasource.dart';
import '../../features/sos/data/datasources/sos_remote_datasource.dart';
import 'network_info.dart';

/// Synchronizes supported trip metadata and SOS events.
/// GPS recordings and waypoints remain local until they have a remote
/// acknowledgement protocol. Never mark them synced just for reading them.
@lazySingleton
class SyncService {
  final NetworkInfo networkInfo;
  final NavigationLocalDatasource navLocal;
  final NavigationRemoteDatasource navRemote;
  final TripLocalDatasource tripLocal;
  final TripRemoteDatasource tripRemote;
  final SosLocalDatasource sosLocal;
  final SosRemoteDatasource sosRemote;
  final FirstAidLocalDatasource firstAidLocal;

  final Logger _logger = Logger();
  static const String _tag = 'SyncService';

  bool _isSyncing = false;

  SyncService({
    required this.networkInfo,
    required this.navLocal,
    required this.navRemote,
    required this.tripLocal,
    required this.tripRemote,
    required this.sosLocal,
    required this.sosRemote,
    required this.firstAidLocal,
  });

  /// Bắt đầu lắng nghe thay đổi kết nối mạng
  void startListening() {
    networkInfo.connectivityStream.listen((isOnline) async {
      if (isOnline && !_isSyncing) {
        _logger.i('[$_tag] 🌐 Phát hiện kết nối mạng — bắt đầu đồng bộ...');
        await syncAll();
      }
    });
  }

  bool get _hasAuthenticatedUser {
    try {
      return Supabase.instance.client.auth.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  /// Đồng bộ toàn bộ dữ liệu offline → cloud
  Future<SyncResult> syncAll() async {
    if (_isSyncing) {
      return const SyncResult(
        success: false,
        message: 'Đồng bộ đang chạy, bỏ qua yêu cầu trùng lặp',
      );
    }

    if (!await networkInfo.isConnected) {
      return const SyncResult(
        success: false,
        message: 'Không có kết nối Internet',
      );
    }

    _isSyncing = true;
    int syncedItems = 0;
    final errors = <String>[];

    try {
      final signedIn = _hasAuthenticatedUser;
      if (!signedIn) {
        _logger.i(
          '[$_tag] ℹ️ Chưa đăng nhập Supabase — giữ dữ liệu cục bộ, bỏ qua đồng bộ cloud.',
        );
      } else {
        // ── 1. SOS Events (Ưu tiên cao nhất) ───────────────────
        try {
          final count = await _syncSosEvents();
          syncedItems += count;
          if (count > 0) {
            _logger.i('[$_tag] ✅ SOS Events: $count mục đã đồng bộ');
          }
        } catch (e) {
          errors.add('SOS: $e');
          _logger.e('[$_tag] ❌ SOS sync failed: $e');
        }

        // ── 2. Trips ────────────────────────────────────────────
        try {
          final count = await _syncTrips();
          syncedItems += count;
          if (count > 0) {
            _logger.i('[$_tag] ✅ Trips: $count mục đã đồng bộ');
          }
        } catch (e) {
          errors.add('Trips: $e');
          _logger.e('[$_tag] ❌ Trip sync failed: $e');
        }
      }

      try {
        final isReady = await firstAidLocal.isDataReady();
        if (!isReady) {
          await firstAidLocal.seedFromAssets();
          _logger.i('[$_tag] ✅ First Aid DB đã được nạp dữ liệu mồi');
        }
      } catch (e) {
        errors.add('First Aid: $e');
        _logger.e('[$_tag] ❌ First Aid seed failed: $e');
      }

      if (!signedIn && errors.isEmpty) {
        return const SyncResult(
          success: true,
          message: 'Giữ dữ liệu cục bộ (chưa đăng nhập cloud)',
        );
      }

      final message = errors.isEmpty
          ? '✅ Đồng bộ thành công: $syncedItems mục'
          : '⚠️ Một số lỗi (${errors.length}): ${errors.join(", ")}';

      _logger.i('[$_tag] $message');

      return SyncResult(
        success: errors.isEmpty,
        message: message,
        syncedCount: syncedItems,
        errors: errors,
      );
    } finally {
      _isSyncing = false;
    }
  }

  // ─── Private sync helpers ──────────────────────────────────

  Future<int> _syncSosEvents() async {
    final unsynced = await sosLocal.getUnsyncedEvents();
    for (final event in unsynced) {
      await sosRemote.uploadSosEvent(event);
      await sosLocal.markSynced(event.id);
    }
    return unsynced.length;
  }

  Future<int> _syncTrips() async {
    final unsynced = await tripLocal.getUnsyncedTrips();
    for (final trip in unsynced) {
      await tripRemote.uploadTrip(trip);
      await tripLocal.markTripSynced(trip.id);
    }
    return unsynced.length;
  }
}

/// Kết quả đồng bộ
class SyncResult {
  final bool success;
  final String message;
  final int syncedCount;
  final List<String> errors;

  const SyncResult({
    required this.success,
    required this.message,
    this.syncedCount = 0,
    this.errors = const [],
  });
}
