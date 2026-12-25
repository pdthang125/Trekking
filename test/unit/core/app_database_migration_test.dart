import 'dart:ffi' show DynamicLibrary;
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/open.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:trekguard_ai/core/database/app_database.dart';

void main() {
  if (Platform.isWindows) {
    open.overrideFor(
      OperatingSystem.windows,
      () => DynamicLibrary.open('winsqlite3.dll'),
    );
  }

  test('upgrades half-migrated v2 database with existing segment_index cleanly',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('trek_migration_');
    final dbFile = File('${tempDir.path}/legacy.sqlite');
    addTearDown(() async {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    // Simulate the exact crash from the screenshot:
    // user_version = 2 while track_points already has segment_index.
    final raw = sqlite3.open(dbFile.path);
    raw.execute('''
      CREATE TABLE track_points (
        id TEXT NOT NULL PRIMARY KEY,
        trip_id TEXT NOT NULL,
        segment_index INTEGER NOT NULL DEFAULT 0,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        altitude REAL NULL,
        accuracy REAL NULL,
        recorded_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        synced INTEGER NOT NULL DEFAULT 0 CHECK ("synced" IN (0, 1))
      );
      CREATE TABLE trips (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        notes TEXT NULL,
        started_at INTEGER NULL,
        ended_at INTEGER NULL,
        total_distance_km REAL NOT NULL DEFAULT 0.0,
        max_altitude REAL NULL,
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        updated_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        deleted_at INTEGER NULL,
        synced INTEGER NOT NULL DEFAULT 0 CHECK ("synced" IN (0, 1))
      );
      CREATE TABLE waypoints (
        id TEXT NOT NULL PRIMARY KEY,
        trip_id TEXT NOT NULL,
        name TEXT NOT NULL,
        note TEXT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        altitude REAL NULL,
        category TEXT NOT NULL DEFAULT 'general',
        photo_path TEXT NULL,
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        updated_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        deleted_at INTEGER NULL,
        synced INTEGER NOT NULL DEFAULT 0 CHECK ("synced" IN (0, 1))
      );
      CREATE TABLE first_aid_guides (
        id TEXT NOT NULL PRIMARY KEY,
        condition_name TEXT NOT NULL,
        condition_name_vi TEXT NOT NULL,
        severity TEXT NOT NULL,
        description TEXT NOT NULL,
        description_vi TEXT NOT NULL,
        steps_json TEXT NOT NULL,
        do_nots_json TEXT NOT NULL,
        do_nots_vi_json TEXT NOT NULL,
        tags_json TEXT NOT NULL,
        when_to_evacuate TEXT NULL,
        when_to_evacuate_vi TEXT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        updated_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP))
      );
      CREATE TABLE sos_events (
        id TEXT NOT NULL PRIMARY KEY,
        latitude REAL NULL,
        longitude REAL NULL,
        location_time INTEGER NULL,
        message TEXT NULL,
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        synced INTEGER NOT NULL DEFAULT 0 CHECK ("synced" IN (0, 1))
      );
      PRAGMA user_version = 2;
    ''');
    raw.dispose();

    final db = AppDatabase.forTesting(NativeDatabase(dbFile));
    addTearDown(db.close);

    // Must not throw SqliteException(1): duplicate column name: segment_index
    await db.into(db.trips).insert(
          TripsCompanion.insert(
            id: 'trip-1',
            name: 'Legacy test',
            elapsedSeconds: const Value(42),
          ),
        );
    await db.into(db.trackPoints).insert(
          TrackPointsCompanion.insert(
            id: 'pt-1',
            tripId: 'trip-1',
            segmentIndex: const Value(1),
            latitude: 15.9752,
            longitude: 108.2532,
          ),
        );
    await db.into(db.waypoints).insert(
          WaypointsCompanion.insert(
            id: 'wp-1',
            tripId: 'trip-1',
            name: 'Photo',
            latitude: 15.9752,
            longitude: 108.2532,
            capturedAt: Value(DateTime.utc(2026, 12, 25)),
            distanceKmAtCapture: const Value(1.2),
            elapsedSecondsAtCapture: const Value(42),
            speedMpsAtCapture: const Value(1.4),
          ),
        );

    final trip = await (db.select(db.trips)
          ..where((t) => t.id.equals('trip-1')))
        .getSingle();
    final pt = await (db.select(db.trackPoints)
          ..where((t) => t.id.equals('pt-1')))
        .getSingle();
    final wp = await (db.select(db.waypoints)
          ..where((w) => w.id.equals('wp-1')))
        .getSingle();

    expect(trip.elapsedSeconds, 42);
    expect(pt.segmentIndex, 1);
    expect(wp.distanceKmAtCapture, 1.2);
    expect(wp.elapsedSecondsAtCapture, 42);
    expect(wp.speedMpsAtCapture, 1.4);
    expect(wp.capturedAt, isNotNull);
  });
}
