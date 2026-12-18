import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:trekguard_ai/features/navigation/data/datasources/offline_tile_store.dart';
import 'package:trekguard_ai/features/navigation/domain/gpx_route.dart';
import 'package:trekguard_ai/features/navigation/domain/off_route_monitor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('corridor covers sparse legs, excluding segment gaps', () {
    const route = GpxRoute(name: 'Path', points: [
      GpxRoutePoint(position: LatLng(16, 108)),
      GpxRoutePoint(position: LatLng(16, 108.15)),
      GpxRoutePoint(position: LatLng(16, 108.45), segmentIndex: 1),
      GpxRoutePoint(position: LatLng(16, 108.48), segmentIndex: 1),
    ]);
    final pack = OfflineMapPack.corridor(route);
    final restored = OfflineMapPack.read(pack.id, pack.serialize());
    expect(restored.tiles, pack.tiles);
    expect(
        pack.tiles.containsAll(
            OfflineMapPack.region([108.075, 16, 108.075, 16]).tiles),
        isTrue);
    final gap = OfflineMapPack.region([108.3, 16, 108.3, 16])
        .tiles
        .where((t) => t.z == 14);
    expect(pack.tiles.intersection(gap.toSet()), isEmpty);
    final match = OffRouteMonitor.nearest(
        const LatLng(16, 108.3), route.points.map((p) => p.position).toList(),
        breaks: route.breaks);
    expect(match!.meters, greaterThan(15000));
    expect(() => OfflineMapPack.region([-170, -60, 170, 60]).tileCount,
        throwsFormatException);
  });

  test(
      'partial pack is resumable, never marked complete on error, corrupt data or cancellation',
      () async {
    final directory = await Directory.systemTemp.createTemp('terrain_test');
    final dio = Dio();
    final store = OfflineTileStore(dio: dio, directory: directory);
    addTearDown(() async {
      store.dispose();
      await directory.delete(recursive: true);
    });
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const ui.Color(0xff801000), ui.BlendMode.src);
    final picture = recorder.endRecording();
    final tile = await picture.toImage(256, 256);
    final data = (await tile.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
    tile.dispose();
    picture.dispose();
    var mode = 'bad';
    final requests = <Uri>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options.uri);
      handler.resolve(Response<List<int>>(
          requestOptions: options,
          data: mode == 'bad' ? [1, 2, 3] : data,
          statusCode: 200));
    }));
    final pack = OfflineMapPack.region([108.12, 16.04, 108.12, 16.04]);
    final id = pack.id;
    expect(pack.tileCount, 5);
    await expectLater(
        store.downloadPack(pack,
            cancelToken: CancelToken(), onProgress: (_, __) {}),
        throwsA(anything));
    expect(await store.isPackAvailable(id), isFalse);
    mode = 'ok';
    final token = CancelToken();
    await expectLater(
        store.downloadPack(pack,
            cancelToken: token, onProgress: (_, __) => token.cancel()),
        throwsA(isA<DioException>()));
    expect(await store.isPackAvailable(id), isFalse);
    expect(await store.packSizeBytes(id), greaterThan(0));
    final before = requests.length;
    final progress = <int>[];
    await store.downloadPack(pack,
        cancelToken: CancelToken(),
        onProgress: (done, total) => progress.add(done));
    expect(requests.length - before, lessThan(pack.tileCount));
    expect(requests.every((uri) => uri.host == 's3.amazonaws.com'), isTrue);
    expect(progress, [1, 2, 3, 4, 5]);
    expect((await store.availablePacks()).single.id, id);
    await store.deletePack(id);
    expect(await store.packSizeBytes(id), 0);
    expect(await store.availablePacks(), isEmpty);
    await expectLater(store.deletePack('../bad'), throwsArgumentError);
  });
}
