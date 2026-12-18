import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../navigation/data/datasources/navigation_local_datasource.dart';
import '../../../navigation/data/datasources/trip_local_datasource.dart';
import '../../../navigation/domain/entities/navigation_entities.dart';

class TrailPage extends StatefulWidget {
  const TrailPage({super.key});

  @override
  State<TrailPage> createState() => _TrailPageState();
}

class _TrailPageState extends State<TrailPage> {
  late Future<List<_TripRecord>> _tripsFuture;

  @override
  void initState() {
    super.initState();
    _tripsFuture = _loadTrips();
  }

  Future<List<_TripRecord>> _loadTrips() async {
    final trips = await sl<TripLocalDatasource>().getAllTrips();
    final records = <_TripRecord>[];
    for (final trip in trips) {
      final points = await sl<NavigationLocalDatasource>().getTrackPoints(trip.id);
      final waypoints = await sl<NavigationLocalDatasource>().getWaypoints(trip.id);
      records.add(_TripRecord(trip: trip, points: points, waypoints: waypoints));
    }
    return records;
  }

  Future<void> _refresh() async {
    final next = _loadTrips();
    setState(() => _tripsFuture = next);
    await next;
  }

  void _showTrip(_TripRecord trip) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151B28),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              trip.trip.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _dateLabel(trip.trip.startedAt),
              style: const TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _Metric(label: 'Quãng đường', value: '${trip.distanceKm.toStringAsFixed(2)} km'),
                _Metric(label: 'Thời gian', value: _durationLabel(trip.duration)),
                _Metric(label: 'Điểm GPS', value: '${trip.points.length}'),
              ],
            ),
            if (trip.points.length >= 2) ...[
              const SizedBox(height: 18),
              const _SectionTitle(icon: Icons.route_rounded, text: 'Đường đã ghi'),
              const SizedBox(height: 8),
              Container(
                height: 170,
                decoration: BoxDecoration(
                  color: const Color(0xFF0D1320),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: CustomPaint(
                    painter: _TrackPreviewPainter(trip.points),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                const _SectionTitle(icon: Icons.place_rounded, text: 'Điểm mốc'),
                const Spacer(),
                Text('${trip.waypoints.length}', style: const TextStyle(color: Colors.white60)),
              ],
            ),
            if (trip.waypoints.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text('Chưa có điểm mốc trong chuyến này.',
                    style: TextStyle(color: Colors.white54)),
              )
            else
              ...trip.waypoints.map(_WaypointRow.new),
            if (trip.photos.isNotEmpty) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  const _SectionTitle(icon: Icons.photo_library_rounded, text: 'Ảnh kỷ niệm'),
                  const Spacer(),
                  Text('${trip.photos.length} ảnh', style: const TextStyle(color: Colors.white60)),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: trip.photos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(trip.photos[index].photoPath!),
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 96,
                        color: Colors.white10,
                        child: const Icon(Icons.broken_image_rounded, color: Colors.white54),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hành trình đã lưu'),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<List<_TripRecord>>(
        future: _tripsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Không tải được lịch sử chuyến đi: ${snapshot.error}'),
            );
          }
          final trips = snapshot.data ?? const <_TripRecord>[];
          if (trips.isEmpty) return const _EmptyTrips();
          final totalKm = trips.fold<double>(0, (sum, trip) => sum + trip.distanceKm);
          final photoCount = trips.fold<int>(0, (sum, trip) => sum + trip.photos.length);
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Row(
                  children: [
                    _SummaryCard(icon: Icons.route_rounded, label: 'CHUYẾN ĐI', value: '${trips.length}'),
                    const SizedBox(width: 8),
                    _SummaryCard(icon: Icons.straighten_rounded, label: 'TỔNG KM', value: totalKm.toStringAsFixed(1)),
                    const SizedBox(width: 8),
                    _SummaryCard(icon: Icons.photo_camera_rounded, label: 'KỶ NIỆM', value: '$photoCount'),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'CHUYẾN ĐI CỦA BẠN',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 10),
                for (final trip in trips)
                  _TripCard(record: trip, onTap: () => _showTrip(trip)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TripRecord {
  _TripRecord({required this.trip, required this.points, required this.waypoints});

  final TripEntity trip;
  final List<GpsPoint> points;
  final List<WaypointEntity> waypoints;

  List<WaypointEntity> get photos =>
      waypoints.where((waypoint) => waypoint.photoPath?.isNotEmpty == true).toList();

  double get distanceKm {
    if (trip.totalDistanceKm > 0) return trip.totalDistanceKm;
    var meters = 0.0;
    const distance = Distance();
    for (var i = 1; i < points.length; i++) {
      meters += distance.as(LengthUnit.Meter, points[i - 1].toLatLng(), points[i].toLatLng());
    }
    return meters / 1000;
  }

  Duration get duration {
    if (points.length > 1) {
      return points.last.recordedAt.difference(points.first.recordedAt);
    }
    return trip.duration ?? Duration.zero;
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.record, required this.onTap});
  final _TripRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isActive = record.trip.endedAt == null;
    return Card(
      color: const Color(0xFF171E2B),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isActive ? Colors.amberAccent.withAlpha(100) : Colors.white10),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppTheme.safeColor.withAlpha(24),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.hiking_rounded, color: AppTheme.safeColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(record.trip.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text(_dateLabel(record.trip.startedAt),
                            style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      ],
                    ),
                  ),
                  Icon(isActive ? Icons.pause_circle_outline_rounded : Icons.chevron_right_rounded,
                      color: isActive ? Colors.amberAccent : Colors.white54),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _InlineMetric(icon: Icons.straighten_rounded, value: '${record.distanceKm.toStringAsFixed(2)} km'),
                  _InlineMetric(icon: Icons.timer_outlined, value: _durationLabel(record.duration)),
                  _InlineMetric(icon: Icons.place_outlined, value: '${record.waypoints.length} mốc'),
                  if (record.photos.isNotEmpty)
                    _InlineMetric(icon: Icons.photo_camera_outlined, value: '${record.photos.length} ảnh'),
                ],
              ),
              if (isActive) ...[
                const SizedBox(height: 10),
                const Text('Chuyến đang tạm dừng · mở Bản đồ để tiếp tục hoặc lưu',
                    style: TextStyle(color: Colors.amberAccent, fontSize: 11)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TrackPreviewPainter extends CustomPainter {
  _TrackPreviewPainter(this.points);
  final List<GpsPoint> points;

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    if (points.length < 2) return;
    final minLat = points.map((point) => point.latitude).reduce(math.min);
    final maxLat = points.map((point) => point.latitude).reduce(math.max);
    final minLon = points.map((point) => point.longitude).reduce(math.min);
    final maxLon = points.map((point) => point.longitude).reduce(math.max);
    final latRange = math.max(maxLat - minLat, 0.00001);
    final lonRange = math.max(maxLon - minLon, 0.00001);
    const inset = 22.0;
    final path = ui.Path();
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final x = inset + (point.longitude - minLon) / lonRange * (size.width - inset * 2);
      final y = size.height - inset - (point.latitude - minLat) / latRange * (size.height - inset * 2);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppTheme.safeColor
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    final start = points.first;
    final end = points.last;
    ui.Offset toOffset(GpsPoint point) => ui.Offset(
          inset + (point.longitude - minLon) / lonRange * (size.width - inset * 2),
          size.height - inset - (point.latitude - minLat) / latRange * (size.height - inset * 2),
        );
    canvas.drawCircle(toOffset(start), 5, Paint()..color = Colors.lightBlueAccent);
    canvas.drawCircle(toOffset(end), 5, Paint()..color = Colors.redAccent);
  }

  @override
  bool shouldRepaint(covariant _TrackPreviewPainter oldDelegate) =>
      !identical(points, oldDelegate.points);
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
          decoration: BoxDecoration(
            color: const Color(0xFF171E2B),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: AppTheme.safeColor, size: 18),
            const SizedBox(height: 7),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
            Text(label, maxLines: 1, style: const TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10)),
        ]),
      );
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({required this.icon, required this.value});
  final IconData icon;
  final String value;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: Colors.white54, size: 15),
        const SizedBox(width: 5),
        Text(value, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]);
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: AppTheme.safeColor, size: 18),
        const SizedBox(width: 7),
        Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ]);
}

class _WaypointRow extends StatelessWidget {
  const _WaypointRow(this.waypoint);
  final WaypointEntity waypoint;
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          waypoint.category == 'memory' ? Icons.photo_camera_rounded : Icons.place_rounded,
          color: waypoint.category == 'memory' ? Colors.pinkAccent : Colors.amberAccent,
        ),
        title: Text(waypoint.name, style: const TextStyle(color: Colors.white)),
        subtitle: Text(
          '${waypoint.position.latitude.toStringAsFixed(5)}, ${waypoint.position.longitude.toStringAsFixed(5)}'
          '${waypoint.note?.isNotEmpty == true ? ' · ${waypoint.note}' : ''}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
        trailing: waypoint.photoPath == null
            ? null
            : ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(File(waypoint.photoPath!), width: 44, height: 44, fit: BoxFit.cover),
              ),
      );
}

class _EmptyTrips extends StatelessWidget {
  const _EmptyTrips();
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.route_outlined, color: AppTheme.safeColor, size: 58),
            const SizedBox(height: 14),
            const Text('Chưa có hành trình nào',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 7),
            const Text('Vào Bản đồ, bắt đầu ghi vết rồi lưu chuyến đi để xem lại track và ảnh tại đây.',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, height: 1.4)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.go('/navigation'),
              icon: const Icon(Icons.map_rounded),
              label: const Text('Mở bản đồ'),
            ),
          ]),
        ),
      );
}

String _dateLabel(DateTime? date) {
  if (date == null) return 'Chưa có thời gian';
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year} · '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

String _durationLabel(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  return hours > 0 ? '${hours}h ${minutes}p' : '${minutes} phút';
}
