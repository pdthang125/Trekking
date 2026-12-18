import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/gpx_route.dart';
import '../../domain/trail_catalog.dart';

/// Thẻ xem trước tuyến (bước B trong hành trình) trước khi nhấn Bắt đầu dẫn đường.
class RoutePreviewCard extends StatelessWidget {
  const RoutePreviewCard({
    super.key,
    required this.title,
    required this.distanceKm,
    required this.estimatedMinutes,
    required this.elevations,
    required this.elevationGainM,
    required this.elevationLossM,
    required this.isOfflineReady,
    required this.onStartNavigation,
    required this.onClose,
    this.trailMeta,
    this.onDownloadOffline,
  });

  final String title;
  final double distanceKm;
  final int estimatedMinutes;
  final List<double> elevations;
  final int elevationGainM;
  final int elevationLossM;
  final bool isOfflineReady;
  final TrekkingTrail? trailMeta;
  final VoidCallback onStartNavigation;
  final VoidCallback? onDownloadOffline;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161C2A).withAlpha(245),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.deepPurpleAccent.withAlpha(150)),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.alt_route_rounded,
                  color: Colors.lightBlueAccent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (trailMeta != null)
                      Text(
                        '${trailMeta!.region} · ${trailMeta!.difficulty.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isOfflineReady
                              ? Icons.offline_pin_rounded
                              : Icons.cloud_off_rounded,
                          size: 13,
                          color: isOfflineReady
                              ? AppTheme.safeColor
                              : Colors.amberAccent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isOfflineReady
                              ? 'Đã có bản đồ offline'
                              : 'Chưa tải bản đồ',
                          style: TextStyle(
                            color: isOfflineReady
                                ? AppTheme.safeColor
                                : Colors.amberAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _PreviewStat(
                label: 'Quãng đường',
                value: '${distanceKm.toStringAsFixed(2)} km',
              ),
              const SizedBox(width: 8),
              _PreviewStat(
                label: 'Ước tính',
                value: '$estimatedMinutes phút',
              ),
              const SizedBox(width: 8),
              _PreviewStat(
                label: 'Cao độ',
                value: elevations.isEmpty?'Chưa có':' +${elevationGainM}m / -${elevationLossM}m',
              ),
            ],
          ),
          if (elevations.length >= 2) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 70,
              child: _ElevationSparkChart(elevations: elevations),
            ),
          ],
          if (trailMeta != null) ...[
            const SizedBox(height: 8),
            Text(
              'Lưu ý: ${trailMeta!.terrainNotes}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (!isOfflineReady && onDownloadOffline != null) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDownloadOffline,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white30),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.download_for_offline_rounded, size: 18),
                    label: const Text(
                      'Tải offline',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: onStartNavigation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.safeColor,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text(
                    'Bắt đầu đi',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewStat extends StatelessWidget {
  const _PreviewStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(10),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ElevationSparkChart extends StatelessWidget {
  const _ElevationSparkChart({required this.elevations});

  final List<double> elevations;

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[
      for (var i = 0; i < elevations.length; i++)
        FlSpot(i.toDouble(), elevations[i]),
    ];
    final minY = elevations.reduce((a, b) => a < b ? a : b);
    final maxY = elevations.reduce((a, b) => a > b ? a : b);
    final pad = (maxY - minY).abs() < 10 ? 10.0 : (maxY - minY) * 0.15;

    return LineChart(
      LineChartData(
        minY: minY - pad,
        maxY: maxY + pad,
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.lightBlueAccent,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.lightBlueAccent.withAlpha(35),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tính số phút ước tính đi bộ theo quy tắc Naismith (4 km/h + 10 phút / 100m leo dốc).
int estimateHikingMinutes(GpxRoute route) {
  final walkMins = (route.distanceKm / 4.0) * 60;
  final climbMins = (route.elevationGainMeters / 100.0) * 10;
  return (walkMins + climbMins).round().clamp(5, 999);
}
