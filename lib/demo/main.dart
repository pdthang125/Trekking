import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../features/navigation/data/datasources/offline_tile_store.dart';
import '../features/navigation/domain/off_route_monitor.dart';
import '../features/navigation/domain/trail_catalog.dart';
import '../features/navigation/presentation/widgets/map_tiles.dart';

/// A separate entry point. Playback never opens the app database, starts the
/// device location service or writes a route to preferences.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final route = await TrailCatalog.daNangCentralTrails.first.loadGpxRoute();
  runApp(MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: _Replay(route.points.map((p) => p.position).toList())));
}

class _Replay extends StatefulWidget {
  const _Replay(this.route);
  final List<LatLng> route;
  @override
  State<_Replay> createState() => _ReplayState();
}

class _ReplayState extends State<_Replay> {
  final _monitor = OffRouteMonitor();
  final _path = <LatLng>[];
  Timer? _timer;
  int _index = 0;
  int _speed = 1;
  bool _offset = false;
  bool get _playing => _timer?.isActive ?? false;

  void _toggle() {
    if (_playing) {
      _timer?.cancel();
    } else {
      if (_index == widget.route.length - 1) _reset();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        _index = (_index + _speed).clamp(0, widget.route.length - 1);
        final p = widget.route[_index];
        final position = _offset ? LatLng(p.latitude + .001, p.longitude) : p;
        _path.add(position);
        _monitor.update(
            routePoints: widget.route,
            position: position,
            accuracyMeters: 5,
            isTracking: true);
        if (_index == widget.route.length - 1) _timer?.cancel();
        setState(() {});
      });
    }
    setState(() {});
  }

  void _reset() {
    _timer?.cancel();
    _monitor.reset();
    _index = 0;
    _offset = false;
    _path.clear();
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Mô phỏng · Sơn Trà')),
        body: Column(children: [
          Expanded(
              child: FlutterMap(
                  options: MapOptions(
                      initialCameraFit: CameraFit.bounds(
                          bounds: LatLngBounds.fromPoints(widget.route),
                          padding: const EdgeInsets.all(38))),
                  children: [
                TileLayer(
                    urlTemplate: OfflineTileStore.tileServerTemplate,
                    tileProvider: InteractiveTiles(),
                    userAgentPackageName: 'com.example.trekguard_ai',
                    panBuffer: 0),
                PolylineLayer(polylines: [
                  Polyline(
                      points: widget.route, color: Colors.blue, strokeWidth: 5),
                  if (_path.length > 1)
                    Polyline(
                        points: _path.toList(),
                        color: Colors.deepOrange,
                        strokeWidth: 4),
                ]),
                MarkerLayer(markers: [
                  Marker(
                      point: _path.lastOrNull ?? widget.route.first,
                      child: const Icon(Icons.directions_walk,
                          color: Colors.red, size: 32))
                ]),
              ])),
          const Text(
              '© OpenStreetMap contributors · openstreetmap.org/copyright',
              style: TextStyle(fontSize: 11)),
          SwitchListTile(
              value: _offset,
              onChanged: (v) => setState(() => _offset = v),
              title: const Text('Giả lập lệch tuyến'),
              subtitle: Text(_monitor.isOffRoute
                  ? 'Lệch ${_monitor.distanceToRouteMeters?.round()} m'
                  : 'Không ghi vào lịch sử')),
          SafeArea(
              top: false,
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                        onPressed: _reset, icon: const Icon(Icons.replay)),
                    FilledButton(
                        onPressed: _toggle,
                        child: Text(_playing ? 'Tạm dừng' : 'Phát')),
                    TextButton(
                        onPressed: () => setState(
                            () => _speed = _speed == 4 ? 1 : _speed * 2),
                        child: Text('${_speed}×')),
                  ])),
        ]),
      );
}
