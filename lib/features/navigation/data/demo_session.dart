import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/database/app_database.dart';
import '../../../core/di/injection_container.dart';
import '../domain/gpx_route.dart';
import '../domain/trail_catalog.dart';
import 'datasources/navigation_local_datasource.dart';
import 'datasources/trip_local_datasource.dart';
import 'track_recorder.dart';

class DemoSession extends DeviceGps {
  DemoSession._(
    this.trail,
    this.route,
    this.speed,
    this.folder,
    this._realTrips,
    this._realStore,
  );
  static final current = ValueNotifier<DemoSession?>(null);
  static const speeds = [1, 5, 10, 30, 60];
  final TrekkingTrail trail;
  final GpxRoute route;
  final Directory folder;
  final TripLocalDatasource _realTrips;
  final NavigationLocalDatasource _realStore;
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  late final TrackRecorder recorder;
  int speed;
  double accuracy = 5;
  bool offline = false, lost = false, jump = false;
  DateTime time = DateTime.now();
  Duration running = Duration.zero;
  static const distance = Distance(roundResult: false);
  int index = 0;
  double offset = 0, drift = 0, target = 0;
  bool get arrived => index == route.points.length - 1;
  String get state => lost
      ? 'Mất GPS'
      : drift > target
          ? 'Quay lại'
          : target > 0
              ? 'Đi lệch'
              : arrived
                  ? 'Đã tới đích'
                  : 'Theo tuyến';

  static Future<void> start(TrekkingTrail trail, int speed) async {
    if (current.value != null ||
        sl<TrackRecorder>().active ||
        await sl<TripLocalDatasource>().getActiveTrip() != null) {
      throw StateError('Hãy kết thúc chuyến hiện tại trước.');
    }
    final realTrips = sl<TripLocalDatasource>();
    final realStore = sl<NavigationLocalDatasource>();
    final route = await trail.loadGpxRoute();
    // Simulation intentionally keeps a separate in-memory AppDatabase.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final demo = DemoSession._(
      trail,
      route,
      speed,
      await (await getTemporaryDirectory()).createTemp('trek_demo_'),
      realTrips,
      realStore,
    );
    final store = NavigationLocalDatasourceImpl.demo(demo.db, demo.folder);
    final trips = TripLocalDatasource(demo.db);
    demo.recorder = TrackRecorder(trips, store,
        gps: demo, now: () => demo.time, simulatedTime: () => demo.running)
      ..setRoute(route);
    sl.pushNewScope(
        scopeName: 'simulation',
        init: (scope) {
          scope.registerSingleton<TripLocalDatasource>(trips);
          scope.registerSingleton<NavigationLocalDatasource>(store);
          scope.registerSingleton<TrackRecorder>(demo.recorder);
        });
    current.value = demo;
  }

  /// Copy a finished simulated trip (track points, waypoints, and photos)
  /// into the real persistent database using the same trip ID so both
  /// simulation scope and real archive resolve the trip cleanly.
  Future<String> persistTripToRealArchive(String demoTripId) async {
    final demoTrips = TripLocalDatasource(db);
    final demoStore = NavigationLocalDatasourceImpl.demo(db, folder);
    final trip = await demoTrips.getTripById(demoTripId);
    if (trip == null) {
      throw StateError('Không tìm thấy chuyến mô phỏng để lưu.');
    }
    final points = await demoStore.getTrackPoints(demoTripId);
    final waypoints = await demoStore.getWaypoints(demoTripId);
    final notes = trip.notes?.trim().isNotEmpty == true
        ? trip.notes!
        : 'Mô phỏng · ${trail.name}';

    final existingPoints = await _realStore.getTrackPoints(trip.id);
    final now = DateTime.now();
    await _realTrips.db.transaction(() async {
      await _realTrips.db.into(_realTrips.db.trips).insertOnConflictUpdate(
            TripsCompanion(
              id: Value(trip.id),
              name: Value(trip.name),
              notes: Value(notes),
              startedAt: Value(trip.startedAt ?? now),
              endedAt: Value(trip.endedAt ?? now),
              totalDistanceKm: Value(trip.totalDistanceKm),
              elapsedSeconds: Value(trip.elapsedSeconds),
              maxAltitude: Value(trip.maxAltitude),
              createdAt: Value(trip.startedAt ?? now),
              updatedAt: Value(now),
              synced: const Value(false),
            ),
          );
      if (existingPoints.isEmpty) {
        for (final point in points) {
          await _realStore.saveTrackPoint(tripId: trip.id, point: point);
        }
      }
    });

    if (existingPoints.isEmpty) {
      for (final wp in waypoints) {
        String? photoPath;
        if (wp.photoPath != null && await File(wp.photoPath!).exists()) {
          photoPath = wp.photoPath;
        }
        await _realStore.addWaypoint(
          tripId: trip.id,
          name: wp.name,
          position: wp.position,
          note: wp.note,
          category: wp.category,
          photoPath: photoPath,
          capturedAt: wp.capturedAt,
          distanceKmAtCapture: wp.distanceKmAtCapture,
          elapsedSecondsAtCapture: wp.elapsedSecondsAtCapture,
          speedMpsAtCapture: wp.speedMpsAtCapture,
        );
      }
    }
    return trip.id;
  }

  Future<void> close() async {
    if (recorder.recording) await recorder.pause();
    await recorder.detach();
    await sl.popScope();
    current.value = null;
    await db.close();
    if (await folder.exists()) await folder.delete(recursive: true);
    recorder.dispose();
  }

  @override
  Future<void> authorize() async {}
  @override
  Stream<Position> positions({required bool recording}) {
    Timer? timer;
    late StreamController<Position> stream;
    void tick(bool move) {
      final seconds = move && !jump && drift == 0 && target == 0 ? speed : 1;
      final step = Duration(seconds: seconds);
      time = time.add(step);
      if (move) running += step;
      if (lost) {
        time = time.add(const Duration(seconds: 26));
        return;
      }
      final points = route.points;
      if (move && !jump) {
        if (target > 0 || drift > 0) {
          drift += (target - drift).clamp(-8.0, 8.0);
        } else {
          offset += 1.4 * seconds;
          while (!arrived) {
            final length =
                distance(points[index].position, points[index + 1].position);
            if (offset < length) break;
            offset -= length;
            index++;
          }
        }
      }
      final a = points[arrived ? index - 1 : index];
      final b = points[arrived ? index : index + 1];
      final bearing = distance.bearing(a.position, b.position);
      var point =
          arrived ? b.position : distance.offset(a.position, offset, bearing);
      if (drift > 0) point = distance.offset(point, drift, bearing + 90);
      if (jump) {
        point = distance.offset(point, 500, bearing + 90);
        jump = false;
      }
      final fraction = arrived
          ? 1.0
          : offset / math.max(1, distance(a.position, b.position));
      final height = (a.elevationMeters ?? 0) * (1 - fraction) +
          (b.elevationMeters ?? 0) * fraction;
      stream.add(Position(
          latitude: point.latitude,
          longitude: point.longitude,
          timestamp: time,
          accuracy: accuracy,
          altitude: height,
          altitudeAccuracy: 5,
          heading: bearing,
          headingAccuracy: 1,
          speed: move ? 1.4 : 0,
          speedAccuracy: 1,
          isMocked: true));
    }

    stream = StreamController(onListen: () {
      tick(false);
      timer =
          Timer.periodic(const Duration(seconds: 1), (_) => tick(recording));
    }, onCancel: () {
      timer?.cancel();
    });
    return stream.stream;
  }
}
