import '../../../navigation/data/track_recorder.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../navigation/data/datasources/navigation_local_datasource.dart';
import '../../../navigation/data/datasources/trip_local_datasource.dart';
import '../../../navigation/domain/entities/navigation_entities.dart';
import '../../../navigation/presentation/widgets/trip_actions.dart';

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
      if (trip.notes?.startsWith('MÔ PHỎNG GPX') ?? false) continue;
      final points = trip.totalDistanceKm > 0 && trip.elapsedSeconds > 0
          ? const <GpsPoint>[]
          : await sl<NavigationLocalDatasource>().getTrackPoints(trip.id);
      final waypoints =
          await sl<NavigationLocalDatasource>().getWaypoints(trip.id);
      records
          .add(_TripRecord(trip: trip, points: points, waypoints: waypoints));
    }
    return records;
  }

  Future<void> _refresh() async {
    final next = _loadTrips();
    setState(() {
      _tripsFuture = next;
    });
    await next;
  }

  Future<void> _showTrip(_TripRecord trip) async {
    await context.push('/trail/${trip.trip.id}');
    if (mounted) await _refresh();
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
              child:
                  Text('Không tải được lịch sử chuyến đi: ${snapshot.error}'),
            );
          }
          final trips = snapshot.data ?? const <_TripRecord>[];
          if (trips.isEmpty) return const _EmptyTrips();
          final totalKm =
              trips.fold<double>(0, (sum, trip) => sum + trip.distanceKm);
          final photoCount =
              trips.fold<int>(0, (sum, trip) => sum + trip.photos.length);
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Row(
                  children: [
                    _SummaryCard(
                        icon: Icons.route_rounded,
                        label: 'CHUYẾN ĐI',
                        value: '${trips.length}'),
                    const SizedBox(width: 8),
                    _SummaryCard(
                        icon: Icons.straighten_rounded,
                        label: 'TỔNG KM',
                        value: totalKm.toStringAsFixed(1)),
                    const SizedBox(width: 8),
                    _SummaryCard(
                        icon: Icons.photo_camera_rounded,
                        label: 'KỶ NIỆM',
                        value: '$photoCount'),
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
                  _TripCard(
                    record: trip,
                    onTap: () => _showTrip(trip),
                    onDelete: () async {
                      final deleted =
                          await confirmDeleteTrip(context, trip.trip);
                      if (deleted && mounted) await _refresh();
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TripRecord {
  _TripRecord(
      {required this.trip, required this.points, required this.waypoints});

  final TripEntity trip;
  final List<GpsPoint> points;
  final List<WaypointEntity> waypoints;

  List<WaypointEntity> get photos => waypoints
      .where((waypoint) => waypoint.photoPath?.isNotEmpty == true)
      .toList();

  double get distanceKm {
    if (trip.totalDistanceKm > 0) return trip.totalDistanceKm;
    var meters = 0.0;
    const distance = Distance();
    for (var i = 1; i < points.length; i++) {
      if (points[i].segmentIndex != points[i - 1].segmentIndex) continue;
      meters += distance.as(
          LengthUnit.Meter, points[i - 1].toLatLng(), points[i].toLatLng());
    }
    return meters / 1000;
  }

  Duration get duration {
    if (trip.elapsedSeconds > 0) return Duration(seconds: trip.elapsedSeconds);
    if (points.length > 1) {
      return points.last.recordedAt.difference(points.first.recordedAt);
    }
    return trip.duration ?? Duration.zero;
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard(
      {required this.record, required this.onTap, required this.onDelete});
  final VoidCallback onDelete;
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
        side: BorderSide(
            color:
                isActive ? Colors.amberAccent.withAlpha(100) : Colors.white10),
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
                    child: const Icon(Icons.hiking_rounded,
                        color: AppTheme.safeColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(record.trip.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text(_dateLabel(record.trip.startedAt),
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 12)),
                        const SizedBox(height: 2),
                        Text(
                          'Mã ${record.trip.id.substring(0, 8).toUpperCase()}',
                          style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 10,
                              fontFamily: 'monospace'),
                        ),
                      ],
                    ),
                  ),
                  if (isActive)
                    IconButton(
                        tooltip: 'Trở lại bản đồ',
                        onPressed: () => context.go('/navigation'),
                        icon: Icon(
                            sl<TrackRecorder>().recording &&
                                    sl<TrackRecorder>().tripId == record.trip.id
                                ? Icons.fiber_manual_record
                                : Icons.pause_circle_outline_rounded,
                            color: Colors.amberAccent))
                  else
                    IconButton(
                      tooltip: 'Xóa chuyến đi',
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.redAccent),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _InlineMetric(
                      icon: Icons.straighten_rounded,
                      value: '${record.distanceKm.toStringAsFixed(2)} km'),
                  _InlineMetric(
                      icon: Icons.timer_outlined,
                      value: _durationLabel(record.duration)),
                  _InlineMetric(
                      icon: Icons.place_outlined,
                      value: '${record.waypoints.length} mốc'),
                  if (record.photos.isNotEmpty)
                    _InlineMetric(
                        icon: Icons.photo_camera_outlined,
                        value: '${record.photos.length} ảnh'),
                ],
              ),
              if (isActive) ...[
                const SizedBox(height: 10),
                const Text('Chuyến chưa kết thúc · mở Bản đồ để quản lý',
                    style: TextStyle(color: Colors.amberAccent, fontSize: 11)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard(
      {required this.icon, required this.label, required this.value});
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
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: AppTheme.safeColor, size: 18),
            const SizedBox(height: 7),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
            Text(label,
                maxLines: 1,
                style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 9,
                    fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({required this.icon, required this.value});
  final IconData icon;
  final String value;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: Colors.white54, size: 15),
        const SizedBox(width: 5),
        Text(value,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]);
}

class _EmptyTrips extends StatelessWidget {
  const _EmptyTrips();
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.route_outlined,
                color: AppTheme.safeColor, size: 58),
            const SizedBox(height: 14),
            const Text('Chưa có hành trình nào',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 7),
            const Text(
                'Vào Bản đồ, bắt đầu ghi vết rồi lưu chuyến đi để xem lại track và ảnh tại đây.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, height: 1.4)),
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
