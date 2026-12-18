import 'dart:async';
import 'dart:ffi' show DynamicLibrary;
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trekguard_ai/core/di/injection_container.dart';
import 'package:trekguard_ai/features/navigation/presentation/pages/navigation_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sqlite3/open.dart';
import 'package:trekguard_ai/core/database/app_database.dart';
import 'package:trekguard_ai/features/navigation/data/datasources/navigation_local_datasource.dart';
import 'package:trekguard_ai/features/navigation/data/datasources/trip_local_datasource.dart';
import 'package:trekguard_ai/features/navigation/data/track_recorder.dart';
import 'package:trekguard_ai/features/navigation/domain/entities/navigation_entities.dart';
import 'package:trekguard_ai/features/navigation/domain/gpx_route.dart';

class _Device extends DeviceGps {
  final events = StreamController<Position>.broadcast(sync: true);
  bool denied = false;
  bool background = false;
  @override
  Future<void> authorize() async {
    if (denied) throw const GpsIssue('Denied');
  }

  @override
  Stream<Position> positions({required bool recording}) {
    background = recording;
    return events.stream;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows)
    open.overrideFor(
        OperatingSystem.windows, () => DynamicLibrary.open('winsqlite3.dll'));

  late AppDatabase db;
  late NavigationLocalDatasourceImpl store;
  late TripLocalDatasource trips;
  late _Device device;
  late TrackRecorder recorder;
  late DateTime now;
  late int alerts;
  void initialize() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = NavigationLocalDatasourceImpl(db);
    trips = TripLocalDatasource(db);
    device = _Device();
    now = DateTime.utc(2026, 1, 1);
    alerts = 0;
    recorder = TrackRecorder(trips, store,
        gps: device,
        now: () => now,
        alert: () async {
          alerts++;
        });
  }

  Future<void> cleanUp() async {
    await recorder.detach();
    if (recorder.recording) await recorder.pause();
    await device.events.close();
    await db.close();
  }

  void send(double longitude,
      {double lat = 0, double accuracy = 5, int age = 0}) {
    now = now.add(const Duration(seconds: 5));
    device.events.add(Position(
        longitude: longitude,
        latitude: lat,
        timestamp: now.subtract(Duration(seconds: age)),
        accuracy: accuracy,
        altitude: longitude * 10000,
        altitudeAccuracy: 1,
        heading: 0,
        headingAccuracy: 1,
        speed: 1,
        speedAccuracy: 1));
  }

  group('Track recorder', () {
    setUp(initialize);
    tearDown(cleanUp);
    test('denied, stale, invalid and inaccurate GPS never create a trip',
        () async {
      device.denied = true;
      await recorder.attach();
      expect(recorder.issue?.message, 'Denied');
      await expectLater(recorder.startOrResume(), throwsStateError);
      device.denied = false;
      await recorder.retry();
      send(1, age: 60);
      await expectLater(recorder.startOrResume(), throwsStateError);
      send(double.nan);
      await expectLater(recorder.startOrResume(), throwsStateError);
      send(1, accuracy: 80);
      await expectLater(recorder.startOrResume(), throwsStateError);
      expect(recorder.accuracy, 80);
      expect(await trips.getAllTrips(), isEmpty);
    });

    test(
        'real SQLite writes, noise filtering, background, pause, restart, resume, finish and export',
        () async {
      await recorder.attach();
      send(0);
      await recorder.startOrResume();
      final id = recorder.tripId!;
      expect(device.background, isTrue);
      expect(await store.getTrackPoints(id), hasLength(1));
      send(.00001);
      send(.01);
      send(.0001, accuracy: 40);
      send(.0001);
      await recorder.detach();
      expect(device.events.hasListener, isTrue);
      expect(await store.getTrackPoints(id), hasLength(2));
      send(.0002);
      await recorder.pause();
      expect(device.events.hasListener, isFalse);
      expect(recorder.distanceKm, closeTo(.022, 0.001));
      final recovered =
          TrackRecorder(trips, store, gps: device, now: () => now);
      await recovered.attach();
      recorder = recovered;
      expect(recorder.paused, isTrue);
      expect(recorder.points, hasLength(3));
      send(.05);
      await recorder.startOrResume();
      send(.0501);
      await recorder.pause(finish: true);
      expect(device.background, isFalse);
      expect(await trips.getActiveTrip(), isNull);
      final trip = (await trips.getTripById(id))!;
      final points = await store.getTrackPoints(id);
      expect(trip.totalDistanceKm, closeTo(.033, 0.001));
      expect(points.map((p) => p.segmentIndex), [0, 0, 0, 1, 1]);
      final xml = GpxRoute.fromRecording(trip, points, [
        WaypointEntity(
            id: '1',
            tripId: id,
            name: 'A & B',
            position: points.first,
            note: '<test>'),
        WaypointEntity(
            id: '2', tripId: 'another', name: 'PRIVATE', position: points.last),
      ]);
      expect(xml, isNot(contains('PRIVATE')));
      expect(xml, contains('A &amp; B'));
      expect(xml, contains('&lt;test&gt;'));
      final route = GpxRoute.parse(xml);
      expect(route.breaks, {3});
      expect(route.distanceKm, closeTo(.033, .001));
      expect(route.points[1].recordedAt, DateTime.utc(2026, 1, 1, 0, 0, 25));
      expect(route.points[1].elevationMeters, 1);
    });

    test('projected distance, one alert per excursion, no alerts while paused',
        () async {
      await recorder.attach();
      recorder.setRoute(GpxRoute.parse(
          '<gpx><rte><rtept lat="0" lon="0"/><rtept lat="0" lon=".01"/></rte></gpx>'));
      send(.005);
      await recorder.startOrResume();
      send(.005);
      await recorder.attach();
      expect(recorder.remainingKm, closeTo(recorder.routeKm / 2, .001));
      for (var i = 0; i < 4; i++) {
        send(.005, lat: .0004);
      }
      await recorder.detach();
      expect(alerts, 1);
      expect(recorder.monitor.match!.point.longitude, closeTo(.005, 1e-8));
      expect(recorder.monitor.match!.meters, closeTo(44, 1));
      await recorder.attach();
      await recorder.pause();
      for (var i = 0; i < 4; i++) {
        send(.005, lat: .0004);
      }
      await recorder.detach();
      expect(alerts, 1);
    });

    test('first write is atomic and a later write failure pauses the recorder',
        () async {
      await recorder.attach();
      send(0);
      const trigger =
          "CREATE TRIGGER fail BEFORE INSERT ON track_points BEGIN SELECT RAISE(ABORT, 'disk full'); END";
      await db.customStatement(trigger);
      await expectLater(recorder.startOrResume(), throwsA(anything));
      expect(await trips.getAllTrips(), isEmpty);
      await db.customStatement('DROP TRIGGER fail');
      await recorder.startOrResume();
      await db.customStatement(trigger);
      send(.0002);
      await recorder.detach();
      expect(recorder.paused, isTrue);
      expect(recorder.issue, isNotNull);
      expect(recorder.points, hasLength(1));
      expect(await store.getTrackPoints(recorder.tripId!), hasLength(1));
    });

    test('legacy simulation cannot be resumed as real data', () async {
      await trips.createTrip(name: 'demo', notes: 'MÔ PHỎNG GPX — Sơn Trà');
      await recorder.attach();
      expect(recorder.tripId, isNull);
    });

    test(
        'removing the app copy preserves the point, note, original and timestamp',
        () async {
      final dir = await Directory.systemTemp.createTemp('trek_test');
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async => dir.path);
      addTearDown(() async {
        messenger.setMockMethodCallHandler(channel, null);
        await dir.delete(recursive: true);
      });
      final file = await File('${dir.path}/test.jpg').writeAsBytes([1, 2, 3]);
      final trip = await trips.createTrip(name: 'Trail');
      final wp = await store.addWaypoint(
          tripId: trip.id,
          name: 'Camp',
          note: 'Water',
          position: GpsPoint(latitude: 0, longitude: 2, recordedAt: now),
          photoPath: file.path);
      final copy = File((await store.getWaypoints(trip.id)).single.photoPath!);
      expect(await copy.readAsBytes(), [1, 2, 3]);
      await store.removePhoto(wp.id);
      expect(await copy.exists(), isFalse);
      expect(await file.exists(), isTrue);
      final after = (await store.getAllWaypoints()).single;
      expect(after.photoPath, isNull);
      expect(after.note, 'Water');
      expect(after.position.recordedAt.toUtc(), now);
    });
  });
  testWidgets(
      'map works offline with no simulated fix and supports all recording controls',
      (tester) async {
    initialize();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    addTearDown(tester.view.reset);
    sl.registerSingleton<TrackRecorder>(recorder);
    sl.registerSingleton<NavigationLocalDatasource>(store);
    addTearDown(sl.reset);
    const compass = MethodChannel('hemanthraj/flutter_compass');
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final temp = Directory.systemTemp.createTempSync('trek_map_widget');
    addTearDown(() => temp.deleteSync(recursive: true));
    messenger.setMockMethodCallHandler(paths, (call) async => temp.path);
    addTearDown(() => messenger.setMockMethodCallHandler(paths, null));
    messenger.setMockMethodCallHandler(compass, (call) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(compass, null));
    SharedPreferences.setMockInitialValues({'use_offline_map': true});
    await tester.pumpWidget(
        MaterialApp(theme: ThemeData.dark(), home: const NavigationPage()));
    await tester.pump(const Duration(milliseconds: 150));
    for (var i = 0; i < 8 && !device.events.hasListener; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(device.events.hasListener, isTrue);
    expect(find.textContaining('MÔ PHỎNG'), findsNothing);
    expect(find.textContaining('Đang chờ GPS'), findsOneWidget);
    send(0, accuracy: 80);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('GPS yếu'), findsOneWidget);
    send(0);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('±5 m'), findsOneWidget);
    Future<void> tap(String label) async {
      final button = find.ancestor(
          of: find.text(label),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
      expect(tester.widget<ButtonStyleButton>(button).enabled, isTrue,
          reason: '$label must be enabled');
      await tester.tap(find.text(label));
      await tester.pump();
      for (var frame = 0; frame < 10; frame++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tap('Bắt đầu đi');
    expect(recorder.recording, isTrue);
    expect(device.background, isTrue);
    await tap('Tạm dừng');
    expect(recorder.paused, isTrue,
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data)
            .join(' '));
    send(.002);
    await tester.pump();
    await tap('Tiếp tục');
    await tap('Kết thúc chuyến');
    await tap('Lưu chuyến');
    expect(find.text('Xuất GPX'), findsOneWidget);
    expect(recorder.segments, hasLength(2));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    var closed = false;
    unawaited(cleanUp().then((_) {
      closed = true;
    }));
    for (var i = 0; i < 10 && !closed; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(closed, isTrue, reason: 'Close database and stream');
  }, timeout: const Timeout(Duration(seconds: 25)));
}
