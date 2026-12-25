import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../domain/gpx_route.dart';
import 'terrain.dart';

typedef TileDownloadProgress = void Function(int completed, int total);
typedef TileAddress = ({int z, int x, int y});

class OfflineMapPack {
  const OfflineMapPack(
      {required this.id,
      required this.name,
      required this.bounds,
      this.minZoom = 10,
      this.maxZoom = 14,
      Set<TileAddress>? corridor})
      : _corridor = corridor;

  factory OfflineMapPack.region(List<double> bounds) => OfflineMapPack(
        id: _id('region', jsonEncode(bounds)),
        name:
            'Vùng ${bounds[1].toStringAsFixed(3)}°, ${bounds[0].toStringAsFixed(3)}°',
        bounds: bounds,
      );

  factory OfflineMapPack.corridor(GpxRoute route) {
    final tiles = <TileAddress>{};
    var west = 180.0, east = -180.0, south = 90.0, north = -90.0;
    for (final segment in route.segments) {
      for (var i = 0; i < segment.length; i++) {
        final a = segment[math.max(0, i - 1)], b = segment[i];
        west = math.min(west, b.longitude);
        east = math.max(east, b.longitude);
        south = math.min(south, b.latitude);
        north = math.max(north, b.latitude);
        if (east - west > 180 || south < -85 || north > 85) {
          throw const FormatException('Tuyến vượt phạm vi bản đồ.');
        }
        // Cover each short subsegment plus at least 500 m on each side,
        // including the interior of long GPX legs with sparse vertices.
        final steps = math.max(1, (const Distance()(a, b) / 400).ceil());
        for (var k = 0; k <= steps; k++) {
          final lat = a.latitude + (b.latitude - a.latitude) * k / steps;
          final lon = a.longitude + (b.longitude - a.longitude) * k / steps;
          const dy = 710 / 110000;
          final dx = dy / math.cos(lat * math.pi / 180);
          _addBounds(tiles, [lon - dx, lat - dy, lon + dx, lat + dy], 10, 14);
        }
      }
    }
    return OfflineMapPack(
        id: _id('route', jsonEncode(_encode(tiles))),
        name: 'Hành lang · ${route.name}',
        bounds: [west, south, east, north],
        corridor: tiles);
  }

  static String _id(String type, String value) =>
      '${type}_${const Uuid().v5(Namespace.url.value, value)}';
  static const limit = 2500;
  final String id;
  final String name;
  final List<double> bounds;
  final int minZoom;
  final int maxZoom;
  final Set<TileAddress>? _corridor;
  Set<TileAddress> get tiles {
    if (_corridor != null) return _corridor;
    final result = <TileAddress>{};
    _addBounds(result, bounds, minZoom, maxZoom);
    return result;
  }

  bool covers(Iterable<LatLng> points) {
    if (points.isEmpty) return false;
    final available = tiles;
    final size = 1 << maxZoom;
    return points.every((point) {
      if (!point.latitude.isFinite ||
          !point.longitude.isFinite ||
          point.latitude.abs() > 85.0511 ||
          point.longitude.abs() > 180) return false;
      return available.contains((
        z: maxZoom,
        x: _x(point.longitude, size),
        y: _y(point.latitude, size)
      ));
    });
  }

  static int _x(double lon, int size) =>
      ((lon + 180) / 360 * size).floor().clamp(0, size - 1);
  static int _y(double lat, int size) {
    final rad = lat * math.pi / 180;
    return ((1 - math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) /
            2 *
            size)
        .floor()
        .clamp(0, size - 1);
  }

  int get tileCount => tiles.length;
  static void _addBounds(
      Set<TileAddress> result, List<double> bounds, int min, int max) {
    if (bounds[0] > bounds[2] ||
        bounds[1] > bounds[3] ||
        bounds[0] < -180 ||
        bounds[2] > 180 ||
        bounds[1] < -85.0511 ||
        bounds[3] > 85.0511) {
      throw const FormatException('Vùng nằm ngoài phạm vi hỗ trợ.');
    }
    for (var z = max; z >= min; z--) {
      final size = 1 << z;
      final x1 = _x(bounds[0], size),
          x2 = _x(bounds[2], size),
          y1 = _y(bounds[3], size),
          y2 = _y(bounds[1], size);
      for (var tx = x1; tx <= x2; tx++) {
        for (var ty = y1; ty <= y2; ty++) {
          result.add((z: z, x: tx, y: ty));
          if (result.length > limit)
            throw const FormatException(
                'Quá 2.500 tile. Hãy thu nhỏ vùng tải.');
        }
      }
    }
  }

  static List<List<int>> _encode(Set<TileAddress> tiles) => [
        for (final t in tiles) [t.z, t.x, t.y]
      ];
  String serialize() => jsonEncode({
        'name': name,
        'bounds': bounds,
        if (_corridor != null) 'tiles': _encode(_corridor)
      });
  factory OfflineMapPack.read(String id, String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final tiles = json['tiles'] as List?;
    return OfflineMapPack(
        id: id,
        name: json['name'] as String,
        bounds: (json['bounds'] as List).cast<double>(),
        corridor: tiles == null
            ? null
            : {
                for (final t in tiles.cast<List<dynamic>>())
                  (z: t[0] as int, x: t[1] as int, y: t[2] as int),
              });
  }
}

class OfflineTileStore {
  OfflineTileStore({Dio? dio, Directory? directory})
      : _directory = directory,
        _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 20),
              headers: const {
                'User-Agent': 'TrekGuard/1.0 (com.example.trekguard_ai)'
              },
            ));
  static const packs = [
    OfflineMapPack(
        id: 'da_nang',
        name: 'Đà Nẵng & Sơn Trà',
        bounds: [108.00, 15.90, 108.32, 16.25]),
    OfflineMapPack(
        id: 'ba_na',
        name: 'Bà Nà – Núi Chúa',
        bounds: [107.92, 15.95, 108.12, 16.12]),
    OfflineMapPack(
        id: 'hai_van',
        name: 'Đèo Hải Vân',
        bounds: [107.98, 16.15, 108.20, 16.32]),
  ];
  // Public OSM is for interactive viewing only. Never use it for prefetch.
  static const tileServerTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const terrainTemplate =
      'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png';
  final Dio _dio;
  final Directory? _directory;
  Future<Directory> get root async {
    final dir = _directory ??
        Directory(
            '${(await getApplicationSupportDirectory()).path}/offline_map_tiles/terrain');
    return dir.create(recursive: true);
  }

  static bool _valid(String id) => RegExp(r'^[a-z0-9_-]+$').hasMatch(id);
  Future<Directory> _dir(String id) async {
    if (!_valid(id)) throw ArgumentError.value(id);
    return Directory('${(await root).path}/$id');
  }

  Future<List<OfflineMapPack>> allPacks() async {
    final result = packs.toList();
    await for (final dir in (await root).list(followLinks: false)) {
      if (dir is! Directory) continue;
      final id = dir.uri.pathSegments.where((p) => p.isNotEmpty).last;
      if (!_valid(id) || result.any((p) => p.id == id)) continue;
      final file = File('${dir.path}/pack.json');
      if (!await file.exists()) continue;
      try {
        result.add(OfflineMapPack.read(id, await file.readAsString()));
      } on Object catch (_) {
        // A crash while writing a manifest must not break other regions.
        continue;
      }
    }
    return result;
  }

  Future<int> packSizeBytes(String id) async {
    final dir = await _dir(id);
    if (!await dir.exists()) return 0;
    var size = 0;
    await for (final f in dir.list(recursive: true, followLinks: false)) {
      if (f is File) size += await f.length();
    }
    return size;
  }

  Future<bool> isPackAvailable(String id) async {
    final marker = File('${(await _dir(id)).path}/.complete');
    if (!await marker.exists()) return false;
    final builtIn = packs.where((p) => p.id == id).firstOrNull;
    if (builtIn != null) {
      final recorded = int.tryParse((await marker.readAsString()).trim());
      if (recorded != builtIn.tileCount) return false;
    }
    return true;
  }
  Future<List<OfflineMapPack>> availablePacks() async => [
        for (final pack in await allPacks())
          if (await isPackAvailable(pack.id)) pack,
      ];
  Future<void> deletePack(String id) async {
    final dir = await _dir(id);
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  static final ValueNotifier<double?> daNangPreloadProgress =
      ValueNotifier<double?>(null);
  static CancelToken? _daNangPreloadToken;
  static Future<void>? _daNangPreloadFuture;

  static Future<void> cancelDaNangPreload() async {
    final token = _daNangPreloadToken;
    final future = _daNangPreloadFuture;
    if (token != null && !token.isCancelled) {
      token.cancel('Manual download requested');
    }
    if (future != null) {
      try {
        await future;
      } catch (_) {
        // Preload errors are expected when cancelled.
      }
    }
    _daNangPreloadToken = null;
    _daNangPreloadFuture = null;
    daNangPreloadProgress.value = null;
  }

  static Future<void> ensureDaNangPreloaded() {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return Future<void>.value();
    }
    if (_daNangPreloadFuture != null) return _daNangPreloadFuture!;
    final token = CancelToken();
    _daNangPreloadToken = token;
    final future = () async {
      final store = OfflineTileStore();
      try {
        final pack = packs.firstWhere((p) => p.id == 'da_nang');
        if (await store.isPackAvailable(pack.id)) return;
        daNangPreloadProgress.value = 0;
        await store.downloadPack(
          pack,
          cancelToken: token,
          onProgress: (done, total) {
            if (!token.isCancelled && total > 0) {
              daNangPreloadProgress.value = done / total;
            }
          },
        );
      } catch (e) {
        if (!token.isCancelled) {
          debugPrint('Preload Da Nang offline pack skipped: $e');
        }
      } finally {
        store.dispose();
        if (identical(_daNangPreloadToken, token)) {
          _daNangPreloadToken = null;
          _daNangPreloadFuture = null;
          daNangPreloadProgress.value = null;
        }
      }
    }();
    _daNangPreloadFuture = future;
    return future;
  }

  Future<Response<List<int>>> _fetchTileWithRetry(
    String url,
    CancelToken cancelToken,
  ) async {
    const delays = [Duration(milliseconds: 300), Duration(milliseconds: 800)];
    for (var attempt = 0;; attempt++) {
      try {
        final response = await _dio.get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
          cancelToken: cancelToken,
        );
        final status = response.statusCode ?? 0;
        final data = response.data;
        if (status != 200 || data == null || data.isEmpty) {
          throw FormatException('Tile không hợp lệ (HTTP $status).');
        }
        return response;
      } on DioException catch (e) {
        final code = e.response?.statusCode;
        final transient = !cancelToken.isCancelled &&
            e.type != DioExceptionType.cancel &&
            (code == null || code >= 500 || code == 429);
        if (!transient || attempt >= delays.length) rethrow;
        await Future<void>.delayed(delays[attempt]);
      }
    }
  }

  Future<void> downloadPack(OfflineMapPack pack,
      {required CancelToken cancelToken,
      required TileDownloadProgress onProgress}) async {
    if (pack.id == 'da_nang' &&
        _daNangPreloadToken != null &&
        !identical(cancelToken, _daNangPreloadToken)) {
      await cancelDaNangPreload();
    }
    final tiles = pack.tiles.toList();
    if (tiles.isEmpty) throw const FormatException('Vùng trống');
    final dir = await _dir(pack.id);
    await dir.create(recursive: true);
    final marker = File('${dir.path}/.complete');
    if (await marker.exists()) await marker.delete();
    await File('${dir.path}/pack.json')
        .writeAsString(pack.serialize(), flush: true);
    var done = 0;
    void check() {
      if (cancelToken.isCancelled) throw cancelToken.cancelError!;
    }

    for (var i = 0; i < tiles.length; i += 3) {
      check();
      await Future.wait(tiles.skip(i).take(3).map((t) async {
        final file = File('${dir.path}/${t.z}/${t.x}/${t.y}.png');
        if (!await file.exists() || await file.length() == 0) {
          final url = terrainTemplate
              .replaceAll('{z}', '${t.z}')
              .replaceAll('{x}', '${t.x}')
              .replaceAll('{y}', '${t.y}');
          final response = await _fetchTileWithRetry(url, cancelToken);
          check();
          final png =
              await terrainPng(Uint8List.fromList(response.data!), t.z, t.y);
          await file.parent.create(recursive: true);
          final tmp =
              File('${file.path}.${identityHashCode(cancelToken)}.part');
          try {
            await tmp.writeAsBytes(png, flush: true);
            await tmp.rename(file.path);
          } catch (_) {
            if (await tmp.exists()) {
              try {
                await tmp.delete();
              } catch (_) {}
            }
            rethrow;
          }
        }
        check();
        onProgress(++done, tiles.length);
      }));
    }
    check();
    await marker.writeAsString('${tiles.length}', flush: true);
  }

  void dispose() => _dio.close(force: true);
}
