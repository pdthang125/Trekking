import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';

import '../../../../core/di/injection_container.dart';
import '../../data/datasources/navigation_local_datasource.dart';
import '../../data/datasources/trip_local_datasource.dart';
import '../../domain/entities/navigation_entities.dart';
import '../../domain/gpx_route.dart';
import '../../data/track_recorder.dart';

Future<bool> confirmDeleteTrip(BuildContext context, TripEntity trip) async {
  if (trip.endedAt == null) return false;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Xóa chuyến đã lưu?'),
      content: Text('“${trip.name}” cùng các điểm mốc và ảnh sẽ bị ẩn khỏi lịch sử và bản đồ. '
          'Tệp GPX đã xuất và ảnh trong thư viện vẫn được giữ.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Xóa chuyến'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  try {
    await sl<TripLocalDatasource>().softDeleteTrip(trip.id);
    if (sl.isRegistered<TrackRecorder>()) {
      sl<TrackRecorder>().forgetFinishedTrip(trip.id);
    }
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không xóa được chuyến đi. Hãy thử lại.')),
      );
    }
    return false;
  }
}

Future<void> exportTripGpx(BuildContext context, String tripId) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final store = sl<NavigationLocalDatasource>();
    final trip = await sl<TripLocalDatasource>().getTripById(tripId);
    final points = await store.getTrackPoints(tripId);
    final waypoints = await store.getWaypoints(tripId);
    if (trip == null || points.isEmpty)
      throw StateError('Chưa có điểm GPS để xuất.');
    final xml = GpxRoute.fromRecording(trip, points, waypoints);
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Lưu bản ghi GPX',
      fileName: 'trek_${trip.startedAt?.millisecondsSinceEpoch ?? trip.id}.gpx',
      bytes: Uint8List.fromList(utf8.encode(xml)),
    );
    if (path != null && messenger.mounted) {
      messenger.showSnackBar(
          SnackBar(content: Text('Đã xuất ${points.length} điểm GPS.')));
    }
  } catch (e) {
    if (messenger.mounted)
      messenger.showSnackBar(SnackBar(content: Text('Không thể xuất GPX. $e')));
  }
}

class PhotoActions extends StatefulWidget {
  const PhotoActions(
      {required this.waypoint, required this.onRemoved, super.key});
  final WaypointEntity waypoint;
  final VoidCallback onRemoved;
  @override
  State<PhotoActions> createState() => _PhotoActionsState();
}

class _PhotoActionsState extends State<PhotoActions> {
  bool _busy = false;
  String? _status;

  Future<void> _act({required bool remove}) async {
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      if (remove) {
        final confirmed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
                  title: const Text('Xóa ảnh trong ứng dụng?'),
                  content: const Text(
                      'Điểm mốc, ghi chú và bản sao trong thư viện vẫn được giữ.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Hủy')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Xóa ảnh')),
                  ],
                ));
        if (confirmed != true || !mounted) return;
        await sl<NavigationLocalDatasource>().removePhoto(widget.waypoint.id);
        if (mounted) widget.onRemoved();
      } else {
        await Gal.putImage(widget.waypoint.photoPath!);
        _status = 'Đã lưu vào thư viện ảnh.';
      }
    } catch (e) {
      _status = remove
          ? 'Không xóa được ảnh.'
          : 'Không lưu được ảnh. Kiểm tra tệp và quyền thư viện ảnh.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      Wrap(alignment: WrapAlignment.spaceBetween, children: [
        TextButton.icon(
            onPressed: _busy ? null : () => _act(remove: false),
            icon: const Icon(Icons.download),
            label: const Text('Lưu vào thư viện')),
        TextButton.icon(
            onPressed: _busy ? null : () => _act(remove: true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Xóa ảnh')),
        if (_status != null) Text(_status!),
      ]);
}
