import 'package:go_router/go_router.dart';
import '../../../navigation/data/track_recorder.dart';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../navigation/data/datasources/navigation_local_datasource.dart';
import '../../../navigation/data/datasources/trip_local_datasource.dart';
import '../../../navigation/domain/entities/navigation_entities.dart';
import '../../../navigation/presentation/widgets/trip_actions.dart';

class TripDetailPage extends StatefulWidget {
  const TripDetailPage({super.key, required this.tripId});

  final String tripId;

  @override
  State<TripDetailPage> createState() => _TripDetailPageState();
}

class _TripDetailPageState extends State<TripDetailPage> {
  late Future<_TripDetailData> _dataFuture;

  @override
  void initState() {
    super.initState();
    _dataFuture = _load();
  }

  Future<_TripDetailData> _load() async {
    final trip = await sl<TripLocalDatasource>().getTripById(widget.tripId);
    if (trip == null) throw StateError('Không tìm thấy chuyến đi này.');
    final points =
        await sl<NavigationLocalDatasource>().getTrackPoints(widget.tripId);
    final waypoints =
        await sl<NavigationLocalDatasource>().getWaypoints(widget.tripId);
    return _TripDetailData(
      trip: trip,
      points: points,
      waypoints: waypoints,
    );
  }

  Future<void> _rename(_TripDetailData data) async {
    final controller = TextEditingController(text: data.trip.name);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đổi tên chuyến đi'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(labelText: 'Tên chuyến đi'),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Lưu tên'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty || !mounted) return;
    try {
      await sl<TripLocalDatasource>().renameTrip(id: widget.tripId, name: name);
      if (!mounted) return;
      setState(() => _dataFuture = _load());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã cập nhật tên chuyến đi.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể đổi tên chuyến đi: $error')),
      );
    }
  }

  Future<void> _showPhoto(_TripDetailData data, WaypointEntity photo) async {
    final path = photo.photoPath;
    if (path == null) return;
    final recordedAt = photo.capturedAt ?? photo.position.recordedAt;
    final distanceKm =
        photo.distanceKmAtCapture ?? data.distanceAt(photo.position);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: const Color(0xFF151B28),
        insetPadding: const EdgeInsets.all(18),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(path),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox(
                      height: 180,
                      child: Center(
                          child: Icon(Icons.broken_image_outlined, size: 48)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                PhotoActions(
                    waypoint: photo,
                    onRemoved: () {
                      Navigator.pop(dialogContext);
                      if (mounted) setState(() => _dataFuture = _load());
                    }),
                if (photo.note != null) Text(photo.note!),
                Text(photo.name,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                _PhotoInfoRow(
                  icon: Icons.my_location_rounded,
                  text: '${photo.position.latitude.toStringAsFixed(6)}, '
                      '${photo.position.longitude.toStringAsFixed(6)}',
                ),
                _PhotoInfoRow(
                    icon: Icons.route_rounded,
                    text: '${distanceKm.toStringAsFixed(2)} km từ điểm đầu'),
                _PhotoInfoRow(
                    icon: Icons.schedule_rounded,
                    text: _dateTimeLabel(recordedAt)),
                if (photo.elapsedSecondsAtCapture != null)
                  _PhotoInfoRow(
                    icon: Icons.timer_outlined,
                    text:
                        'Thời gian hành trình: ${_durationLabel(Duration(seconds: photo.elapsedSecondsAtCapture!))}',
                  ),
                if (photo.speedMpsAtCapture != null)
                  _PhotoInfoRow(
                    icon: Icons.speed_rounded,
                    text:
                        'Tốc độ lúc chụp: ${(photo.speedMpsAtCapture! * 3.6).toStringAsFixed(1)} km/h',
                  ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Đóng'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết chuyến đi'), actions: [
        IconButton(
            tooltip: 'Xuất GPX',
            icon: const Icon(Icons.ios_share),
            onPressed: () => exportTripGpx(context, widget.tripId))
      ]),
      body: FutureBuilder<_TripDetailData>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                    'Không tải được chuyến đi: ${snapshot.error ?? 'không có dữ liệu'}'),
              ),
            );
          }
          final data = snapshot.data!;
          final duration = data.duration;
          final averageSpeed = duration.inSeconds == 0
              ? 0.0
              : data.distanceKm / (duration.inSeconds / 3600);
          final maxAltitude = data.trip.maxAltitude ?? data.maxAltitude;
          return RefreshIndicator(
            onRefresh: () async {
              final next = _load();
              setState(() {
                _dataFuture = next;
              });
              await next;
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                Card(
                  color: const Color(0xFF171E2B),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.hiking_rounded,
                                color: AppTheme.safeColor, size: 26),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                data.trip.name,
                                style: const TextStyle(
                                    fontSize: 19, fontWeight: FontWeight.w800),
                              ),
                            ),
                            if (data.trip.endedAt != null)
                              IconButton(
                                tooltip: 'Xóa chuyến đi',
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.redAccent),
                                onPressed: () async {
                                  final deleted = await confirmDeleteTrip(
                                      context, data.trip);
                                  if (deleted && context.mounted)
                                    Navigator.of(context).pop();
                                },
                              ),
                            IconButton(
                              tooltip: 'Đổi tên chuyến đi',
                              onPressed: () => _rename(data),
                              icon: const Icon(Icons.edit_rounded),
                            ),
                          ],
                        ),
                        Text(
                          'Mã chuyến: ${data.trip.id}',
                          style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                              fontFamily: 'monospace'),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_dateTimeLabel(data.trip.startedAt)} · ${data.trip.endedAt != null ? 'Đã kết thúc' : sl<TrackRecorder>().recording && sl<TrackRecorder>().tripId == data.trip.id ? 'Đang ghi' : 'Đang tạm dừng'}',
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 12),
                        ),
                        if (data.trip.endedAt == null)
                          TextButton.icon(
                              onPressed: () => context.go('/navigation'),
                              icon: const Icon(Icons.map),
                              label: const Text('Trở lại bản đồ')),
                        if (data.trip.notes?.isNotEmpty == true) ...[
                          const SizedBox(height: 8),
                          Text(data.trip.notes!,
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 12)),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _StatCard(
                        icon: Icons.route_rounded,
                        label: 'QUÃNG ĐƯỜNG',
                        value: '${data.distanceKm.toStringAsFixed(2)} km'),
                    _StatCard(
                        icon: Icons.timer_rounded,
                        label: 'THỜI GIAN ĐI',
                        value: _durationLabel(duration)),
                    _StatCard(
                        icon: Icons.speed_rounded,
                        label: 'TỐC ĐỘ TB',
                        value: '${averageSpeed.toStringAsFixed(1)} km/h'),
                    _StatCard(
                        icon: Icons.terrain_rounded,
                        label: 'CAO ĐỘ CAO NHẤT',
                        value: maxAltitude == null
                            ? '—'
                            : '${maxAltitude.toStringAsFixed(0)} m'),
                    _StatCard(
                        icon: Icons.my_location_rounded,
                        label: 'ĐIỂM GPS',
                        value: '${data.points.length}'),
                    _StatCard(
                        icon: Icons.flag_outlined,
                        label: 'ĐIỂM MỐC',
                        value:
                            '${data.waypoints.where((w) => w.photoPath == null).length}'),
                    _StatCard(
                        icon: Icons.photo_camera_rounded,
                        label: 'ẢNH KỶ NIỆM',
                        value: '${data.photos.length}'),
                  ],
                ),
                const SizedBox(height: 20),
                const _SectionTitle(
                    icon: Icons.map_rounded,
                    text: 'Vết hành trình và vị trí ảnh'),
                const SizedBox(height: 8),
                Container(
                  height: 230,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D1320),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CustomPaint(
                      painter: _TripRoutePainter(
                          points: data.points, photos: data.photos),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 7),
                  child: Text(
                      'Điểm hồng là vị trí đã chụp ảnh · tuyến và ảnh được lưu cục bộ',
                      style: TextStyle(color: Colors.white54, fontSize: 11)),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const _SectionTitle(
                        icon: Icons.photo_library_rounded,
                        text: 'Điểm mốc và ảnh'),
                    const Spacer(),
                    Text('${data.photos.length} ảnh',
                        style: const TextStyle(color: Colors.white54)),
                  ],
                ),
                const SizedBox(height: 8),
                for (final wp
                    in data.waypoints.where((w) => w.photoPath == null))
                  ListTile(
                      leading: const Icon(Icons.location_on_outlined),
                      title: Text(wp.name),
                      subtitle: Text(
                          '${wp.position.latitude.toStringAsFixed(6)}, ${wp.position.longitude.toStringAsFixed(6)} · ${_dateTimeLabel(wp.position.recordedAt)}\n${wp.note ?? ""}'
                              .trim())),
                if (data.photos.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text('Chuyến đi chưa có ảnh kỷ niệm.',
                        style: TextStyle(color: Colors.white54)),
                  )
                else
                  for (final photo in data.photos)
                    Card(
                      color: const Color(0xFF171E2B),
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: () => _showPhoto(data, photo),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.file(
                            File(photo.photoPath!),
                            width: 58,
                            height: 58,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox(
                              width: 58,
                              height: 58,
                              child: Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                        title: Text(photo.name,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          '${photo.position.latitude.toStringAsFixed(6)}, ${photo.position.longitude.toStringAsFixed(6)}\n'
                          '${(photo.distanceKmAtCapture ?? data.distanceAt(photo.position)).toStringAsFixed(2)} km từ điểm đầu · '
                          '${_dateTimeLabel(photo.capturedAt ?? photo.position.recordedAt)}',
                          maxLines: 2,
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 11),
                        ),
                        trailing: const Icon(Icons.open_in_full_rounded,
                            color: Colors.white54, size: 18),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TripDetailData {
  const _TripDetailData(
      {required this.trip, required this.points, required this.waypoints});

  final TripEntity trip;
  final List<GpsPoint> points;
  final List<WaypointEntity> waypoints;

  List<WaypointEntity> get photos =>
      waypoints.where((point) => point.photoPath?.isNotEmpty == true).toList();

  List<List<GpsPoint>> get segments {
    final result = <List<GpsPoint>>[];
    for (final point in points) {
      if (result.isEmpty ||
          result.last.last.segmentIndex != point.segmentIndex) {
        result.add(<GpsPoint>[]);
      }
      result.last.add(point);
    }
    return result;
  }

  double get distanceKm {
    if (trip.totalDistanceKm > 0) return trip.totalDistanceKm;
    const distance = Distance();
    var meters = 0.0;
    for (final segment in segments) {
      for (var i = 1; i < segment.length; i++) {
        meters += distance.as(
            LengthUnit.Meter, segment[i - 1].toLatLng(), segment[i].toLatLng());
      }
    }
    return meters / 1000;
  }

  Duration get duration {
    if (trip.elapsedSeconds > 0) return Duration(seconds: trip.elapsedSeconds);
    if (points.length > 1)
      return points.last.recordedAt.difference(points.first.recordedAt);
    return trip.duration ?? Duration.zero;
  }

  double? get maxAltitude {
    final values =
        points.map((point) => point.altitude).whereType<double>().toList();
    if (values.isEmpty) return null;
    return values.reduce(math.max);
  }

  double distanceAt(GpsPoint position) {
    if (points.length < 2) return 0;
    const distance = Distance();
    var walkedMeters = 0.0;
    var closestMeters = double.infinity;
    var distanceAtClosest = 0.0;
    for (final segment in segments) {
      for (var i = 0; i < segment.length; i++) {
        final point = segment[i];
        final fromPhoto = distance.as(
            LengthUnit.Meter, position.toLatLng(), point.toLatLng());
        if (fromPhoto < closestMeters) {
          closestMeters = fromPhoto;
          distanceAtClosest = walkedMeters;
        }
        if (i > 0) {
          walkedMeters += distance.as(
              LengthUnit.Meter, segment[i - 1].toLatLng(), point.toLatLng());
        }
      }
    }
    return distanceAtClosest / 1000;
  }
}

class _TripRoutePainter extends CustomPainter {
  const _TripRoutePainter({required this.points, required this.photos});

  final List<GpsPoint> points;
  final List<WaypointEntity> photos;

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    if (points.isEmpty) return;
    final all = points;
    final minLat = all.map((point) => point.latitude).reduce(math.min);
    final maxLat = all.map((point) => point.latitude).reduce(math.max);
    final minLon = all.map((point) => point.longitude).reduce(math.min);
    final maxLon = all.map((point) => point.longitude).reduce(math.max);
    final latRange = math.max(maxLat - minLat, 0.00001);
    final lonRange = math.max(maxLon - minLon, 0.00001);
    const inset = 26.0;
    ui.Offset offset(GpsPoint point) => ui.Offset(
          inset +
              (point.longitude - minLon) / lonRange * (size.width - inset * 2),
          size.height -
              inset -
              (point.latitude - minLat) / latRange * (size.height - inset * 2),
        );

    final trackPaint = Paint()
      ..color = AppTheme.safeColor
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    var activeSegment = <GpsPoint>[];
    int? segmentIndex;
    void drawSegment() {
      if (activeSegment.length < 2) return;
      final path = ui.Path()
        ..moveTo(
            offset(activeSegment.first).dx, offset(activeSegment.first).dy);
      for (final point in activeSegment.skip(1)) {
        final p = offset(point);
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, trackPaint);
    }

    for (final point in points) {
      if (segmentIndex != null && point.segmentIndex != segmentIndex) {
        drawSegment();
        activeSegment = <GpsPoint>[];
      }
      segmentIndex = point.segmentIndex;
      activeSegment.add(point);
    }
    drawSegment();
    canvas.drawCircle(
        offset(points.first), 6, Paint()..color = Colors.lightBlueAccent);
    canvas.drawCircle(
        offset(points.last), 6, Paint()..color = Colors.redAccent);
    for (final photo in photos) {
      // GPS drift can put a photo marker just off the recorded line. Display
      // it at the nearest recorded track point while retaining exact GPS in
      // the photo details below.
      final nearestTrackPoint = points.reduce((nearest, candidate) {
        final current = Distance().as(
          LengthUnit.Meter,
          photo.position.toLatLng(),
          nearest.toLatLng(),
        );
        final next = Distance().as(
          LengthUnit.Meter,
          photo.position.toLatLng(),
          candidate.toLatLng(),
        );
        return next < current ? candidate : nearest;
      });
      final point = offset(nearestTrackPoint);
      canvas.drawCircle(point, 8, Paint()..color = const Color(0xFFE83E8C));
      canvas.drawCircle(point, 4, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _TripRoutePainter oldDelegate) =>
      !identical(points, oldDelegate.points) ||
      !identical(photos, oldDelegate.photos);
}

class _StatCard extends StatelessWidget {
  const _StatCard(
      {required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: (MediaQuery.sizeOf(context).width - 40) / 2,
        child: Container(
          padding: const EdgeInsets.all(13),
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800)),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 9,
                    fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: AppTheme.safeColor, size: 19),
        const SizedBox(width: 7),
        Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
      ]);
}

class _PhotoInfoRow extends StatelessWidget {
  const _PhotoInfoRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Row(children: [
          Icon(icon, size: 16, color: AppTheme.safeColor),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style: const TextStyle(color: Colors.white70, fontSize: 12))),
        ]),
      );
}

String _dateTimeLabel(DateTime? date) {
  if (date == null) return 'Chưa có thời gian';
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} '
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String _durationLabel(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final seconds = duration.inSeconds.remainder(60);
  if (hours > 0) return '${hours}h ${minutes}p';
  if (minutes > 0) return '${minutes}p ${seconds}s';
  return '${seconds}s';
}
