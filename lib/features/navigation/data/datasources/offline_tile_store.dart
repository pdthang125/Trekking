import 'dart:math' as math;
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

typedef TileDownloadProgress = void Function(int completed, int total);

class OfflineMapPack {
  const OfflineMapPack({
    required this.id,
    required this.name,
    required this.bounds,
    required this.minZoom,
    required this.maxZoom,
  });

  final String id;
  final String name;
  // west, south, east, north
  final List<double> bounds;
  final int minZoom;
  final int maxZoom;

  int get tileCount {
    var count = 0;
    for (var zoom = minZoom; zoom <= maxZoom; zoom++) {
      final west = _x(bounds[0], zoom);
      final east = _x(bounds[2], zoom);
      final north = _y(bounds[3], zoom);
      final south = _y(bounds[1], zoom);
      count += (east - west + 1) * (south - north + 1);
    }
    return count;
  }

  static int _x(double longitude, int zoom) =>
      (((longitude + 180) / 360) * (1 << zoom)).floor();

  static int _y(double latitude, int zoom) {
    final lat = latitude.clamp(-85.0511, 85.0511) * math.pi / 180;
    final mercator = math.log(math.tan(lat) + 1 / math.cos(lat));
    return ((1 - mercator / math.pi) / 2 * (1 << zoom)).floor();
  }
}

class OfflineTileStore {
  OfflineTileStore({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
                headers: const {
                  'User-Agent': 'TrekGuard/1.0 (com.vku.trekguard)',
                },
              ),
            );

  static const List<OfflineMapPack> packs = [
    OfflineMapPack(
      id: 'da_nang',
      name: 'Đà Nẵng & Sơn Trà',
      bounds: [108.00, 15.95, 108.32, 16.25],
      minZoom: 10,
      maxZoom: 15,
    ),
    OfflineMapPack(
      id: 'ba_na',
      name: 'Bà Nà – Núi Chúa',
      bounds: [107.92, 15.95, 108.12, 16.12],
      minZoom: 10,
      maxZoom: 15,
    ),
    OfflineMapPack(
      id: 'hai_van',
      name: 'Đèo Hải Vân',
      bounds: [107.98, 16.15, 108.20, 16.32],
      minZoom: 10,
      maxZoom: 15,
    ),
  ];

  static const tileServerTemplate = String.fromEnvironment(
    'MAP_TILE_SERVER_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  static const fallbackTileServerTemplate =
      'https://a.tile.opentopomap.org/{z}/{x}/{y}.png';

  final Dio _dio;

  Future<Directory> get root async {
    final app = await getApplicationSupportDirectory();
    final directory = Directory('${app.path}/offline_map_tiles/osm');
    await directory.create(recursive: true);
    return directory;
  }

  Future<int> packSizeBytes(String packId) async {
    final dir = Directory('${(await root).path}/$packId');
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  Future<bool> isPackAvailable(String packId) async =>
      await File('${(await root).path}/$packId/.complete').exists();

  Future<List<OfflineMapPack>> availablePacks() async {
    final available = <OfflineMapPack>[];
    for (final pack in packs) {
      if (await isPackAvailable(pack.id)) available.add(pack);
    }
    return available;
  }

  Future<int> totalSizeBytes() async {
    var total = 0;
    for (final pack in packs) {
      total += await packSizeBytes(pack.id);
    }
    return total;
  }

  Future<void> deletePack(String packId) async {
    final directory = Directory('${(await root).path}/$packId');
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  Future<void> downloadPack(
    OfflineMapPack pack, {
    required CancelToken cancelToken,
    required TileDownloadProgress onProgress,
  }) async {
    final rootDirectory = await root;
    final packDirectory = Directory('${rootDirectory.path}/${pack.id}');
    await packDirectory.create(recursive: true);
    final completionMarker = File('${packDirectory.path}/.complete');
    if (await completionMarker.exists()) await completionMarker.delete();
    final tiles = <({int z, int x, int y})>[];
    for (var z = pack.minZoom; z <= pack.maxZoom; z++) {
      final minX = OfflineMapPack._x(pack.bounds[0], z);
      final maxX = OfflineMapPack._x(pack.bounds[2], z);
      final minY = OfflineMapPack._y(pack.bounds[3], z);
      final maxY = OfflineMapPack._y(pack.bounds[1], z);
      for (var x = minX; x <= maxX; x++) {
        for (var y = minY; y <= maxY; y++) {
          tiles.add((z: z, x: x, y: y));
        }
      }
    }

    var completed = 0;
    var failed = 0;
    const batchSize = 6;
    for (var i = 0; i < tiles.length; i += batchSize) {
      if (cancelToken.isCancelled) break;
      final end = math.min(i + batchSize, tiles.length);
      final batch = tiles.sublist(i, end);
      await Future.wait(
        batch.map((tile) async {
          if (cancelToken.isCancelled) return;
          final file =
              File('${packDirectory.path}/${tile.z}/${tile.x}/${tile.y}.png');
          if (!await file.exists()) {
            await file.parent.create(recursive: true);
            final bytes = await _fetchTileBytes(
              tile.z,
              tile.x,
              tile.y,
              cancelToken: cancelToken,
            );
            if (bytes != null && bytes.isNotEmpty) {
              await file.writeAsBytes(bytes, flush: false);
            } else {
              failed++;
            }
          }
          completed++;
          if (completed % 10 == 0 || completed == tiles.length) {
            onProgress(completed, tiles.length);
          }
        }),
      );
    }
    if (cancelToken.isCancelled) {
      throw DioException.requestCancelled(
        requestOptions: RequestOptions(path: 'offline-map-download'),
        reason: 'Người dùng đã hủy tải bản đồ.',
      );
    }
    if (tiles.isNotEmpty && failed > (tiles.length * 0.15).ceil()) {
      throw DioException(
        requestOptions: RequestOptions(path: tileServerTemplate),
        message: 'Quá nhiều tile tải thất bại ($failed/${tiles.length}). '
            'Vui lòng kiểm tra kết nối mạng.',
      );
    }
    await completionMarker.writeAsString(
      DateTime.now().toUtc().toIso8601String(),
      flush: true,
    );
  }

  Future<List<int>?> _fetchTileBytes(
    int z,
    int x,
    int y, {
    required CancelToken cancelToken,
  }) async {
    final templates = [tileServerTemplate, fallbackTileServerTemplate];
    for (final template in templates) {
      if (cancelToken.isCancelled) return null;
      final url = template
          .replaceAll('{z}', '$z')
          .replaceAll('{x}', '$x')
          .replaceAll('{y}', '$y');
      try {
        final response = await _dio.get<List<int>>(
          url,
          options: Options(
            responseType: ResponseType.bytes,
            headers: const {'User-Agent': 'TrekGuard/1.0 (com.vku.trekguard)'},
          ),
          cancelToken: cancelToken,
        );
        final bytes = response.data;
        if (bytes != null && bytes.isNotEmpty) return bytes;
      } on DioException catch (e) {
        if (CancelToken.isCancel(e)) rethrow;
      } catch (_) {}
    }
    return null;
  }

  void dispose() => _dio.close();
}
