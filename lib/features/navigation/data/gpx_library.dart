import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/gpx_route.dart';

typedef SavedRoute = ({
  String id,
  String name,
  double km,
  int count,
  bool selected
});

/// Imported routes are local and independent of GPS recordings.
/// Only load geometry when opening one route.
class GpxLibrary {
  GpxLibrary(this.db);
  final AppDatabase db;
  Future<void>? _opening;
  Future<void> _ready() async {
    try {
      await (_opening ??= _open());
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  Future<void> _open() async {
    await db.customStatement('''
      CREATE TABLE IF NOT EXISTS saved_gpx (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        distance_km REAL NOT NULL,
        point_count INTEGER NOT NULL,
        geometry TEXT NOT NULL,
        selected INTEGER NOT NULL DEFAULT 0
      )''');
    final prefs = await SharedPreferences.getInstance();
    final old = prefs.getString('offline_gpx_route');
    if (old == null) return;
    GpxRoute legacy;
    try {
      final map = jsonDecode(old) as Map<String, dynamic>;
      legacy = GpxRoute(name: map['name'] as String, points: [
        for (final p in map['points'] as List)
          GpxRoutePoint(
              position: LatLng(
                  (p['lat'] as num).toDouble(), (p['lon'] as num).toDouble()),
              elevationMeters: (p['elevation'] as num?)?.toDouble(),
              segmentIndex: p['segment'] as int? ?? 0)
      ]);
      if (!legacy.segments.any((s) => s.length >= 2)) return;
    } catch (_) {
      // Keep unreadable legacy data untouched. Other imports still work.
      return;
    }
    final row = await compute(_prepare, legacy);
    await db.transaction(() async {
      await _insert(row);
      await db.customStatement(
          'UPDATE saved_gpx SET selected=1 WHERE id=? AND NOT EXISTS(SELECT 1 FROM saved_gpx WHERE selected=1)',
          [row.id]);
    });
    await prefs.remove('offline_gpx_route');
  }

  Future<List<SavedRoute>> list() async {
    await _ready();
    final rows = await db
        .customSelect(
            'SELECT id,name,distance_km,point_count,selected FROM saved_gpx ORDER BY selected DESC,rowid DESC')
        .get();
    return [
      for (final r in rows)
        (
          id: r.read<String>('id'),
          name: r.read<String>('name'),
          km: r.read<double>('distance_km'),
          count: r.read<int>('point_count'),
          selected: r.read<int>('selected') == 1
        )
    ];
  }

  Future<void> _insert(_PreparedRoute r) => db.customStatement(
      'INSERT OR IGNORE INTO saved_gpx(id,name,distance_km,point_count,geometry) VALUES(?,?,?,?,?)',
      [r.id, r.name, r.km, r.count, r.geometry]);

  Future<String> save(GpxRoute route) async {
    await _ready();
    final row = await compute(_prepare, route);
    await _insert(row);
    return row.id;
  }

  Future<String> importFile(List<int> bytes, String filename) async {
    await _ready();
    final row = await compute(_parse, (bytes, filename));
    await _insert(row);
    return row.id;
  }

  Future<GpxRoute?> current() async {
    await _ready();
    final row = await db
        .customSelect(
            'SELECT name,geometry FROM saved_gpx WHERE selected=1 LIMIT 1')
        .getSingleOrNull();
    return row == null
        ? null
        : compute(
            _decode, (row.read<String>('name'), row.read<String>('geometry')));
  }

  Future<GpxRoute> select(String id) async {
    await _ready();
    final row = await db.customSelect(
        'SELECT name,geometry FROM saved_gpx WHERE id=?',
        variables: [Variable.withString(id)]).getSingle();
    final route = await compute(
        _decode, (row.read<String>('name'), row.read<String>('geometry')));
    await db.transaction(() async {
      await clear();
      final changed = await db.customUpdate(
          'UPDATE saved_gpx SET selected=1 WHERE id=?',
          variables: [Variable.withString(id)]);
      if (changed == 0) throw StateError('Tuyến đã bị xóa.');
    });
    return route;
  }

  Future<void> clear() async {
    await _ready();
    await db
        .customStatement('UPDATE saved_gpx SET selected=0 WHERE selected=1');
  }

  Future<void> rename(String id, String name) async {
    await _ready();
    if (name.trim().isEmpty) throw ArgumentError('Tên trống');
    await db.customStatement(
        'UPDATE saved_gpx SET name=? WHERE id=?', [name.trim(), id]);
  }

  Future<void> delete(String id) async {
    await _ready();
    await db.customStatement('DELETE FROM saved_gpx WHERE id=?', [id]);
  }
}

typedef _PreparedRoute = ({
  String id,
  String name,
  double km,
  int count,
  String geometry
});
_PreparedRoute _parse((List<int>, String) file) => _prepare(
    GpxRoute.parse(GpxRoute.decodeBytes(file.$1), fallbackName: file.$2));
_PreparedRoute _prepare(GpxRoute r) {
  if (!r.segments.any((s) => s.length >= 2))
    throw const FormatException('Cần hai điểm cùng đoạn');
  final geometry = jsonEncode([
    for (final p in r.points)
      [
        p.position.latitude,
        p.position.longitude,
        p.elevationMeters,
        p.segmentIndex
      ]
  ]);
  return (
    id: const Uuid().v5(Namespace.url.value, '${r.name}|$geometry'),
    name: r.name,
    km: r.distanceKm,
    count: r.points.length,
    geometry: geometry
  );
}

GpxRoute _decode((String, String) row) => GpxRoute(name: row.$1, points: [
      for (final p in jsonDecode(row.$2) as List)
        GpxRoutePoint(
            position:
                LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()),
            elevationMeters: (p[2] as num?)?.toDouble(),
            segmentIndex: p[3] as int)
    ]);
