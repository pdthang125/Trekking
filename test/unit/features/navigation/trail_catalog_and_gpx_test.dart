import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:trekguard_ai/features/navigation/data/datasources/offline_tile_store.dart';
import 'package:trekguard_ai/features/navigation/domain/gpx_route.dart';
import 'package:trekguard_ai/features/navigation/domain/trail_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('OfflineTileStore uses live OSM default tile server and valid pack sizes', () {
    expect(
      OfflineTileStore.tileServerTemplate,
      contains('tile.openstreetmap.org'),
    );
    for (final pack in OfflineTileStore.packs) {
      expect(pack.tileCount, greaterThan(0));
      expect(pack.tileCount, lessThanOrEqualTo(2500));
    }
  });

  test('Bundled Da Nang - Central trails load and parse GPX with elevation', () async {
    expect(TrailCatalog.daNangCentralTrails, hasLength(3));
    for (final trail in TrailCatalog.daNangCentralTrails) {
      final route = await trail.loadGpxRoute();
      expect(route.points.length, greaterThanOrEqualTo(8));
      expect(route.distanceKm, greaterThan(0));
      expect(
        route.elevationGainMeters + route.elevationLossMeters,
        greaterThan(0),
      );
    }
  });

  test('GpxRoute.toGpxXml exports multi-segment track and waypoints cleanly', () {
    final xml = GpxRoute.toGpxXml(
      name: 'Test Segment Trip',
      segments: const [
        [
          GpxRoutePoint(position: LatLng(16.1189, 108.2782), elevationMeters: 420),
          GpxRoutePoint(position: LatLng(16.1200, 108.2794), elevationMeters: 460),
        ],
        [
          GpxRoutePoint(position: LatLng(16.1221, 108.2822), elevationMeters: 520),
          GpxRoutePoint(position: LatLng(16.1243, 108.2853), elevationMeters: 580),
        ],
      ],
      waypoints: const [
        (
          position: LatLng(16.1200, 108.2794),
          name: 'Đỉnh dốc',
          altitude: 460.0,
          note: 'Điểm nghỉ chân',
        ),
      ],
    );

    expect(xml, contains('<trkseg>'));
    expect(xml.split('<trkseg>').length - 1, 2);
    expect(xml, contains('<wpt lat="16.120000" lon="108.279400">'));
    final parsed = GpxRoute.parse(xml);
    expect(parsed.points, hasLength(4));
  });
}
