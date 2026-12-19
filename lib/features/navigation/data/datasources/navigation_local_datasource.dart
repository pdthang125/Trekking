import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/navigation_entities.dart';
import 'package:drift/drift.dart';

abstract class NavigationLocalDatasource {
  Stream<GpsPoint> startLocationStream({int intervalSeconds = 10});
  Future<void> stopLocationStream();
  Future<GpsPoint> getCurrentPosition();
  Future<void> saveTrackPoint(
      {required String tripId, required GpsPoint point});
  Future<List<GpsPoint>> getTrackPoints(String tripId);
  Future<WaypointEntity> addWaypoint(
      {required String tripId,
      required String name,
      required GpsPoint position,
      String? note,
      String category = 'general',
      String? photoPath,
      DateTime? capturedAt,
      double? distanceKmAtCapture,
      int? elapsedSecondsAtCapture,
      double? speedMpsAtCapture});
  Future<List<WaypointEntity>> getWaypoints(String tripId);
  Future<List<WaypointEntity>> getAllWaypoints();
  Future<void> deleteWaypoint(String waypointId);
  Future<void> removePhoto(String waypointId);
  Future<List<String>> getUnsyncedTrackPointIds();
  Future<void> markTrackPointsSynced(List<String> ids);
}

@Injectable(as: NavigationLocalDatasource)
class NavigationLocalDatasourceImpl implements NavigationLocalDatasource {
  final AppDatabase db;
  final _uuid = const Uuid();
  StreamSubscription<Position>? _positionSub;
  StreamController<GpsPoint>? _streamController;

  @factoryMethod
  NavigationLocalDatasourceImpl(this.db) : demoFolder = null;
  final Directory? demoFolder;
  NavigationLocalDatasourceImpl.demo(this.db, this.demoFolder);

  @override
  Stream<GpsPoint> startLocationStream({int intervalSeconds = 10}) {
    _streamController?.close();
    _streamController = StreamController<GpsPoint>.broadcast();

    // Request permission first
    _startTracking(intervalSeconds);
    return _streamController!.stream;
  }

  Future<void> _startTracking(int intervalSeconds) async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }

      final locationSettings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // meters — only update if moved 10m
        intervalDuration: Duration(seconds: intervalSeconds),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationText: 'TrekGuard đang theo dõi vị trí của bạn',
          notificationTitle: '🏔️ TrekGuard GPS',
          enableWakeLock: true,
        ),
      );

      _positionSub = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (position) {
          final point = GpsPoint(
            latitude: position.latitude,
            longitude: position.longitude,
            altitude: position.altitude,
            accuracy: position.accuracy,
            recordedAt: DateTime.now(),
          );
          _streamController?.add(point);
        },
        onError: (Object e) => _streamController?.addError(e),
      );
    } catch (e) {
      _streamController?.addError(e);
    }
  }

  @override
  Future<void> stopLocationStream() async {
    await _positionSub?.cancel();
    _positionSub = null;
    await _streamController?.close();
    _streamController = null;
  }

  @override
  Future<GpsPoint> getCurrentPosition() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    return GpsPoint(
      latitude: position.latitude,
      longitude: position.longitude,
      altitude: position.altitude,
      accuracy: position.accuracy,
      recordedAt: DateTime.now(),
    );
  }

  @override
  Future<void> saveTrackPoint(
      {required String tripId, required GpsPoint point}) async {
    await db.into(db.trackPoints).insert(TrackPointsCompanion(
          id: Value(_uuid.v4()),
          tripId: Value(tripId),
          segmentIndex: Value(point.segmentIndex),
          latitude: Value(point.latitude),
          longitude: Value(point.longitude),
          altitude: Value(point.altitude),
          accuracy: Value(point.accuracy),
          recordedAt: Value(point.recordedAt),
        ));
  }

  @override
  Future<List<GpsPoint>> getTrackPoints(String tripId) async {
    final rows = await (db.select(db.trackPoints)
          ..where((t) => t.tripId.equals(tripId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.segmentIndex),
            (t) => OrderingTerm.asc(t.recordedAt),
            (t) => OrderingTerm.asc(t.rowId)
          ]))
        .get();

    return rows
        .map((r) => GpsPoint(
              latitude: r.latitude,
              longitude: r.longitude,
              altitude: r.altitude,
              accuracy: r.accuracy,
              recordedAt: r.recordedAt,
              segmentIndex: r.segmentIndex,
            ))
        .toList();
  }

  @override
  Future<WaypointEntity> addWaypoint({
    required String tripId,
    required String name,
    required GpsPoint position,
    String? note,
    String category = 'general',
    String? photoPath,
    DateTime? capturedAt,
    double? distanceKmAtCapture,
    int? elapsedSecondsAtCapture,
    double? speedMpsAtCapture,
  }) async {
    final id = _uuid.v4();
    final captured = capturedAt ?? position.recordedAt;
    File? saved;
    if (photoPath != null) {
      final dir = await _photoDirectory();
      await dir.create(recursive: true);
      saved = await File(photoPath).copy('${dir.path}/$id.jpg');
    }
    try {
      await db.into(db.waypoints).insert(WaypointsCompanion(
            id: Value(id),
            tripId: Value(tripId),
            name: Value(name),
            note: Value(note),
            latitude: Value(position.latitude),
            longitude: Value(position.longitude),
            altitude: Value(position.altitude),
            category: Value(category),
            photoPath: Value(saved?.uri.pathSegments.last),
            capturedAt: Value(captured),
            distanceKmAtCapture: Value(distanceKmAtCapture),
            elapsedSecondsAtCapture: Value(elapsedSecondsAtCapture),
            speedMpsAtCapture: Value(speedMpsAtCapture),
          ));
    } catch (_) {
      if (saved != null && await saved.exists()) await saved.delete();
      rethrow;
    }
    return WaypointEntity(
      id: id,
      tripId: tripId,
      name: name,
      note: note,
      position: position,
      category: category,
      photoPath: saved?.path,
      capturedAt: captured,
      distanceKmAtCapture: distanceKmAtCapture,
      elapsedSecondsAtCapture: elapsedSecondsAtCapture,
      speedMpsAtCapture: speedMpsAtCapture,
    );
  }

  @override
  Future<List<WaypointEntity>> getWaypoints(String tripId) async {
    final rows = await (db.select(db.waypoints)
          ..where((t) => t.tripId.equals(tripId) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
    final dir =
        rows.any((r) => r.photoPath != null) ? await _photoDirectory() : null;
    return rows
        .map((r) => WaypointEntity(
              id: r.id,
              tripId: r.tripId,
              name: r.name,
              note: r.note,
              position: GpsPoint(
                latitude: r.latitude,
                longitude: r.longitude,
                altitude: r.altitude,
                recordedAt: r.capturedAt ?? r.createdAt,
              ),
              synced: r.synced,
              category: r.category,
              photoPath: r.photoPath == null
                  ? null
                  : _photoFile(dir!, r.photoPath!).path,
              capturedAt: r.capturedAt,
              distanceKmAtCapture: r.distanceKmAtCapture,
              elapsedSecondsAtCapture: r.elapsedSecondsAtCapture,
              speedMpsAtCapture: r.speedMpsAtCapture,
            ))
        .toList();
  }

  @override
  Future<List<WaypointEntity>> getAllWaypoints() async {
    final rows = await (db.select(db.waypoints)
          ..where((w) => w.deletedAt.isNull())
          ..orderBy([(w) => OrderingTerm.desc(w.createdAt)]))
        .get();
    final dir =
        rows.any((r) => r.photoPath != null) ? await _photoDirectory() : null;
    return rows
        .map((r) => WaypointEntity(
              id: r.id,
              tripId: r.tripId,
              name: r.name,
              note: r.note,
              position: GpsPoint(
                latitude: r.latitude,
                longitude: r.longitude,
                altitude: r.altitude,
                recordedAt: r.capturedAt ?? r.createdAt,
              ),
              synced: r.synced,
              category: r.category,
              photoPath: r.photoPath == null
                  ? null
                  : _photoFile(dir!, r.photoPath!).path,
              capturedAt: r.capturedAt,
              distanceKmAtCapture: r.distanceKmAtCapture,
              elapsedSecondsAtCapture: r.elapsedSecondsAtCapture,
              speedMpsAtCapture: r.speedMpsAtCapture,
            ))
        .toList();
  }

  Future<Directory> _photoDirectory() async =>
      demoFolder ??
      Directory(
          '${(await getApplicationDocumentsDirectory()).path}/trek_photos');

  // Legacy rows contain absolute paths. iOS may change the sandbox prefix.
  File _photoFile(Directory dir, String path) {
    final name = File(path).uri.pathSegments.last;
    if (name.isEmpty || name == '.' || name == '..')
      throw const FormatException('Tên ảnh không hợp lệ');
    return File('${dir.path}/$name');
  }

  @override
  Future<void> removePhoto(String waypointId) async {
    final row = await (db.select(db.waypoints)
          ..where((w) => w.id.equals(waypointId)))
        .getSingleOrNull();
    if (row?.photoPath == null) return;
    final file = _photoFile(await _photoDirectory(), row!.photoPath!);
    await db.transaction(() async {
      await (db.update(db.waypoints)..where((w) => w.id.equals(waypointId)))
          .write(WaypointsCompanion(
              photoPath: const Value(null),
              updatedAt: Value(DateTime.now()),
              synced: const Value(false)));
      if (await file.exists()) await file.delete();
    });
  }

  @override
  Future<void> deleteWaypoint(String waypointId) async {
    await removePhoto(waypointId);
    await (db.delete(db.waypoints)..where((t) => t.id.equals(waypointId))).go();
  }

  @override
  Future<List<String>> getUnsyncedTrackPointIds() async {
    final rows = await (db.select(db.trackPoints)
          ..where((t) => t.synced.equals(false)))
        .get();
    return rows.map((r) => r.id).toList();
  }

  @override
  Future<void> markTrackPointsSynced(List<String> ids) async {
    await (db.update(db.trackPoints)..where((t) => t.id.isIn(ids)))
        .write(const TrackPointsCompanion(synced: Value(true)));
  }
}
