import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import 'gpx_route.dart';

enum TrailDifficulty {
  easy('Dễ'),
  moderate('Trung bình'),
  hard('Khó');

  const TrailDifficulty(this.label);
  final String label;
}

/// Thông tin một tuyến trekking trong danh mục Đà Nẵng – Miền Trung.
class TrekkingTrail {
  const TrekkingTrail({
    required this.id,
    required this.name,
    required this.region,
    required this.assetPath,
    required this.offlinePackId,
    required this.trailhead,
    required this.trailheadName,
    required this.distanceKm,
    required this.estimatedMinutes,
    required this.elevationGainM,
    required this.elevationLossM,
    required this.difficulty,
    required this.surfaceType,
    required this.terrainNotes,
    required this.lastUpdated,
  });

  final String id;
  final String name;
  final String region;
  final String assetPath;
  final String offlinePackId;
  final LatLng trailhead;
  final String trailheadName;
  final double distanceKm;
  final int estimatedMinutes;
  final int elevationGainM;
  final int elevationLossM;
  final TrailDifficulty difficulty;
  final String surfaceType;
  final String terrainNotes;
  final String lastUpdated;

  /// Khoảng cách đường chim bay từ vị trí người dùng đến điểm vào tuyến (km).
  double distanceFromUserKm(LatLng userPosition) {
    const distance = Distance();
    return distance.as(LengthUnit.Kilometer, userPosition, trailhead);
  }

  /// Tải và phân tích GPX gốc đóng gói sẵn trong ứng dụng (hoạt động 100% offline).
  Future<GpxRoute> loadGpxRoute() async {
    final xml = await rootBundle.loadString(assetPath);
    return GpxRoute.parse(xml, fallbackName: name);
  }
}

/// Danh mục tuyến trekking tham khảo tại Đà Nẵng – Miền Trung.
class TrailCatalog {
  TrailCatalog._();

  static const List<TrekkingTrail> daNangCentralTrails = [
    TrekkingTrail(
      id: 'son_tra_ban_co',
      name: 'Trạm Canh Gác Sơn Trà – Đỉnh Bàn Cờ',
      region: 'Sơn Trà, Đà Nẵng',
      assetPath: 'assets/maps/trails/son_tra_ban_co.gpx',
      offlinePackId: 'da_nang',
      trailhead: LatLng(16.119579, 108.248682),
      trailheadName: 'Trạm Canh Gác bán đảo Sơn Trà',
      distanceKm: 6.13,
      estimatedMinutes: 120,
      elevationGainM: 0,
      elevationLossM: 0,
      difficulty: TrailDifficulty.easy,
      surfaceType: 'Đường bộ Sơn Trà (hình học tuyến OSM)',
      terrainNotes:
          'Tuyến tham khảo theo đường bộ từ trạm gác đến điểm gần Đỉnh Bàn Cờ. Kiểm tra quy định và tình trạng tuyến tại trạm gác trước khi đi thực tế.',
      lastUpdated: '2026-12-19',
    ),
    TrekkingTrail(
      id: 'hai_van_quan',
      name: 'Hải Vân Quan – Đường đèo Hải Vân Bắc',
      region: 'Đèo Hải Vân, Đà Nẵng – Huế',
      assetPath: 'assets/maps/trails/hai_van_quan.gpx',
      offlinePackId: 'hai_van',
      trailhead: LatLng(16.188459, 108.131115),
      trailheadName: 'Cổng Hải Vân Quan',
      distanceKm: 5.30,
      estimatedMinutes: 88,
      elevationGainM: 86,
      elevationLossM: 356,
      difficulty: TrailDifficulty.moderate,
      surfaceType: 'Đường đèo Hải Vân (hình học OSM + cao độ DEM)',
      terrainNotes:
          'Cung đường đèo uốn lượn từ Cổng Hải Vân Quan hướng về Ga Hải Vân Bắc. Sương mù dày sáng sớm, chú ý an toàn khi có xe.',
      lastUpdated: '2026-12-25',
    ),
    TrekkingTrail(
      id: 'ba_na_suoi_mo',
      name: 'Suối Mơ – Cung đường núi Bà Nà',
      region: 'Hòa Vang, Đà Nẵng',
      assetPath: 'assets/maps/trails/ba_na_suoi_mo.gpx',
      offlinePackId: 'ba_na',
      trailhead: LatLng(16.010919, 108.039052),
      trailheadName: 'Bãi đá Suối Mơ',
      distanceKm: 17.14,
      estimatedMinutes: 297,
      elevationGainM: 402,
      elevationLossM: 269,
      difficulty: TrailDifficulty.hard,
      surfaceType: 'Đường núi uốn lượn (hình học OSM + cao độ DEM)',
      terrainNotes:
          'Cung đường dài nhiều dốc và khúc cua quanh chân núi Bà Nà. Chuẩn bị đủ nước, áo mưa và đèn pin trước khi đi.',
      lastUpdated: '2026-12-25',
    ),
  ];
}
