import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// Trail overview with a mock elevation profile and waypoint timeline.
class TrailPage extends StatelessWidget {
  /// Creates the trail overview page.
  const TrailPage({super.key});

  static const double _distanceKm = 8.4;

  // Mock track from 0 to 8.4 km. The final point is the summit.
  static const List<FlSpot> _altitudeData = [
    FlSpot(0, 1200),
    FlSpot(0.84, 1380),
    FlSpot(1.68, 1520),
    FlSpot(2.52, 1650),
    FlSpot(3.36, 1800),
    FlSpot(4.2, 1920),
    FlSpot(5.04, 2100),
    FlSpot(5.88, 2350),
    FlSpot(6.72, 2500),
    FlSpot(7.56, 2750),
    FlSpot(_distanceKm, 3143),
  ];

  static const List<_TrailWaypoint> _waypoints = [
    _TrailWaypoint(
      name: 'Điểm xuất phát',
      type: _WaypointType.start,
      altitudeMeters: 1200,
      time: '07:00',
    ),
    _TrailWaypoint(
      name: 'Trạm nghỉ 1',
      type: _WaypointType.rest,
      altitudeMeters: 1800,
      time: '09:30',
    ),
    _TrailWaypoint(
      name: 'Đỉnh Fansipan',
      type: _WaypointType.finish,
      altitudeMeters: 3143,
      time: '13:20',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lowestPoint = _altitudeData.reduce(
      (a, b) => a.y <= b.y ? a : b,
    );
    final highestPoint = _altitudeData.reduce(
      (a, b) => a.y >= b.y ? a : b,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lộ trình & độ cao'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionHeading(
                title: 'Tổng quan chuyến đi',
                subtitle: 'Tóm tắt hành trình trekking của bạn',
              ),
              const SizedBox(height: 12),
              const _StatsSection(),
              const SizedBox(height: 28),
              _SectionHeading(
                title: 'Địa hình hành trình',
                subtitle: 'Chạm vào biểu đồ để xem khoảng cách và độ cao',
                trailing: Icon(
                  Icons.show_chart_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              _ElevationCard(
                lowestPoint: lowestPoint,
                highestPoint: highestPoint,
              ),
              const SizedBox(height: 28),
              _SectionHeading(
                title: 'Các điểm mốc',
                subtitle: '${_waypoints.length} điểm trên hành trình',
                trailing: Icon(
                  Icons.route_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              const _WaypointTimeline(waypoints: _waypoints),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsSection extends StatelessWidget {
  const _StatsSection();

  @override
  Widget build(BuildContext context) {
    final metrics = [
      const _TrailMetric(
        label: 'Khoảng cách',
        value: '8.4 km',
        icon: Icons.straighten_rounded,
        colorRole: _MetricColor.primary,
      ),
      const _TrailMetric(
        label: 'Độ cao tối đa',
        value: '3,143 m',
        icon: Icons.terrain_rounded,
        colorRole: _MetricColor.tertiary,
      ),
      const _TrailMetric(
        label: 'Thời gian',
        value: '6h 20p',
        icon: Icons.timer_rounded,
        colorRole: _MetricColor.secondary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 360) {
          return Column(
            children: [
              for (final metric in metrics) ...[
                _MetricCard(metric: metric, compact: true),
                if (metric != metrics.last) const SizedBox(height: 8),
              ],
            ],
          );
        }

        return Row(
          children: [
            for (var i = 0; i < metrics.length; i++) ...[
              Expanded(child: _MetricCard(metric: metrics[i])),
              if (i < metrics.length - 1) const SizedBox(width: 8),
            ],
          ],
        );
      },
    );
  }
}

enum _MetricColor { primary, secondary, tertiary }

class _TrailMetric {
  const _TrailMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.colorRole,
  });

  final String label;
  final String value;
  final IconData icon;
  final _MetricColor colorRole;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.metric, this.compact = false});

  final _TrailMetric metric;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (metric.colorRole) {
      _MetricColor.primary => theme.colorScheme.primary,
      _MetricColor.secondary => theme.colorScheme.secondary,
      _MetricColor.tertiary => theme.colorScheme.tertiary,
    };

    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: EdgeInsets.all(compact ? 12 : 10),
        child: compact
            ? Row(
                children: [
                  _MetricIcon(icon: metric.icon, color: color, size: 40),
                  const SizedBox(width: 12),
                  Expanded(child: _MetricText(metric: metric, color: color)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MetricIcon(icon: metric.icon, color: color, size: 34),
                  const SizedBox(height: 10),
                  _MetricText(metric: metric, color: color),
                ],
              ),
      ),
    );
  }
}

class _MetricIcon extends StatelessWidget {
  const _MetricIcon({
    required this.icon,
    required this.color,
    required this.size,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

class _MetricText extends StatelessWidget {
  const _MetricText({required this.metric, required this.color});

  final _TrailMetric metric;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          metric.label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            metric.value,
            maxLines: 1,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
              letterSpacing: -0.3,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

class _ElevationCard extends StatelessWidget {
  const _ElevationCard({
    required this.lowestPoint,
    required this.highestPoint,
  });

  final FlSpot lowestPoint;
  final FlSpot highestPoint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      color: colors.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 16, 16, 12),
        child: Column(
          children: [
            Row(
              children: [
                _ElevationLegend(
                  color: colors.tertiary,
                  label: 'Thấp nhất ${lowestPoint.y.round()} m',
                ),
                const SizedBox(width: 16),
                _ElevationLegend(
                  color: colors.primary,
                  label: 'Cao nhất ${highestPoint.y.round()} m',
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 220,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: TrailPage._distanceKm,
                  minY: 1000,
                  maxY: 3500,
                  gridData: FlGridData(
                    show: true,
                    drawHorizontalLine: true,
                    drawVerticalLine: true,
                    horizontalInterval: 500,
                    verticalInterval: 2.1,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: colors.outlineVariant.withAlpha(90),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                    getDrawingVerticalLine: (_) => FlLine(
                      color: colors.outlineVariant.withAlpha(45),
                      strokeWidth: 1,
                      dashArray: [3, 5],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      axisNameWidget: Text(
                        'm',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 500,
                        reservedSize: 38,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          axisSide: meta.axisSide,
                          space: 6,
                          child: Text(
                            value.toInt().toString(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Khoảng cách (km)',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      axisNameSize: 18,
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 2.1,
                        reservedSize: 26,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          axisSide: meta.axisSide,
                          space: 6,
                          child: Text(
                            value == 0 ? '0' : value.toStringAsFixed(1),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    touchSpotThreshold: 18,
                    touchTooltipData: LineTouchTooltipData(
                      tooltipRoundedRadius: 12,
                      tooltipPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      maxContentWidth: 120,
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipColor: (_) => colors.inverseSurface,
                      getTooltipItems: (spots) => spots
                          .map(
                            (spot) => LineTooltipItem(
                              '${spot.x.toStringAsFixed(1)} km\n'
                              '${spot.y.round()} m',
                              theme.textTheme.labelMedium!.copyWith(
                                color: colors.onInverseSurface,
                                fontWeight: FontWeight.w700,
                                height: 1.35,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: TrailPage._altitudeData,
                      isCurved: true,
                      curveSmoothness: 0.18,
                      preventCurveOverShooting: true,
                      gradient: LinearGradient(
                        colors: [colors.primary, colors.tertiary],
                      ),
                      barWidth: 3,
                      isStrokeCapRound: true,
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colors.primary.withAlpha(95),
                            colors.primary.withAlpha(8),
                          ],
                        ),
                      ),
                      dotData: FlDotData(
                        show: true,
                        checkToShowDot: (spot, _) =>
                            spot.x == lowestPoint.x || spot.x == highestPoint.x,
                        getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
                          radius: 5,
                          color: spot.x == highestPoint.x
                              ? colors.primary
                              : colors.tertiary,
                          strokeColor: colors.surface,
                          strokeWidth: 2.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ElevationLegend extends StatelessWidget {
  const _ElevationLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _WaypointType { start, rest, finish }

class _TrailWaypoint {
  const _TrailWaypoint({
    required this.name,
    required this.type,
    required this.altitudeMeters,
    required this.time,
  });

  final String name;
  final _WaypointType type;
  final int altitudeMeters;
  final String time;

  String get typeLabel => switch (type) {
        _WaypointType.start => 'Xuất phát',
        _WaypointType.rest => 'Nghỉ chân',
        _WaypointType.finish => 'Đích đến',
      };

  IconData get icon => switch (type) {
        _WaypointType.start => Icons.flag_rounded,
        _WaypointType.rest => Icons.local_cafe_rounded,
        _WaypointType.finish => Icons.emoji_events_rounded,
      };
}

class _WaypointTimeline extends StatelessWidget {
  const _WaypointTimeline({required this.waypoints});

  final List<_TrailWaypoint> waypoints;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < waypoints.length; index++)
          _WaypointTile(
            waypoint: waypoints[index],
            order: index + 1,
            isLast: index == waypoints.length - 1,
          ),
      ],
    );
  }
}

class _WaypointTile extends StatelessWidget {
  const _WaypointTile({
    required this.waypoint,
    required this.order,
    required this.isLast,
  });

  final _TrailWaypoint waypoint;
  final int order;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = switch (waypoint.type) {
      _WaypointType.start => colors.primary,
      _WaypointType.rest => colors.tertiary,
      _WaypointType.finish => colors.secondary,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: accent.withAlpha(32),
                  child: Text(
                    '$order',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: colors.outlineVariant.withAlpha(120),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: colors.surfaceContainerHighest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: accent.withAlpha(28),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(waypoint.icon, color: accent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            waypoint.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            waypoint.typeLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${waypoint.altitudeMeters} m',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          waypoint.time,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
