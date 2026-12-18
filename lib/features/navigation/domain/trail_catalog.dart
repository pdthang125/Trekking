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

/// Thông tin một tuyến trekking đã kiểm tra trước trong danh mục Đà Nẵng – Miền Trung.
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

/// Danh mục tuyến trekking đã kiểm tra trước tại Đà Nẵng – Miền Trung.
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
          'Tuyến demo đi theo đường bộ từ trạm gác đến điểm gần Đỉnh Bàn Cờ. Kiểm tra quy định và tình trạng tuyến tại trạm gác trước khi đi thực tế.',
      lastUpdated: '2026-12-19',
    ),
    TrekkingTrail(
      id: 'hai_van_quan',
      name: 'Hải Vân Quan – Đường mòn Bắc Sơn',
      region: 'Đèo Hải Vân, Đà Nẵng – Huế',
      assetPath: 'assets/maps/trails/hai_van_quan.gpx',
      offlinePackId: 'hai_van',
      trailhead: LatLng(16.1885, 108.1310),
      trailheadName: 'Cổng Hải Vân Quan',
      distanceKm: 2.65,
      estimatedMinutes: 85,
      elevationGainM: 148,
      elevationLossM: 118,
      difficulty: TrailDifficulty.moderate,
      surfaceType: 'Đá tảng & đường mòn sống lưng',
      terrainNotes: 'Sương mù dày vào sáng sớm, đá trơn trượt khi trời ẩm.',
      lastUpdated: '2026-12-01',
    ),
    TrekkingTrail(
      id: 'ba_na_suoi_mo',
      name: 'Suối Mơ – Rừng nguyên sinh Bà Nà',
      region: 'Hòa Vang, Đà Nẵng',
      assetPath: 'assets/maps/trails/ba_na_suoi_mo.gpx',
      offlinePackId: 'ba_na',
      trailhead: LatLng(16.0120, 108.0340),
      trailheadName: 'Bãi đá Suối Mơ',
      distanceKm: 2.95,
      estimatedMinutes: 110,
      elevationGainM: 387,
      elevationLossM: 0,
      difficulty: TrailDifficulty.hard,
      surfaceType: 'Rễ cây, suối đá & dốc rừng',
      terrainNotes:
          'Độ ẩm cao, nhiều rêu trơn và vắt rừng; không có sóng 4G dưới tán cây.',
      lastUpdated: '2026-12-01',
    ),
  ];
}
