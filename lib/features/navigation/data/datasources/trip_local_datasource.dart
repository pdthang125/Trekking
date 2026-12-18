import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';
import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/navigation_entities.dart';

/// Datasource quản lý chuyến đi (Trip) — lưu trữ cục bộ Drift SQLite
@injectable
class TripLocalDatasource {
  final AppDatabase db;
  final _uuid = const Uuid();

  TripLocalDatasource(this.db);

  /// Tạo chuyến đi mới
  Future<TripEntity> createTrip({required String name, String? notes}) async {
    final id = _uuid.v4();
    final now = DateTime.now();

    await db.into(db.trips).insert(TripsCompanion(
          id: Value(id),
          name: Value(name),
          notes: Value(notes),
          startedAt: Value(now),
          createdAt: Value(now),
          updatedAt: Value(now),
        ));

    return TripEntity(
      id: id,
      name: name,
      notes: notes,
      startedAt: now,
    );
  }

  /// Lấy danh sách tất cả chuyến đi (chưa xoá)
  Future<List<TripEntity>> getAllTrips() async {
    final rows = await (db.select(db.trips)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
    return rows.map((row) => _rowToEntity(row)).toList();
  }

  /// Lấy chuyến đi theo ID
  Future<TripEntity?> getTripById(String id) async {
    final row = await (db.select(db.trips)
          ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
        .getSingleOrNull();
    return row != null ? _rowToEntity(row) : null;
  }

  /// Lấy chuyến đi đang hoạt động (chưa kết thúc)
  Future<TripEntity?> getActiveTrip() async {
    final row = await (db.select(db.trips)
          ..where((t) =>
              t.endedAt.isNull() &
              t.deletedAt.isNull() &
              (t.notes.isNull() | t.notes.like('MÔ PHỎNG GPX%').not()))
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
          ..limit(1))
        .getSingleOrNull();
    return row != null ? _rowToEntity(row) : null;
  }

  /// Cập nhật thông tin chuyến đi
  Future<void> updateTrip({
    required String id,
    String? name,
    String? notes,
    double? totalDistanceKm,
    double? maxAltitude,
    int? elapsedSeconds,
  }) async {
    await (db.update(db.trips)..where((t) => t.id.equals(id))).write(
      TripsCompanion(
        name: name != null ? Value(name) : const Value.absent(),
        notes: notes != null ? Value(notes) : const Value.absent(),
        totalDistanceKm: totalDistanceKm != null
            ? Value(totalDistanceKm)
            : const Value.absent(),
        elapsedSeconds: elapsedSeconds != null
            ? Value(elapsedSeconds)
            : const Value.absent(),
        maxAltitude:
            maxAltitude != null ? Value(maxAltitude) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
        synced: const Value(false),
      ),
    );
  }

  /// Kết thúc chuyến đi
  Future<void> endTrip(String id) async {
    await (db.update(db.trips)..where((t) => t.id.equals(id))).write(
      TripsCompanion(
        endedAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
        synced: const Value(false),
      ),
    );
  }

  /// Xoá mềm chuyến đi (đánh dấu deletedAt)
  Future<void> softDeleteTrip(String id) => db.transaction(() async {
        final now = DateTime.now();
        final changed = await (db.update(db.trips)
              ..where((t) => t.id.equals(id) & t.endedAt.isNotNull() & t.deletedAt.isNull()))
            .write(TripsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          synced: const Value(false),
        ));
        if (changed == 0) throw StateError('Chuyến chưa kết thúc hoặc đã xóa.');
        await (db.update(db.waypoints)
              ..where((w) => w.tripId.equals(id) & w.deletedAt.isNull()))
            .write(WaypointsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          synced: const Value(false),
        ));
      });

  /// Lấy danh sách chuyến đi chưa đồng bộ
  Future<List<TripEntity>> getUnsyncedTrips() async {
    final rows =
        await (db.select(db.trips)..where((t) => t.synced.equals(false))).get();
    return rows.map((row) => _rowToEntity(row)).toList();
  }

  /// Đánh dấu đã đồng bộ
  Future<void> markTripSynced(String id) async {
    await (db.update(db.trips)..where((t) => t.id.equals(id))).write(
      const TripsCompanion(synced: Value(true)),
    );
  }

  /// Update the user-visible trip title without changing the recorded path.
  Future<void> renameTrip({required String id, required String name}) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(
          name, 'name', 'Tên chuyến đi không được để trống.');
    }
    await (db.update(db.trips)..where((t) => t.id.equals(id))).write(
      TripsCompanion(
        name: Value(normalizedName),
        updatedAt: Value(DateTime.now()),
        synced: const Value(false),
      ),
    );
  }

  /// Đếm số track points của chuyến đi
  Future<int> countTrackPoints(String tripId) async {
    final count = await (db.select(db.trackPoints)
          ..where((t) => t.tripId.equals(tripId)))
        .get();
    return count.length;
  }

  /// Đếm số waypoints của chuyến đi
  Future<int> countWaypoints(String tripId) async {
    final count = await (db.select(db.waypoints)
          ..where((t) => t.tripId.equals(tripId) & t.deletedAt.isNull()))
        .get();
    return count.length;
  }

  // ─── Private helpers ──────────────────────────────────────

  TripEntity _rowToEntity(Trip row) {
    return TripEntity(
      id: row.id,
      name: row.name,
      notes: row.notes,
      startedAt: row.startedAt,
      endedAt: row.endedAt,
      totalDistanceKm: row.totalDistanceKm,
      elapsedSeconds: row.elapsedSeconds,
      maxAltitude: row.maxAltitude,
      synced: row.synced,
    );
  }
}

// Drift type alias - no longer needed as generated class is Trip
// typedef Trip = TripsData;
