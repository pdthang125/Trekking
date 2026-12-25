import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../domain/entities/navigation_entities.dart';
import '../domain/gpx_route.dart';
import '../domain/off_route_monitor.dart';
import 'datasources/navigation_local_datasource.dart';
import 'datasources/trip_local_datasource.dart';

class DeviceGps {
  bool approximateOnly = false;
  Future<void> authorize() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const GpsIssue('GPS đang tắt', Geolocator.openLocationSettings);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const GpsIssue(
          'Cấp quyền vị trí trong Cài đặt', Geolocator.openAppSettings);
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw const GpsIssue('Chưa cấp quyền vị trí');
    }
    approximateOnly = false;
    try {
      approximateOnly = await Geolocator.getLocationAccuracy() ==
          LocationAccuracyStatus.reduced;
    } on PlatformException {
      // Some devices don't expose the precision permission separately.
    } on UnsupportedError {
      // Measured horizontal accuracy still determines whether to record.
    }
  }

  Stream<Position> positions({required bool recording}) {
    final LocationSettings settings = Platform.isAndroid
        ? AndroidSettings(
            accuracy: LocationAccuracy.best,
            intervalDuration: const Duration(seconds: 4),
            foregroundNotificationConfig: recording
                ? const ForegroundNotificationConfig(
                    notificationTitle: 'TrekGuard đang ghi hành trình',
                    notificationText: 'Mở bản đồ để tạm dừng hoặc kết thúc.',
                    enableWakeLock: true,
                    setOngoing: true,
                  )
                : null,
          )
        : AppleSettings(
            accuracy: LocationAccuracy.best,
            activityType: ActivityType.fitness,
            allowBackgroundLocationUpdates: recording,
            showBackgroundLocationIndicator: recording,
          );
    return Geolocator.getPositionStream(locationSettings: settings);
  }
}

class GpsIssue implements Exception {
  const GpsIssue(this.message, [this.settings]);
  final String message;
  final Future<bool> Function()? settings;
}

/// One recorder per app. Page disposal only stops an idle GPS preview.
class TrackRecorder extends ChangeNotifier {
  TrackRecorder(this._trips, this._store,
      {DeviceGps? gps,
      DateTime Function()? now,
      this.simulatedTime,
      Future<void> Function()? alert})
      : _gps = gps ?? DeviceGps(),
        _now = now ?? DateTime.now,
        _alert = alert ?? _notifyDeviation;

  static Future<void> _notifyDeviation() async {
    if (Platform.isAndroid) {
      try {
        if (await const MethodChannel('trekguard/alerts')
                .invokeMethod<bool>('offRoute') ==
            true) return;
      } on PlatformException catch (_) {
        // Fall through to the platform alert.
      }
      await SystemSound.play(SystemSoundType.alert);
    }
    await HapticFeedback.vibrate();
  }

  final TripLocalDatasource _trips;
  final NavigationLocalDatasource _store;
  final DeviceGps _gps;
  final DateTime Function() _now;
  final Future<void> Function() _alert;
  final monitor = OffRouteMonitor();
  bool hasJoinedRoute = false;
  final points = <LatLng>[];
  final segments = <List<LatLng>>[];
  final _watch = Stopwatch();
  Duration _previous = Duration.zero;
  final Duration Function()? simulatedTime;
  Duration _origin = Duration.zero;
  int deviations = 0;
  String? _tripNotes;
  static final _deviationSuffix = RegExp(r' · Lệch tuyến (\d+) lần$');
  Duration get elapsed =>
      _previous +
      (simulatedTime == null
          ? _watch.elapsed
          : recording
              ? simulatedTime!() - _origin
              : Duration.zero);

  double distanceKm = 0;
  double? _maxAltitude;
  int _segment = 0;
  GpsPoint? _lastSaved;
  String? tripId;
  bool recording = false;
  bool finished = false;
  bool get paused => tripId != null && !recording && !finished;
  bool get active => recording || paused;
  Position? fix;
  DateTime? _lastSeen;
  double? accuracy;
  GpsIssue? issue;
  static const maxRecordingError = 50.0;
  bool get precise =>
      reliable && accuracy! <= OffRouteMonitor.maximumAccuracyMeters;
  bool get reliable =>
      fix != null &&
      issue == null &&
      _fresh(fix!.timestamp) &&
      (accuracy ?? double.infinity) <= maxRecordingError;

  GpxRoute? route;
  List<LatLng>? coordinates;
  Set<int> _breaks = {};
  final _cumulativeKm = <double>[];
  double remainingKm = 0;
  int progressIndex = 0;

  List<List<LatLng>> routeSegments = const [];
  List<List<LatLng>> ahead = const [];
  double get routeKm => _cumulativeKm.lastOrNull ?? 0;
  StreamSubscription<Position>? _subscription;
  Timer? _clock;
  bool _attached = false;
  bool _restored = false;
  int _generation = 0;
  Future<void> _tail = Future.value();
  static const _distance = Distance(roundResult: false);

  // Ordering is identical for platform events and UI commands. A pause or
  // finish cannot overtake an outstanding SQLite transaction.
  Future<void> _enqueue(Future<void> Function() task) {
    final result = _tail.then((_) => task());
    _tail = result.catchError((Object error) {
      debugPrint('Track recorder: ${error.runtimeType}');
    });
    return result;
  }

  /// Restore an interrupted trip in the paused state without asking for GPS.
  Future<void> restorePending() => _enqueue(() async {
        if (_restored) return;
        await _restore();
        notifyListeners();
      });

  Future<void> _restore() async {
    if (_restored) return;
    final trip = await _trips.getActiveTrip();
    if (trip != null) {
      final saved = await _store.getTrackPoints(trip.id);
      tripId = trip.id;
      _previous = Duration(seconds: trip.elapsedSeconds);
      _maxAltitude = trip.maxAltitude;
      final notes = trip.notes ?? '';
      deviations =
          int.tryParse(_deviationSuffix.firstMatch(notes)?.group(1) ?? '') ?? 0;
      _tripNotes = notes.replaceFirst(_deviationSuffix, '');
      for (final point in saved) {
        _append(point);
      }
      if (route != null) setRoute(route);
    }
    _restored = true;
  }

  Future<void> attach() {
    _attached = true;
    return _enqueue(() async {
      await _restore();
      if (_attached && _subscription == null) await _listen();
      notifyListeners();
    });
  }

  Future<void> detach() {
    _attached = false;
    return _enqueue(() async {
      if (!recording && !_attached) await _stop();
    });
  }

  Future<void> retry() => _enqueue(() async {
        await _listen();
        if (recording && _subscription == null) {
          _pause();
          await _checkpoint(distanceKm, _maxAltitude);
        }
        notifyListeners();
      });

  Future<void> _stop() async {
    _generation++;
    _clock?.cancel();
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<void> _listen() async {
    await _stop();
    try {
      await _gps.authorize();
      if (!recording && !_attached) return;
      issue = null;
      if (fix != null && !_fresh(fix!.timestamp)) {
        fix = null;
        accuracy = null;
      }
      final generation = _generation;
      void lost() {
        unawaited(_enqueue(() async {
          if (generation != _generation) return;
          if (recording) {
            _pause();
            try {
              await _checkpoint(distanceKm, _maxAltitude);
            } catch (_) {
              // Last committed fix and checkpoint are still in SQLite.
            }
          }
          await _stop();
          _invalidate(const GpsIssue('Mất kết nối GPS · Nhấn để thử lại'));
          notifyListeners();
        }));
      }

      _subscription = _gps.positions(recording: recording).listen(
            (position) => unawaited(_enqueue(() async {
              if (generation != _generation) return;
              await _onPosition(position);
              notifyListeners();
            })),
            onError: (Object e) => lost(),
            onDone: lost,
            cancelOnError: true,
          );
      final startedListening = _now();
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (fix != null && !_fresh(fix!.timestamp) ||
            fix == null && issue == null && !_fresh(startedListening)) {
          _invalidate(const GpsIssue('Mất tín hiệu GPS'));
        }
        if (hasListeners) notifyListeners();
      });
    } on GpsIssue catch (error) {
      _invalidate(error);
    } catch (_) {
      _invalidate(const GpsIssue('Không thể bật GPS · Nhấn để thử lại'));
    }
  }

  void _invalidate(GpsIssue error) {
    fix = null;
    accuracy = null;
    issue = error;
    monitor.invalidateGpsFix();
  }

  bool _fresh(DateTime stamp) {
    final age = _now().difference(stamp);
    return age >= const Duration(seconds: -5) &&
        age <= const Duration(seconds: 25);
  }

  Future<void> _onPosition(Position p) async {
    if (_lastSeen != null && !p.timestamp.isAfter(_lastSeen!)) return;
    if (!_fresh(p.timestamp)) {
      if (!reliable) _invalidate(const GpsIssue('Đang chờ vị trí mới'));
      return;
    }
    _lastSeen = p.timestamp;
    if (!p.latitude.isFinite ||
        !p.longitude.isFinite ||
        p.latitude.abs() > 90 ||
        p.longitude.abs() > 180) {
      _invalidate(const GpsIssue('Tọa độ không hợp lệ'));
      return;
    }
    if (!p.accuracy.isFinite || p.accuracy <= 0) {
      _invalidate(const GpsIssue('Chưa có sai số GPS'));
      return;
    }
    if (p.accuracy > maxRecordingError) {
      _invalidate(_gps.approximateOnly
          ? const GpsIssue(
              'Cần vị trí chính xác · Mở cài đặt', Geolocator.openAppSettings)
          : const GpsIssue('GPS yếu · Chạm để xử lý'));
      accuracy = p.accuracy;
      return;
    }
    final location = LatLng(p.latitude, p.longitude);
    final last = _lastSaved;
    final sameSegment =
        recording && last != null && last.segmentIndex == _segment;
    final delta = sameSegment ? _distance(last.toLatLng(), location) : 0.0;
    if (sameSegment) {
      final seconds =
          p.timestamp.difference(last.recordedAt).inMilliseconds / 1000;
      if (seconds <= 0) return;
      if (delta > seconds * 9 + p.accuracy + (last.accuracy ?? 0)) {
        _invalidate(const GpsIssue('GPS nhiễu · Đang chờ điểm mới'));
        return;
      }
    }
    issue = null;
    fix = p;
    accuracy = p.accuracy;
    if (!recording) return;
    _follow(location, p.accuracy);
    if (sameSegment && delta < math.max(5, p.accuracy * 0.6)) return;
    final point = _point(p, _segment);
    try {
      await _trips.db.transaction(() async {
        await _store.saveTrackPoint(tripId: tripId!, point: point);
        await _checkpoint(distanceKm + delta / 1000, _peak(point.altitude));
      });
      _append(point);
    } catch (_) {
      _pause();
      await _stop();
      _invalidate(const GpsIssue('Ghi SQLite thất bại · Đã tạm dừng'));
    }
  }

  void _follow(LatLng location, double horizontalAccuracy) {
    final transition = monitor.update(
        routePoints: coordinates,
        breaks: _breaks,
        position: location,
        accuracyMeters: horizontalAccuracy,
        isTracking: true);
    if (monitor.match != null &&
        monitor.match!.meters <=
            OffRouteMonitor.offRouteThresholdMeters + horizontalAccuracy) {
      hasJoinedRoute = true;
    }
    if (transition == OffRouteTransition.wentOffRoute &&
        (hasJoinedRoute ||
            (monitor.match != null && monitor.match!.meters <= 500))) {
      deviations++;
      unawaited(_alert().catchError((Object e) => debugPrint('GPS alert: $e')));
    }
    _updateProgress(monitor.match, horizontalAccuracy);
  }

  void renameRoute(String name) {
    final current = route;
    if (current == null) return;
    route = GpxRoute(name: name, points: current.points);
    notifyListeners();
  }

  void setRoute(GpxRoute? value) {
    route = value;
    coordinates = value?.points.map((p) => p.position).toList();
    routeSegments = value?.segments ?? const [];
    _breaks = value?.breaks ?? {};
    _cumulativeKm.clear();
    final path = coordinates ?? const <LatLng>[];
    for (var i = 0; i < path.length; i++) {
      _cumulativeKm.add(i == 0
          ? 0
          : _cumulativeKm.last +
              (_breaks.contains(i)
                  ? 0
                  : _distance(path[i - 1], path[i]) / 1000));
    }
    monitor.reset();
    hasJoinedRoute = false;
    _resetProgress();
    if (_lastSaved != null && path.length >= 2) {
      _updateProgress(
          OffRouteMonitor.nearest(_lastSaved!.toLatLng(), path,
              breaks: _breaks),
          _lastSaved!.accuracy ?? 0);
    }
    notifyListeners();
  }

  void _resetProgress() {
    remainingKm = routeKm;
    progressIndex = 0;

    ahead = routeSegments;
  }

  void _updateProgress(RouteMatch? match, double horizontalAccuracy) {
    if (match == null ||
        match.meters >
            OffRouteMonitor.offRouteThresholdMeters + horizontalAccuracy)
      return;
    final i = match.index;
    final distance = _cumulativeKm[i] +
        (_cumulativeKm[i + 1] - _cumulativeKm[i]) * match.fraction;
    if (routeKm - distance > remainingKm) return;
    progressIndex = i;
    remainingKm = routeKm - distance;

    var offset = 0;
    ahead = [];
    for (final segment in routeSegments) {
      if (offset > i) {
        ahead.add(segment);
      } else if (offset + segment.length > i) {
        ahead.add([match.point, ...segment.skip(i - offset + 1)]);
      }
      offset += segment.length;
    }
  }

  GpsPoint _point(Position p, int segment) => GpsPoint(
      latitude: p.latitude,
      longitude: p.longitude,
      altitude: p.altitude.isFinite ? p.altitude : null,
      accuracy: p.accuracy,
      recordedAt: p.timestamp,
      segmentIndex: segment);

  double? _peak(double? altitude) => altitude == null
      ? _maxAltitude
      : math.max(_maxAltitude ?? altitude, altitude);

  void _append(GpsPoint point) {
    final coord = point.toLatLng();
    if (_lastSaved?.segmentIndex != point.segmentIndex) {
      segments.add([]);
    } else {
      distanceKm += _distance(points.last, coord) / 1000;
    }
    points.add(coord);
    segments.last.add(coord);
    _segment = point.segmentIndex;
    _lastSaved = point;
    _maxAltitude = _peak(point.altitude);
  }

  void forgetFinishedTrip(String id) {
    if (!finished || tripId != id) return;
    tripId = null;
    finished = false;
    points.clear();
    segments.clear();
    distanceKm = 0;
    _lastSaved = null;
    deviations = 0;
    hasJoinedRoute = false;
    _tripNotes = null;
    _maxAltitude = null;
    _previous = Duration.zero;
    _resetProgress();
    notifyListeners();
  }

  Future<void> startOrResume() => _enqueue(() async {
        if (recording) return;
        if (!_restored || !reliable) {
          if (_subscription == null) await _listen();
          notifyListeners();
          throw StateError(
              issue?.message ?? 'Chờ GPS chính xác trong phạm vi 50 m.');
        }
        final resume = paused;
        final first = _point(fix!, resume ? _segment + 1 : 0);
        final id = await _trips.db.transaction(() async {
          final id = resume
              ? tripId!
              : (await _trips.createTrip(
                  name: route?.name ??
                      'Trekking ${_now().toLocal().toString().substring(0, 16)}',
                  notes: simulatedTime == null ? 'Track GPS thực' : 'Mô phỏng',
                ))
                  .id;
          await _store.saveTrackPoint(tripId: id, point: first);
          return id;
        });
        if (!resume) {
          deviations = 0;
          hasJoinedRoute = false;
          _tripNotes = simulatedTime == null ? "Track GPS thực" : "Mô phỏng";
          points.clear();
          segments.clear();
          _lastSaved = null;
          _maxAltitude = null;
          distanceKm = 0;
          _previous = Duration.zero;
          _resetProgress();
        }
        tripId = id;
        _append(first);
        finished = false;
        _origin = simulatedTime?.call() ?? Duration.zero;
        recording = true;
        _follow(first.toLatLng(), first.accuracy!);
        _watch
          ..reset()
          ..start();
        await _listen();
        if (_subscription == null) {
          _pause();
          notifyListeners();
          throw StateError(
              issue?.message ?? 'Không mở được GPS. Chuyến đã tạm dừng.');
        }
        notifyListeners();
      });

  Future<void> _checkpoint(double km, double? peak) => _trips.updateTrip(
      id: tripId!,
      notes:
          "${_tripNotes?.isNotEmpty == true ? _tripNotes : 'Track GPS thực'} · Lệch tuyến $deviations lần",
      totalDistanceKm: km,
      maxAltitude: peak,
      elapsedSeconds: elapsed.inSeconds);

  void _pause() {
    _watch.stop();
    _previous = elapsed;
    _watch.reset();
    recording = false;
    monitor.reset();
  }

  Future<void> pause({bool finish = false}) => _enqueue(() async {
        if (!active || (!recording && !finish)) return;
        await _trips.db.transaction(() async {
          await _checkpoint(distanceKm, _maxAltitude);
          if (finish) await _trips.endTrip(tripId!);
        });
        _pause();
        finished = finish;
        if (_attached) {
          await _listen();
        } else {
          await _stop();
        }
        notifyListeners();
      });
}
