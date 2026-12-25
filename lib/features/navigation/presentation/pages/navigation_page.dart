import 'package:battery_plus/battery_plus.dart';
import '../../data/demo_session.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import '../../data/gpx_library.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import '../widgets/map_tiles.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../../data/track_recorder.dart';
import '../widgets/trip_actions.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection_container.dart';
import '../../data/datasources/navigation_local_datasource.dart';
import '../../data/datasources/trip_local_datasource.dart';
import '../../data/datasources/offline_tile_store.dart';
import '../../domain/entities/navigation_entities.dart';
import '../../domain/gpx_route.dart';
import '../../domain/off_route_monitor.dart';
import '../../domain/trail_catalog.dart';
import '../widgets/nearby_trails_sheet.dart';
import '../widgets/route_preview_sheet.dart';
import '../widgets/waypoint_dialog.dart';

part 'journey_sheets.dart';

// ─── Kết quả tìm kiếm địa điểm (Nominatim) ─────────────────────────────────
class _SearchResult {
  final String displayName;
  final LatLng position;

  const _SearchResult({
    required this.displayName,
    required this.position,
  });
}

/// Màn hình Bản đồ Ngoại tuyến — TrekGuard AI
/// Tính năng:
///   • Vị trí GPS thực (blue animated dot + accuracy circle)
///   • La bàn số theo hướng thiết bị
///   • Ghi lại đường đi (live polyline)
///   • Tìm kiếm địa điểm (Nominatim OSM)
///   • Hiển thị đường đến điểm đến (OSRM → beeline fallback)
///   • Ghim điểm mốc (long-press / FAB)
///   • Chụp ảnh kỷ niệm → thumbnail tròn trên bản đồ
class NavigationPage extends StatefulWidget {
  /// Creates the navigation map page.
  const NavigationPage({super.key, this.action});
  final String? action;

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // ── Map ───────────────────────────────────────────────────────────────────
  final _mapController = MapController();

  /// Vị trí mặc định: Trường ĐH CNTT & TT Việt - Hàn (VKU), Đà Nẵng
  static const _defaultCenter = LatLng(15.9752, 108.2532);

  final _recorder = sl<TrackRecorder>();
  final demo = DemoSession.current.value;
  bool _busy = false;
  bool _mapsReady = false;
  bool _routeCovered = false;
  bool _initializing = true;
  bool _preparing = false;
  double? _lastPreload;
  late final _roads =
      rootBundle.loadString('assets/maps/roads.json').then((raw) {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    LatLng point(dynamic p) =>
        LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble());
    List<Polyline> parseLines(
      String key, {
      required Color color,
      required double strokeWidth,
      Color? borderColor,
      double borderStrokeWidth = 0,
    }) {
      final list = data[key] as List?;
      if (list == null) return const [];
      return [
        for (final line in list)
          Polyline(
            points: (line as List).map(point).toList(),
            color: color,
            strokeWidth: strokeWidth,
            borderColor: borderColor ?? Colors.transparent,
            borderStrokeWidth: borderStrokeWidth,
          ),
      ];
    }

    Marker buildLabel(dynamic item, {required bool isMajor}) => Marker(
          point: point(item),
          width: isMajor ? 132 : 112,
          height: isMajor ? 28 : 26,
          child: IgnorePointer(
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isMajor ? 6 : 4,
                  vertical: isMajor ? 2.5 : 1.5,
                ),
                decoration: BoxDecoration(
                  color: isMajor
                      ? const Color(0xCC111827)
                      : const Color(0x99000000),
                  borderRadius: BorderRadius.circular(isMajor ? 6 : 4),
                  border: isMajor
                      ? Border.all(color: Colors.white30, width: 0.6)
                      : null,
                ),
                child: Text(
                  item[2] as String,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isMajor ? 10.5 : 9.5,
                    fontWeight: isMajor ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        );

    final waterwayLayer = PolylineLayer(
      polylines: parseLines(
        'waterways',
        color: const Color(0xCC5FA8D3),
        strokeWidth: 3.2,
      ),
    );
    final localRoadLayer = PolylineLayer(
      polylines: parseLines(
        'roads',
        color: const Color(0xFFEBD09E),
        borderColor: Colors.black45,
        borderStrokeWidth: 0.5,
        strokeWidth: 1.8,
      ),
    );
    final majorRoadLayer = PolylineLayer(
      polylines: parseLines(
        'major',
        color: const Color(0xFFFFD166),
        borderColor: Colors.black87,
        borderStrokeWidth: 0.8,
        strokeWidth: 3.0,
      ),
    );
    final majorLabelsList = data['majorLabels'] as List? ?? const [];
    final majorLabelLayer = MarkerLayer(
      markers: [
        for (final item in majorLabelsList) buildLabel(item, isMajor: true),
      ],
    );
    final labelsList = data['labels'] as List? ?? const [];
    final labelLayer = MarkerLayer(
      markers: [
        for (final item in labelsList) buildLabel(item, isMajor: false),
      ],
    );
    return (
      waterways: waterwayLayer,
      localRoads: localRoadLayer,
      majorRoads: majorRoadLayer,
      majorLabels: majorLabelLayer,
      labels: labelLayer,
    );
  });
  bool _returnedFromSettings = false;
  bool _previousAlert = false;
  LatLng? _lastCameraPosition;
  String? _standaloneId;
  OfflineMapPack? _corridor;
  String? _corridorError;
  OfflineMapPack? _offlinePack;
  TerrainProvider? _terrain;
  TerrainProvider? _daNangTerrain;
  bool _isOfflineMap = false;
  String? _offlineTileRoot;
  String? _offlinePackId;
  Set<String> _downloadedPackIds = const {};
  GpxRoute? get _gpxRoute => _recorder.route;
  List<LatLng>? get _gpxCoordinates => _recorder.coordinates;
  TrekkingTrail? _selectedTrail;
  bool _isPreviewingRoute = false;
  OffRouteMonitor get _offRouteMonitor => _recorder.monitor;
  LatLng? get _position {
    final fix = _recorder.fix;
    return fix == null ? null : LatLng(fix.latitude, fix.longitude);
  }

  LatLng get _currentPosition => _position!;
  double? get _currentAccuracy => _recorder.accuracy;
  double? get _currentAltitude => _recorder.fix?.altitude;
  double? get _currentSpeed => _recorder.fix?.speed;
  bool _isLockedToGPS = true;

  // ── La bàn số ─────────────────────────────────────────────────────────────
  StreamSubscription<CompassEvent>? _compassSub;
  double? _heading;
  bool? _compassCompactOverride;

  // ── Ghi vết (Track Recording) ─────────────────────────────────────────────
  bool get _isTracking => _recorder.recording;
  bool get _isTrackPaused => _recorder.paused;
  bool get _isTrackSaved => _recorder.finished;
  String? get _displayedTripId => _recorder.tripId;
  List<LatLng> get _trackPoints => _recorder.points;
  List<List<LatLng>> get _trackSegments => _recorder.segments;
  double get _totalDistanceKm => _recorder.distanceKm;
  Duration get _trackElapsed => _recorder.elapsed;
  int get _routeProgressIndex => _recorder.progressIndex;
  double get _remainingRouteKm => _recorder.remainingKm;

  // ── Waypoints ─────────────────────────────────────────────────────────────
  final List<WaypointEntity> _waypointEntities = [];

  // ── Routing / Tìm đường ───────────────────────────────────────────────────
  List<LatLng> _routePoints = [];
  bool _isStraightLineFallback = false;
  bool _isReturningAlongTrack = false;
  LatLng? _destinationPoint;
  String? _destinationName;

  // ── Tìm kiếm ──────────────────────────────────────────────────────────────
  bool _showSearch = false;
  bool _isSearching = false;
  List<_SearchResult> _searchResults = [];

  final _searchController = TextEditingController();

  // ── Utilities ─────────────────────────────────────────────────────────────
  final _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15)));
  final _picker = ImagePicker();

  // ── Animation (blue dot pulse) ────────────────────────────────────────────
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  // ── UI state ──────────────────────────────────────────────────────────────
  bool _showGpsInfo = false;

  // ─────────────────────────────────────────────────────────────────────────
  // Lifecycle
  // ─────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _pulseAnim = Tween(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );

    WidgetsBinding.instance.addObserver(this);
    _recorder.addListener(_changed);
    _lastPreload = OfflineTileStore.daNangPreloadProgress.value;
    OfflineTileStore.daNangPreloadProgress.addListener(_onPreloadChanged);
    _startCompass();
    _restoreSavedWaypoints();
    _initialize();
  }

  void _onPreloadChanged() {
    if (!mounted) return;
    final next = OfflineTileStore.daNangPreloadProgress.value;
    final finished = _lastPreload != null && next == null;
    _lastPreload = next;
    if (finished) {
      unawaited(_loadOfflineMapSelection());
    } else {
      setState(() {});
    }
  }

  Future<void> _initialize() async {
    try {
      // Load map selection asynchronously without blocking GPS attach/UI.
      unawaited(_loadOfflineMapSelection());
      try {
        await _recorder.attach();
      } catch (error) {
        _message('Không thể khôi phục dữ liệu chuyến đi. $error');
      }
      if (!mounted) return;
      if (demo == null && _gpxRoute == null && sl.isRegistered<GpxLibrary>()) {
        try {
          final saved = await sl<GpxLibrary>().current();
          if (!mounted) return;
          if (saved != null && _gpxRoute == null) _recorder.setRoute(saved);
        } catch (_) {
          _message('Không đọc được tuyến đã chọn. Bạn vẫn có thể ghi tự do.');
        }
      }
      if (!mounted) return;
      _selectedTrail = demo?.trail;
      _prepareCorridor();
      if (_gpxRoute != null &&
          (widget.action == 'preview' ||
              (!_recorder.active && !_isTrackSaved))) {
        _previewRoute();
      } else if (_position == null && _trackPoints.isNotEmpty) {
        _mapController.move(_trackPoints.last, 15);
      }
      setState(() => _initializing = false);
      if (widget.action == 'prepare' && !_recorder.active) {
        await _startNavigationFromPreview();
      }
    } finally {
      if (mounted && _initializing) {
        setState(() => _initializing = false);
      }
    }
  }

  void _changed() {
    if (!mounted) return;
    final location = _position;
    if (location != null && _isLockedToGPS && location != _lastCameraPosition) {
      _lastCameraPosition = location;
      _mapController.move(location, _mapController.camera.zoom);
    }
    if (_previousAlert &&
        !_offRouteMonitor.isOffRoute &&
        _isTracking &&
        _offRouteMonitor.match != null) {
      _message('Bạn đã quay lại tuyến trekking.');
    }
    _previousAlert = _offRouteMonitor.isOffRoute;
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _returnedFromSettings) {
      _returnedFromSettings = false;
      _recorder.retry();
    }
  }

  List<double> _elevations = const [];
  void _prepareCorridor() {
    final heights = _gpxRoute?.elevations.toList() ?? const <double>[];
    final stride = math.max(1, (heights.length / 500).ceil());
    _elevations = [for (var i = 0; i < heights.length; i += stride) heights[i]];

    _routeCovered = _gpxRoute != null &&
        _offlinePack != null &&
        _offlinePack!.covers(_gpxRoute!.points.map((p) => p.position));
    _corridor = null;
    _corridorError = null;
    if (_gpxRoute == null) return;
    try {
      _corridor = OfflineMapPack.corridor(_gpxRoute!);
    } on FormatException catch (e) {
      _corridorError = e.message;
    }
  }

  void _previewRoute() {
    final coords = _gpxCoordinates;
    if (coords == null || !mounted) return;
    setState(() {
      _isPreviewingRoute = !_isTracking;
      _showGpsInfo = false;
      _isLockedToGPS = false;
    });
    _mapController.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(coords),
        padding: const EdgeInsets.fromLTRB(40, 106, 40, 230),
        maxZoom: 17));
  }

  void _refreshRoute(bool preview, {TrekkingTrail? trail}) {
    _selectedTrail = trail;
    _prepareCorridor();
    if (_gpxRoute != null && preview) {
      _clearRoute();
      _previewRoute();
    } else {
      setState(() {
        if (_gpxRoute == null) _isPreviewingRoute = false;
      });
    }
  }

  Future<void> _loadOfflineMapSelection() async {
    final store = OfflineTileStore();
    try {
      final root = await store.root;
      final prefs = await SharedPreferences.getInstance();
      final available = await store.availablePacks();
      final savedId = demo?.trail.offlinePackId ??
          prefs.getString('active_offline_map_pack');
      final selected = available.where((p) => p.id == savedId).firstOrNull ??
          (demo == null
              ? available.firstOrNull
              : available
                  .where((p) =>
                      p.covers(demo!.route.points.map((p) => p.position)))
                  .firstOrNull);
      if (!mounted) return;
      final changed = _offlinePackId != selected?.id || !_isOfflineMap;
      final daNangAvailable =
          available.where((p) => p.id == 'da_nang').firstOrNull;
      setState(() {
        _offlineTileRoot = root.path;
        _offlinePack = selected;
        _routeCovered = _gpxRoute != null &&
            selected != null &&
            selected.covers(_gpxRoute!.points.map((p) => p.position));
        _terrain = selected == null ? null : TerrainProvider(selected.tiles);
        _daNangTerrain = daNangAvailable == null
            ? null
            : TerrainProvider(daNangAvailable.tiles);
        _offlinePackId = selected?.id;
        _downloadedPackIds = available.map((p) => p.id).toSet();
        _isOfflineMap =
            demo?.offline ?? (prefs.getBool('use_offline_map') ?? false);
        if (_isOfflineMap) {
          _showSearch = false;
          _searchResults = [];
        }
      });
      if (demo == null &&
          daNangAvailable == null &&
          !Platform.environment.containsKey('FLUTTER_TEST')) {
        unawaited(OfflineTileStore.ensureDaNangPreloaded());
      }
      if (changed &&
          _isOfflineMap &&
          selected != null &&
          !_isTracking &&
          !_isPreviewingRoute) {
        final b = selected.bounds;
        final area = LatLngBounds(LatLng(b[1], b[0]), LatLng(b[3], b[2]));
        if (_position == null || !area.contains(_currentPosition)) {
          _isLockedToGPS = false;
          _mapController.fitCamera(CameraFit.bounds(
              bounds: area, maxZoom: 15, padding: const EdgeInsets.all(38)));
        }
      }
    } catch (e) {
      _message('Không đọc được bản đồ đã tải.');
    } finally {
      store.dispose();
      if (mounted) setState(() => _mapsReady = true);
    }
  }

  bool _isPositionInOfflinePack(LatLng point) {
    final pack = _offlinePack;
    if (pack == null) return false;
    final b = pack.bounds;
    return point.longitude >= b[0] &&
        point.longitude <= b[2] &&
        point.latitude >= b[1] &&
        point.latitude <= b[3];
  }

  Future<void> _toggleOfflineMap() async {
    if (demo == null && !_isOfflineMap && _offlinePack == null) {
      _message('Tải hoặc chọn một gói để bật bản đồ ngoại tuyến.');
      await _openOfflineMapManager();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    if (demo != null) {
      demo!.offline = !_isOfflineMap;
    } else {
      await prefs.setBool('use_offline_map', !_isOfflineMap);
    }
    await _loadOfflineMapSelection();
  }

  Future<void> _openOfflineMapManager() async {
    if (demo != null) {
      _message(
          'Tải gói ${demo!.trail.offlinePackId} ở Trang chủ trước khi vào mô phỏng.');
      return;
    }
    final b = _mapController.camera.visibleBounds;
    final suggestions = <OfflineMapPack>[if (_corridor != null) _corridor!];
    final region = OfflineMapPack.region([b.west, b.south, b.east, b.north]);
    try {
      if (region.tileCount > 0) suggestions.add(region);
    } on FormatException catch (e) {
      _message('Vùng màn hình quá lớn. ${e.message}');
    }
    if (_corridorError != null) _message('Hành lang GPX. $_corridorError');
    await context.push('/offline-maps', extra: suggestions);
    if (mounted) await _loadOfflineMapSelection();
  }

  Future<void> _restoreSavedWaypoints() async {
    try {
      final points = await sl<NavigationLocalDatasource>().getAllWaypoints();
      if (!mounted) return;
      setState(() {
        _waypointEntities
          ..clear()
          ..addAll(points);
      });
    } catch (error) {
      debugPrint('Could not restore saved waypoints: $error');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    OfflineTileStore.daNangPreloadProgress.removeListener(_onPreloadChanged);
    _recorder.removeListener(_changed);
    unawaited(_recorder.detach());
    _compassSub?.cancel();

    _searchController.dispose();
    _pulseController.dispose();
    _mapController.dispose();
    _dio.close();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────

  void _startCompass() {
    if (demo != null) return;
    _compassSub = FlutterCompass.events?.listen(
      (CompassEvent event) {
        if (!mounted) return;

        final heading = event.heading;

        if (heading == null || !heading.isFinite) return;

        final degrees = (heading + 360) % 360;
        if (_heading != null && (_heading! - degrees).abs() < 2) return;
        setState(() => _heading = degrees);
      },
      onError: (Object error) {
        if (mounted) setState(() => _heading = null);
      },
    );
  }

  Future<void> _showGuide() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Cách dùng bản đồ',
                  style: Theme.of(sheet).textTheme.titleLarge),
              const SizedBox(height: 14),
              const Text(
                  '1. Bật vị trí chính xác cho TrekGuard và ra nơi thoáng. '
                  'Số sau dấu ± càng nhỏ thì vị trí càng chính xác.'),
              const SizedBox(height: 10),
              const Text(
                  '2. Nhấn “Bắt đầu đi” để ghi tự do. Muốn đi theo tuyến, '
                  'chọn “Tuyến khác” hoặc nhập GPX trước khi bắt đầu. '
                  'Tải bản đồ trước khi mất mạng.'),
              const SizedBox(height: 10),
              const Text(
                  '3. Nhấn giữ bản đồ để ghim điểm, ghi chú và chụp ảnh. '
                  'Khi nghỉ, nhấn “Tạm dừng”, sau đó “Tiếp tục”.'),
              const SizedBox(height: 10),
              const Text('4. Chọn “Kết thúc chuyến” rồi “Lưu chuyến”. '
                  'Vào Lộ Trình để xem lại, xuất GPX hoặc xóa chuyến.'),
              const Divider(height: 26),
              const Text('Sai số đến 25 m cho phép cảnh báo lệch tuyến GPX. '
                  'Trên 25 đến 50 m vẫn ghi được nhưng tạm ngưng cảnh báo. '
                  'Trên 50 m, ứng dụng bỏ qua điểm đó.'),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => Navigator.pop(sheet, 'gps'),
                icon: const Icon(Icons.my_location),
                label: const Text('Thử định vị lại'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheet, 'settings'),
                child: const Text('Mở cài đặt quyền vị trí'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheet, 'gpx'),
                child: const Text('Nhập tuyến GPX'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'settings') {
      _returnedFromSettings = true;
      await Geolocator.openAppSettings();
    } else if (action == 'gps') {
      await _recorder.retry();
      if (mounted) setState(() => _isLockedToGPS = true);
    } else if (action == 'gpx') {
      await _importGpxRoute();
    }
  }

  /// Đưa bản đồ về vị trí hiện tại
  Future<void> _centerOnLocation() async {
    if (!_recorder.reliable) {
      final settings = _recorder.issue?.settings;
      if (settings != null) {
        _returnedFromSettings = true;
        await settings();
      } else if (_currentAccuracy != null ||
          _recorder.issue?.message == 'Chưa có sai số GPS') {
        await _showGuide();
        return;
      } else {
        await _recorder.retry();
      }
      if (!mounted || !_recorder.reliable) return;
    }
    setState(() => _isLockedToGPS = true);
    _mapController.move(_currentPosition, 16.5);
  }

  Future<void> _startNavigationFromPreview() async {
    if (_busy || _initializing || _preparing) return;
    _preparing = true;
    try {
      await _prepareJourney();
    } catch (_) {
      _message('Không mở được phần chuẩn bị. Hãy thử lại.');
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  Future<void> _toggleTracking({
    bool finish = false,
    bool persistDemo = true,
  }) async {
    if (_busy || _initializing) return;
    setState(() => _busy = true);
    try {
      if (finish || _isTracking) {
        final finishedDemoId = finish && demo != null ? _displayedTripId : null;
        await _recorder.pause(finish: finish);
        if (!mounted) return;
        if (finishedDemoId != null && persistDemo) {
          await demo!.persistTripToRealArchive(finishedDemoId);
          _message('Đã lưu chuyến mô phỏng và ảnh vào Lộ Trình!');
        }
        if (finish &&
            _displayedTripId != null &&
            GoRouter.maybeOf(context) != null) {
          await context.push('/trail/$_displayedTripId');
          if (mounted) await _restoreSavedWaypoints();
        } else if (finish) {
          _message(
              'Đã lưu chuyến · ${_trackPoints.length} điểm · ${_totalDistanceKm.toStringAsFixed(2)} km');
        }
      } else {
        if (!_recorder.reliable) {
          _message(_recorder.issue?.message ??
              'Chờ GPS chính xác trong phạm vi 50 m.');
          await _centerOnLocation();
          return;
        }
        await _recorder.startOrResume();
        if (!mounted) return;
        setState(() {
          _isPreviewingRoute = false;
          _showGpsInfo = false;
          _isLockedToGPS = true;
          _isReturningAlongTrack = false;
        });
        if (_position != null) _mapController.move(_currentPosition, 16);
      }
    } catch (error) {
      _message('Không thể cập nhật hành trình. $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  double _distanceToNextPointMeters() {
    final route = _gpxCoordinates ?? _routePoints;
    if (route.length < 2 || _position == null) return 0;
    final nextIndex =
        (_routeProgressIndex + 1).clamp(0, route.length - 1).toInt();
    return _haversineKm(_currentPosition, route[nextIndex]) * 1000;
  }

  ({String direction, double meters})? _nearestRouteGuidance() {
    final match = _offRouteMonitor.match;
    if (match == null || _position == null) return null;
    return (
      direction: _bearingToCardinal(_bearing(_currentPosition, match.point)),
      meters: match.meters
    );
  }

  String _nextRouteDirection() {
    final route = _gpxCoordinates ?? _routePoints;
    if (route.length < 2 || _position == null) return '--';
    final nextIndex =
        (_routeProgressIndex + 1).clamp(0, route.length - 1).toInt();
    return _bearingToCardinal(
      _bearing(_currentPosition, route[nextIndex]),
    );
  }

  Future<void> _confirmFinishTracking() async {
    var persistDemo = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          backgroundColor: const Color(0xFF1B2232),
          title: const Text(
            'Lưu chuyến đi này?',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Thời gian: ${_formatDuration(_trackElapsed)} · '
                'Quãng đường: ${_totalDistanceKm.toStringAsFixed(2)} km.\n'
                'Chuyến đi sẽ được lưu vào Lịch sử và giữ trên bản đồ để bạn xem lại hoặc xuất GPX.',
                style: const TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
              if (demo != null) ...[
                const SizedBox(height: 10),
                CheckboxListTile(
                  value: persistDemo,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AppTheme.safeColor,
                  onChanged: (v) => update(() => persistDemo = v ?? true),
                  title: const Text(
                    'Lưu vào Lộ Trình (giữ cả sau khi thoát mô phỏng)',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child:
                  const Text('Hủy', style: TextStyle(color: Colors.white70)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.safeColor,
                foregroundColor: Colors.black,
              ),
              child: const Text('Lưu chuyến'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && mounted) {
      await _finishTracking(persistDemo: persistDemo);
    }
  }

  Future<void> _openMapToolsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151B28),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Công cụ bản đồ',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                  leading: const Icon(Icons.sos, color: Colors.redAccent),
                  title: const Text('SOS • Vị trí của tôi'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    context.push('/sos');
                  }),
              ListTile(
                leading:
                    const Icon(Icons.search_rounded, color: AppTheme.safeColor),
                title: const Text('Tìm kiếm địa điểm',
                    style: TextStyle(color: Colors.white)),
                subtitle: Text(
                  _isOfflineMap
                      ? 'Không khả dụng khi đang bật chế độ bản đồ offline'
                      : 'Tìm địa điểm qua OpenStreetMap',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  if (_isOfflineMap) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Tìm kiếm online không khả dụng ở chế độ offline.'),
                      ),
                    );
                  } else {
                    setState(() => _showSearch = true);
                  }
                },
              ),
              if (_gpxRoute != null) ...[
                ListTile(
                    leading: const Icon(Icons.route),
                    title: const Text('Xem toàn tuyến GPX'),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _previewRoute();
                    }),
                if (demo == null)
                  ListTile(
                      leading: const Icon(Icons.layers_clear),
                      title: const Text('Bỏ tuyến GPX'),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        _clearImportedRoute();
                      }),
              ],
              if (_routePoints.isNotEmpty)
                ListTile(
                    leading: const Icon(Icons.clear),
                    title: const Text('Bỏ chỉ đường'),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _clearRoute();
                    }),
              if (_trackSegments.any((s) => s.length >= 2))
                ListTile(
                    leading: const Icon(Icons.undo),
                    title: const Text('Xem đường quay lại theo vết'),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _navigateBackAlongTrack();
                    }),
              SwitchListTile(
                secondary: const Icon(Icons.info_outline_rounded,
                    color: Colors.blueAccent),
                title: const Text('Thông tin GPS chi tiết',
                    style: TextStyle(color: Colors.white)),
                value: _showGpsInfo,
                activeColor: AppTheme.safeColor,
                onChanged: (val) {
                  Navigator.of(sheetCtx).pop();
                  setState(() => _showGpsInfo = val);
                },
              ),
              ListTile(
                leading: const Icon(Icons.add_location_rounded,
                    color: Colors.amberAccent),
                title: const Text('Thêm waypoint',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _addWaypoint();
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_rounded,
                    color: Colors.pinkAccent),
                title: const Text('Chụp ảnh kỷ niệm',
                    style: TextStyle(color: Colors.white)),
                subtitle: Text(
                  demo != null
                      ? 'Camera, thư viện hoặc tạo ảnh mô phỏng tức thì'
                      : 'Chụp ảnh hoặc chọn từ thư viện',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _capturePhotoMemory();
                },
              ),
              ListTile(
                leading: const Icon(Icons.download_for_offline_rounded,
                    color: AppTheme.safeColor),
                title: const Text('Quản lý bản đồ offline',
                    style: TextStyle(color: Colors.white)),
                subtitle: Text(
                  _isOfflineMap
                      ? 'Đang dùng bản đồ offline'
                      : 'Tải địa hình theo vùng hoặc dọc tuyến GPX',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
                trailing: Switch(
                  value: _isOfflineMap,
                  activeColor: AppTheme.safeColor,
                  onChanged: (_) {
                    Navigator.of(sheetCtx).pop();
                    _toggleOfflineMap();
                  },
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _openOfflineMapManager();
                },
              ),
              if (demo == null)
                ListTile(
                    leading: const Icon(Icons.folder),
                    title: const Text('Thư viện GPX'),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _library();
                    }),
              if (demo == null)
                ListTile(
                  leading: const Icon(Icons.file_open_rounded,
                      color: Colors.amberAccent),
                  title: const Text('Nhập tuyến GPX từ máy',
                      style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _importGpxRoute();
                  },
                ),
              if (_trackPoints.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.ios_share_rounded,
                      color: Colors.lightBlueAccent),
                  title: const Text('Xuất GPX chuyến hiện tại',
                      style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _exportCurrentTrackGpx();
                  },
                ),
              ListTile(
                leading:
                    const Icon(Icons.history_rounded, color: Colors.white70),
                title: const Text('Lịch sử chuyến đi & ảnh',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  context.go('/trail');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportCurrentTrackGpx() async {
    final id = _displayedTripId;
    if (id != null) await exportTripGpx(context, id);
  }

  Future<void> _openNearbyTrailsSheet() async {
    await _loadOfflineMapSelection();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151B28),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => NearbyTrailsSheet(
        userPosition: _position,
        fallbackPosition: _defaultCenter,
        downloadedPackIds: _downloadedPackIds,
        onSelectTrail: (trail) {
          Navigator.of(sheetCtx).pop();
          _selectTrailFromCatalog(trail);
        },
      ),
    );
  }

  Future<void> _selectTrailFromCatalog(TrekkingTrail trail) async {
    try {
      if (demo != null) return;
      final library = sl<GpxLibrary>();
      final id = await library.save(await trail.loadGpxRoute());
      if (!mounted) return;
      final route = await library.select(id);
      _recorder.setRoute(route);
      if (mounted) _refreshRoute(true, trail: trail);
    } catch (error) {
      _message('Không thể tải tuyến ${trail.name}. $error');
    }
  }

  void _navigateBackAlongTrack() {
    if (_trackPoints.length < 2) return;
    final reverseTrack = _trackPoints.reversed.toList(growable: false);
    setState(() {
      _routePoints = reverseTrack;
      _destinationPoint = reverseTrack.last;
      _destinationName = 'Điểm bắt đầu · quay lại theo vết';
      _isStraightLineFallback = false;
      _isReturningAlongTrack = true;
    });
    _isLockedToGPS = false;
    try {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(reverseTrack),
          padding: const EdgeInsets.all(80),
        ),
      );
    } catch (error) {
      debugPrint('Could not fit return track on map: $error');
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Đường quay về được tạo từ track đã lưu, dùng được offline.'),
      ),
    );
  }

  Future<void> _finishTracking({bool persistDemo = true}) =>
      _toggleTracking(finish: true, persistDemo: persistDemo);

  // ─────────────────────────────────────────────────────────────────────────
  // Waypoints
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _addWaypointAt(LatLng position) async {
    final gpsPoint = GpsPoint(
      latitude: position.latitude,
      longitude: position.longitude,
      altitude: position == _position ? _currentAltitude : null,
      accuracy: position == _position ? _currentAccuracy : null,
      recordedAt: demo?.time ?? DateTime.now(),
    );

    await showDialog<WaypointEntity>(
      context: context,
      builder: (ctx) => WaypointDialog(
        currentPosition: gpsPoint,
        onSave: (waypoint) async {
          try {
            var tripId = _displayedTripId ?? _standaloneId;
            if (tripId == null) {
              final waypointTrip = await sl<TripLocalDatasource>().createTrip(
                name:
                    'Điểm đã lưu ${DateTime.now().toLocal().toString().substring(0, 10)}',
                notes: 'Chuyến chứa waypoint được tạo tự động',
              );
              tripId = waypointTrip.id;
              await sl<TripLocalDatasource>().endTrip(tripId);
              _standaloneId = tripId;
            }
            final saved = await sl<NavigationLocalDatasource>().addWaypoint(
              tripId: tripId,
              name: waypoint.name,
              position: waypoint.position,
              note: waypoint.note,
              category: waypoint.category,
              photoPath: waypoint.photoPath,
            );
            if (!mounted) return;
            setState(() => _waypointEntities.add(saved));
          } catch (error) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Không thể lưu waypoint: $error')),
              );
            }
            rethrow;
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('📍 Đã ghim "${waypoint.name}"'),
            ),
          );
        },
      ),
    );
  }

  void _addWaypoint() {
    if (!_recorder.reliable) {
      _message('Chờ GPS ổn định hoặc nhấn giữ vị trí trên bản đồ.');
      return;
    }
    _addWaypointAt(_currentPosition);
  }

  void _showWaypointInfo(WaypointEntity wp) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1B2232),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) {
        final catInfo = _categoryInfo(wp.category);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: catInfo.$2.withAlpha(40),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      catInfo.$1,
                      color: catInfo.$2,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          wp.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${wp.position.latitude.toStringAsFixed(5)}, '
                          '${wp.position.longitude.toStringAsFixed(5)}',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white54,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Text((wp.capturedAt ?? wp.position.recordedAt)
                  .toLocal()
                  .toString()
                  .substring(0, 19)),
              if (wp.note != null && wp.note!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  wp.note!,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
              if (wp.photoPath != null) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(wp.photoPath!),
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.broken_image),
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                PhotoActions(
                    waypoint: wp,
                    onRemoved: () {
                      Navigator.pop(context);
                      _restoreSavedWaypoints();
                    }),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        try {
                          await sl<NavigationLocalDatasource>()
                              .deleteWaypoint(wp.id);
                          if (mounted)
                            setState(() => _waypointEntities.remove(wp));
                        } catch (e) {
                          _message('Không xóa được mốc.');
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.dangerColor,
                        side: const BorderSide(
                          color: AppTheme.dangerColor,
                        ),
                      ),
                      icon: const Icon(Icons.delete_rounded),
                      label: const Text('Xóa mốc'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _fetchRoute(
                          LatLng(
                            wp.position.latitude,
                            wp.position.longitude,
                          ),
                          wp.name,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.safeColor,
                        foregroundColor: Colors.black,
                      ),
                      icon: const Icon(Icons.directions_rounded),
                      label: const Text('Dẫn đường'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Chụp ảnh kỷ niệm
  // ─────────────────────────────────────────────────────────────────────────

  Future<String> _createDemoSnapshotImage(
    LatLng pos,
    double? altitude,
    DateTime capturedAt,
  ) async {
    const width = 960.0;
    const height = 540.0;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);

    final bgPaint = ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset.zero,
        const ui.Offset(width, height),
        const [Color(0xFF0E3A2F), Color(0xFF10242C), Color(0xFF1D3557)],
        const [0.0, 0.55, 1.0],
      );
    canvas.drawRect(const ui.Rect.fromLTWH(0, 0, width, height), bgPaint);

    // Stylized mountain silhouette
    final peakPath = ui.Path()
      ..moveTo(0, height)
      ..lineTo(0, 380)
      ..lineTo(180, 250)
      ..lineTo(350, 340)
      ..lineTo(570, 175)
      ..lineTo(760, 315)
      ..lineTo(width, 225)
      ..lineTo(width, height)
      ..close();
    canvas.drawPath(
      peakPath,
      ui.Paint()..color = const Color(0x40FFFFFF),
    );

    void drawText(String text, double y, double size,
        {Color color = Colors.white,
        FontWeight weight = FontWeight.w600}) {
      final builder = ui.ParagraphBuilder(
        ui.ParagraphStyle(textAlign: TextAlign.left, maxLines: 2),
      )
        ..pushStyle(ui.TextStyle(
          color: color,
          fontSize: size,
          fontWeight: weight,
        ))
        ..addText(text);
      final p = builder.build()
        ..layout(const ui.ParagraphConstraints(width: width - 96));
      canvas.drawParagraph(p, ui.Offset(48, y));
    }

    drawText(
      'TREKGUARD AI · ẢNH MÔ PHỎNG',
      52,
      24,
      color: AppTheme.safeColor,
      weight: FontWeight.w800,
    );
    drawText(
      demo?.trail.name ?? 'Hành trình mô phỏng',
      102,
      36,
      weight: FontWeight.w800,
    );
    drawText(
      'Tọa độ: ${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}'
      '${altitude == null ? '' : '  ·  Cao độ: ${altitude.toStringAsFixed(0)} m'}',
      385,
      24,
    );
    drawText(
      'Thời điểm mô phỏng: ${capturedAt.toLocal().toString().substring(0, 19)}',
      432,
      22,
      color: Colors.white70,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    try {
      final bytes =
          (await image.toByteData(format: ui.ImageByteFormat.png))!
              .buffer
              .asUint8List();
      final tempDir = await getTemporaryDirectory();
      final out = File(
        '${tempDir.path}/demo_photo_${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await out.writeAsBytes(bytes, flush: true);
      return out.path;
    } finally {
      image.dispose();
      picture.dispose();
    }
  }

  Future<void> _capturePhotoMemory() async {
    if (!_recorder.reliable) {
      _message('Chờ GPS ổn định để chụp ảnh tại vị trí hiện tại.');
      return;
    }
    final pos = _currentPosition;
    final altitude = _currentAltitude;
    final accuracy = _currentAccuracy;
    final capturedAt = demo?.time ?? DateTime.now();
    final capturedDistanceKm = _totalDistanceKm;
    final capturedElapsedSeconds = _trackElapsed.inSeconds;
    final capturedSpeedMps =
        _currentSpeed == null ? null : math.max(0.0, _currentSpeed!);

    final choice = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: const Color(0xFF151B28),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            const Text(
              'Thêm ảnh kỷ niệm',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            ListTile(
              leading:
                  const Icon(Icons.camera_alt_rounded, color: Colors.pinkAccent),
              title: const Text('Chụp ảnh bằng Camera'),
              onTap: () => Navigator.pop(sheetCtx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded,
                  color: Colors.lightBlueAccent),
              title: const Text('Chọn ảnh từ Thư viện'),
              onTap: () => Navigator.pop(sheetCtx, 'gallery'),
            ),
            if (demo != null)
              ListTile(
                leading: const Icon(Icons.auto_awesome_rounded,
                    color: Colors.orangeAccent),
                title: const Text('Tạo ảnh mô phỏng tức thì'),
                subtitle: const Text(
                  'Dùng khi máy ảo không có camera',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                onTap: () => Navigator.pop(sheetCtx, 'demo_snapshot'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    try {
      String? savedPath;
      if (choice == 'demo_snapshot') {
        savedPath = await _createDemoSnapshotImage(pos, altitude, capturedAt);
      } else {
        final XFile? photo = await _picker.pickImage(
          source: choice == 'camera'
              ? ImageSource.camera
              : ImageSource.gallery,
          imageQuality: 85,
          maxWidth: 1920,
        );
        if (photo == null || !mounted) return;
        savedPath = photo.path;
      }

      if (!mounted) return;

      final gpsPoint = GpsPoint(
        latitude: pos.latitude,
        longitude: pos.longitude,
        altitude: altitude,
        accuracy: accuracy,
        recordedAt: capturedAt,
      );

      var tripId = _displayedTripId ?? _standaloneId;
      if (tripId == null) {
        final photoTrip = await sl<TripLocalDatasource>().createTrip(
          name:
              'Kỷ niệm ${capturedAt.toLocal().toString().substring(0, 10)}',
          notes: demo != null
              ? 'Mô phỏng · ảnh kỷ niệm'
              : 'Chuyến chứa ảnh kỷ niệm được tạo tự động',
        );
        tripId = photoTrip.id;
        await sl<TripLocalDatasource>().endTrip(tripId);
        _standaloneId = tripId;
      }
      final localTime = capturedAt.toLocal();
      final wp = await sl<NavigationLocalDatasource>().addWaypoint(
        tripId: tripId,
        name:
            'Ảnh kỷ niệm ${localTime.hour}:${localTime.minute.toString().padLeft(2, '0')}',
        position: gpsPoint,
        category: 'memory',
        photoPath: savedPath,
        capturedAt: capturedAt,
        distanceKmAtCapture: capturedDistanceKm,
        elapsedSecondsAtCapture: capturedElapsedSeconds,
        speedMpsAtCapture: capturedSpeedMps,
      );

      if (!mounted) return;
      setState(() => _waypointEntities.add(wp));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('📸 Đã lưu ảnh kỷ niệm lên bản đồ!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Lỗi chụp ảnh: $e')),
        );
      }
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Tìm kiếm địa điểm (Nominatim)
  // ─────────────────────────────────────────────────────────────────────────

  void _onSearchChanged(String query) {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }
  }

  Future<void> _searchLocations(String query) async {
    if (_isOfflineMap) return;
    setState(() => _isSearching = true);

    try {
      final resp = await _dio.get<dynamic>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': query,
          'format': 'json',
          'limit': 8,
          'accept-language': 'vi,en',
        },
        options: Options(
          headers: {'User-Agent': 'TrekGuardAI/1.0'},
        ),
      );

      if (!mounted) return;

      final results = (resp.data as List).map((item) {
        return _SearchResult(
          displayName: item['display_name'] as String,
          position: LatLng(
            double.parse(item['lat'] as String),
            double.parse(item['lon'] as String),
          ),
        );
      }).toList();

      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _searchResults = [];
          _isSearching = false;
        });
      }
    }
  }

  void _selectSearchResult(_SearchResult result) {
    _searchController.text = result.displayName.split(',').first.trim();

    setState(() {
      _showSearch = false;
      _searchResults = [];
    });

    _mapController.move(result.position, 15);

    _fetchRoute(
      result.position,
      result.displayName.split(',').first.trim(),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Routing (OSRM → beeline fallback)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _fetchRoute(LatLng destination, String name) async {
    if (!_recorder.reliable) {
      _message('Chờ tín hiệu GPS để chỉ đường.');
      return;
    }
    if (_isOfflineMap) {
      setState(() {
        _routePoints = [_currentPosition, destination];
        _destinationPoint = destination;
        _destinationName = name;
        _isStraightLineFallback = true;
        _isReturningAlongTrack = false;
      });
      _message('Đường thẳng tham khảo đến điểm mốc.');
      return;
    }
    setState(() {
      _destinationPoint = destination;
      _destinationName = name;
      _routePoints = [];
      _isStraightLineFallback = false;
      _isReturningAlongTrack = false;
    });

    final from = _currentPosition;

    try {
      final url = 'https://router.project-osrm.org/route/v1/foot/'
          '${from.longitude},${from.latitude};'
          '${destination.longitude},${destination.latitude}'
          '?overview=full&geometries=geojson';

      final resp = await _dio.get<dynamic>(
        url,
        options: Options(
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );

      final routes = resp.data['routes'] as List;

      if (routes.isNotEmpty) {
        final coords = (routes[0]['geometry']['coordinates'] as List)
            .map(
              (c) => LatLng(
                (c[1] as num).toDouble(),
                (c[0] as num).toDouble(),
              ),
            )
            .toList();

        setState(() {
          _routePoints = coords;
          _isStraightLineFallback = false;

          if (!_isTracking) _isPreviewingRoute = true;
        });
        return;
      }
    } catch (_) {
      // offline → beeline fallback
    }

    // Beeline fallback
    if (!mounted) return;

    setState(() {
      _routePoints = [from, destination];
      _isStraightLineFallback = true;

      if (!_isTracking) _isPreviewingRoute = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          '📡 Offline – hiển thị đường thẳng (beeline)',
        ),
      ),
    );
  }

  void _clearRoute() {
    setState(() {
      _routePoints = [];
      _isStraightLineFallback = false;
      _destinationPoint = null;
      _destinationName = null;
      _isReturningAlongTrack = false;
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Math helpers
  // ─────────────────────────────────────────────────────────────────────────

  double _haversineKm(LatLng a, LatLng b) {
    const r = 6371.0;

    final dLat = _deg2rad(b.latitude - a.latitude);
    final dLon = _deg2rad(b.longitude - a.longitude);

    final sinDLat = math.sin(dLat / 2);
    final sinDLon = math.sin(dLon / 2);

    final x = sinDLat * sinDLat +
        math.cos(_deg2rad(a.latitude)) *
            math.cos(_deg2rad(b.latitude)) *
            sinDLon *
            sinDLon;

    return 2 * r * math.asin(math.sqrt(x));
  }

  Future<void> _importGpxRoute() => _library(pick: true);

  Future<void> _clearImportedRoute() async {
    if (demo != null) return;
    try {
      await sl<GpxLibrary>().clear();
      _recorder.setRoute(null);
      if (mounted) _refreshRoute(false);
    } catch (_) {
      _message('Không bỏ được tuyến. Hãy thử lại.');
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  double _deg2rad(double deg) => deg * math.pi / 180;

  double _bearing(LatLng from, LatLng to) {
    final lat1 = _deg2rad(from.latitude);
    final lat2 = _deg2rad(to.latitude);
    final dLon = _deg2rad(to.longitude - from.longitude);

    final y = math.sin(dLon) * math.cos(lat2);

    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);

    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  String _bearingToCardinal(double deg) {
    const dirs = [
      'Bắc',
      'Đông Bắc',
      'Đông',
      'Đông Nam',
      'Nam',
      'Tây Nam',
      'Tây',
      'Tây Bắc',
    ];

    return dirs[((deg + 22.5) / 45).floor() % 8];
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');

    return '$h:$m:$s';
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Category helpers
  // ─────────────────────────────────────────────────────────────────────────

  (IconData, Color) _categoryInfo(String cat) {
    switch (cat) {
      case 'water':
        return (Icons.water_drop_rounded, Colors.blueAccent);
      case 'camp':
        return (Icons.cabin_rounded, AppTheme.safeColor);
      case 'danger':
        return (Icons.warning_rounded, AppTheme.dangerColor);
      case 'viewpoint':
        return (Icons.photo_camera_rounded, Colors.purpleAccent);
      case 'shelter':
        return (Icons.roofing_rounded, Colors.orangeAccent);
      case 'summit':
        return (Icons.landscape_rounded, Colors.tealAccent);
      case 'memory':
        return (Icons.photo_rounded, Colors.pinkAccent);
      default:
        return (Icons.location_on_rounded, Colors.amberAccent);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────

  // Build
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final position = _position;
    final hasRoute = _routePoints.length >= 2;
    final hasTrack = _trackSegments.any((seg) => seg.length >= 2) ||
        _trackPoints.length >= 2;
    final gpxRoute = _gpxRoute;
    final gpxPoints = gpxRoute?.points ?? const <GpxRoutePoint>[];
    final gpxPositions = _gpxCoordinates ?? const <LatLng>[];
    final gpxElevations = _isPreviewingRoute ? _elevations : const <double>[];
    final hasJourneyTrack = _isTracking || _isTrackPaused || _isTrackSaved;
    final totalRouteKm = _recorder.routeKm;
    final completionPct = totalRouteKm > 0
        ? (((totalRouteKm - _remainingRouteKm) / totalRouteKm) * 100)
            .clamp(0, 100)
            .round()
        : 0;
    final isCompassCompact = _compassCompactOverride ?? true;
    final hasActiveNavHud = _isTracking && (gpxPoints.length >= 2 || hasRoute);
    final navGuidance = _nearestRouteGuidance();
    final isPreEntryFar = _offRouteMonitor.isOffRoute &&
        !_recorder.hasJoinedRoute &&
        navGuidance != null &&
        navGuidance.meters > 500;
    final preloadProgress = OfflineTileStore.daNangPreloadProgress.value;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      bottomNavigationBar: SafeArea(
          top: false,
          child: InkWell(
            onTap: () => showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                      title: const Text('Nguồn bản đồ'),
                      content: SingleChildScrollView(
                          child: SelectableText(_isOfflineMap
                              ? '$terrainCredits\nĐường và địa danh quanh 3 tuyến mẫu © OpenStreetMap contributors · ODbL 1.0\nhttps://www.openstreetmap.org/copyright'
                              : '© OpenStreetMap contributors · ODbL 1.0\nhttps://www.openstreetmap.org/copyright')),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Đóng'))
                      ],
                    )),
            child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                    _isOfflineMap
                        ? 'Mapzen · USGS · NOAA · © OpenStreetMap contributors'
                        : '© OpenStreetMap contributors · ODbL',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11))),
          )),
      body: Stack(
        children: [
          // ═══════════════════════════════════════════
          // 1. FLUTTER MAP
          // ═══════════════════════════════════════════
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _defaultCenter,
              initialZoom: 15,
              maxZoom: 18.4,
              minZoom: _isOfflineMap ? 9 : 3,
              backgroundColor: const Color(0xFF1A2230),
              onPositionChanged: (camera, hasGesture) {
                if (hasGesture && _isLockedToGPS) {
                  setState(() => _isLockedToGPS = false);
                }
              },
              onLongPress: (tapPos, latLng) => _addWaypointAt(latLng),
            ),
            children: [
              // Always keep a preloaded Da Nang terrain fallback underneath online tiles
              // so Da Nang never goes blank when internet drops.
              if (!_isOfflineMap &&
                  _daNangTerrain != null &&
                  _offlineTileRoot != null)
                TileLayer(
                  key: const ValueKey('danang_fallback'),
                  urlTemplate: '$_offlineTileRoot/da_nang/{z}/{x}/{y}.png',
                  tileProvider: _daNangTerrain!,
                  userAgentPackageName: 'com.example.trekguard_ai',
                  minNativeZoom: 10,
                  maxNativeZoom: 14,
                  panBuffer: 0,
                ),
              // Online OSM tiles (only after checking offline preference so
              // offline mode never sends unwanted network requests)
              if (_mapsReady && !_isOfflineMap)
                TileLayer(
                  key: const ValueKey('online'),
                  urlTemplate: OfflineTileStore.tileServerTemplate,
                  tileProvider: InteractiveTiles(),
                  userAgentPackageName: 'com.example.trekguard_ai',
                  minNativeZoom: 0,
                  maxNativeZoom: 19,
                  panBuffer: 0,
                ),
              // Active offline terrain pack
              if (_isOfflineMap && _offlinePack != null && _terrain != null)
                TileLayer(
                  key: ValueKey(_offlinePackId),
                  urlTemplate: '$_offlineTileRoot/$_offlinePackId/{z}/{x}/{y}.png',
                  tileProvider: _terrain!,
                  userAgentPackageName: 'com.example.trekguard_ai',
                  minNativeZoom: 10,
                  maxNativeZoom: 14,
                  panBuffer: 0,
                ),
              if (_isOfflineMap && _offlinePack != null)
                FutureBuilder(
                    future: _roads,
                    builder: (ctx, snapshot) {
                      final layers = snapshot.data;
                      if (layers == null) return const SizedBox.shrink();
                      final zoom = MapCamera.of(ctx).zoom;
                      return Stack(fit: StackFit.expand, children: [
                        layers.waterways,
                        if (zoom >= 11.5) layers.localRoads,
                        layers.majorRoads,
                        if (zoom >= 11.0) layers.majorLabels,
                        if (zoom >= 13.5) layers.labels,
                      ]);
                    }),
              // 1. Tuyến trekking có sẵn (mỏng & mờ, 3 px)
              if (gpxPositions.length >= 2)
                PolylineLayer(
                  polylines: [
                    for (final path in _recorder.routeSegments)
                      if (path.length >= 2)
                        Polyline(
                          points: path,
                          strokeWidth: 4,
                          color: const Color(0xFF5465C8),
                        ),
                  ],
                ),

              if (_offRouteMonitor.isOffRoute &&
                  _offRouteMonitor.match != null &&
                  _position != null)
                PolylineLayer(polylines: [
                  Polyline(
                    points: [_currentPosition, _offRouteMonitor.match!.point],
                    strokeWidth: 4,
                    color: Colors.redAccent,
                    pattern: StrokePattern.dashed(segments: const [6, 5]),
                  )
                ]),
              // 2. Đoạn đã đi (xanh lá, 4 px, tách đoạn khi tạm dừng)
              if (hasJourneyTrack && hasTrack)
                PolylineLayer(
                  polylines: [
                    for (final seg in (_trackSegments.isNotEmpty
                        ? _trackSegments
                        : [_trackPoints]))
                      if (seg.length >= 2)
                        Polyline(
                          points: seg,
                          strokeWidth: 4,
                          color: AppTheme.safeColor.withAlpha(
                            _isReturningAlongTrack ? 90 : 240,
                          ),
                        ),
                  ],
                ),

              // 3. Đoạn còn lại phía trước (cam đậm nổi bật, 6 px)
              if (hasJourneyTrack && !_isReturningAlongTrack)
                PolylineLayer(
                  polylines: [
                    for (final path in _recorder.ahead)
                      if (path.length >= 2)
                        Polyline(
                          points: path,
                          strokeWidth: 6,
                          color: const Color(0xFFFF7043),
                        ),
                  ],
                ),

              // Quay về theo track / OSRM route
              if (hasRoute)
                PolylineLayer(
                  polylines: [
                    for (final path in _isReturningAlongTrack
                        ? _trackSegments
                        : [_routePoints])
                      if (path.length >= 2)
                        Polyline(
                          points: path,
                          strokeWidth: _isReturningAlongTrack ? 4.5 : 4,
                          color: _isReturningAlongTrack
                              ? Colors.cyanAccent
                              : _isStraightLineFallback
                                  ? Colors.deepPurpleAccent.withAlpha(130)
                                  : Colors.deepPurpleAccent.withAlpha(220),
                          pattern: _isReturningAlongTrack
                              ? StrokePattern.dashed(segments: const [10, 6])
                              : const StrokePattern.solid(),
                        ),
                  ],
                ),

              // Accuracy circle
              if (_currentAccuracy != null && _position != null)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: _currentPosition,
                      radius: _currentAccuracy!,
                      useRadiusInMeter: true,
                      color: Colors.blue.withAlpha(30),
                      borderColor: Colors.blue.withAlpha(100),
                      borderStrokeWidth: 1.5,
                    ),
                  ],
                ),

              // Waypoints layer
              MarkerLayer(
                markers: _waypointEntities.map((wp) {
                  final catInfo = _categoryInfo(wp.category);
                  final isPhoto = wp.photoPath != null;

                  return Marker(
                    point: LatLng(
                      wp.position.latitude,
                      wp.position.longitude,
                    ),
                    width: isPhoto ? 56 : 44,
                    height: isPhoto ? 56 : 44,
                    child: GestureDetector(
                      onTap: () => _showWaypointInfo(wp),
                      child: isPhoto
                          ? _PhotoThumbnailMarker(
                              photoPath: wp.photoPath!,
                            )
                          : _WaypointMarker(
                              icon: catInfo.$1,
                              color: catInfo.$2,
                            ),
                    ),
                  );
                }).toList(),
              ),

              // Destination marker
              if (_destinationPoint != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _destinationPoint!,
                      width: 48,
                      height: 48,
                      child: const _DestinationMarker(),
                    ),
                  ],
                ),

              if (gpxPoints.isNotEmpty)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: gpxPoints.first.position,
                      width: hasJourneyTrack ? 28 : 72,
                      height: hasJourneyTrack ? 28 : 44,
                      child: hasJourneyTrack
                          ? Container(
                              decoration: BoxDecoration(
                                color: Colors.green.shade700,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(Icons.flag_rounded,
                                  color: Colors.white, size: 14),
                            )
                          : _GpxEndpointMarker(
                              label: 'Bắt đầu',
                              color: Colors.greenAccent.shade700,
                              icon: Icons.flag_rounded,
                            ),
                    ),
                    if (gpxPoints.length > 1)
                      Marker(
                        point: gpxPoints.last.position,
                        width: hasJourneyTrack ? 28 : 88,
                        height: hasJourneyTrack ? 28 : 44,
                        child: hasJourneyTrack
                            ? Container(
                                decoration: BoxDecoration(
                                  color: Colors.redAccent,
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: Colors.white, width: 2),
                                ),
                                child: const Icon(Icons.sports_score_rounded,
                                    color: Colors.white, size: 14),
                              )
                            : const _GpxEndpointMarker(
                                label: 'Kết thúc',
                                color: Colors.redAccent,
                                icon: Icons.sports_score_rounded,
                              ),
                      ),
                  ],
                ),

              if (position != null)
                AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (_, __) => MarkerLayer(
                    markers: [
                      Marker(
                        point: position,
                        width: 24,
                        height: 24,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.blue.withAlpha(
                              (_pulseAnim.value * 255).toInt(),
                            ),
                            border: Border.all(
                              color: Colors.white,
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blue.withAlpha(140),
                                blurRadius: 8 * _pulseAnim.value,
                                spreadRadius: 2 * _pulseAnim.value,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          if (_isOfflineMap &&
              (_offlinePack == null ||
                  !_isPositionInOfflinePack(_position ?? _defaultCenter)))
            Positioned(
              top: 132,
              left: 16,
              right: 16,
              child: Material(
                color: const Color(0xEB1B2232),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _toggleOfflineMap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: Colors.amberAccent.withAlpha(160)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.layers_clear_rounded,
                            color: Colors.amberAccent, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _offlinePack == null && preloadProgress != null
                                ? 'Đang tải sẵn nền Đà Nẵng (${(preloadProgress * 100).floor()}%)… Đang hiển thị bản đồ đệm.'
                                : 'Vùng này chưa tải nền offline. Chạm để chuyển về bản đồ Online.',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 2. TOP BAR, STATUS PILLS, HUD & COMPASS (Zero-overlap SafeArea layout)
          // ═══════════════════════════════════════════
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        // Trail title / Search bar (tap when searching)
                        Expanded(
                          child: _showSearch
                              ? AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  decoration: BoxDecoration(
                                    color:
                                        const Color(0xFF161C2A).withAlpha(242),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppTheme.safeColor,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: TextField(
                                    controller: _searchController,
                                    autofocus: true,
                                    onChanged: _onSearchChanged,
                                    onSubmitted: (value) {
                                      if (value.trim().isNotEmpty &&
                                          !_isOfflineMap)
                                        _searchLocations(value.trim());
                                    },
                                    style: const TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      hintText: 'Tìm kiếm địa điểm...',
                                      hintStyle: const TextStyle(
                                        color: Color(0xFFB0BAC9),
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        color: AppTheme.safeColor,
                                      ),
                                      suffixIcon: IconButton(
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          color: Colors.white70,
                                        ),
                                        onPressed: () => setState(() {
                                          _showSearch = false;
                                          _searchController.clear();
                                          _searchResults = [];
                                        }),
                                      ),
                                      border: InputBorder.none,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 10,
                                      ),
                                    ),
                                  ),
                                )
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        const Color(0xFF161C2A).withAlpha(242),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.white24),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.terrain_rounded,
                                        color: AppTheme.safeColor,
                                        size: 19,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          gpxRoute?.name ?? 'Bản đồ',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                        const SizedBox(width: 6),

                        // Nút 1: Tuyến khác
                        ElevatedButton.icon(
                          onPressed:
                              demo == null ? _openNearbyTrailsSheet : _controls,
                          icon: const Icon(Icons.alt_route_rounded, size: 17),
                          label: Text(
                            demo == null ? 'Tuyến khác' : 'Điều khiển',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color(0xFF161C2A).withAlpha(242),
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                        ),
                        const SizedBox(width: 6),

                        // Menu Công cụ bản đồ
                        _MapIconButton(
                          icon: Icons.more_vert_rounded,
                          color: Colors.white,
                          tooltip: 'Công cụ bản đồ',
                          onPressed: _openMapToolsSheet,
                        ),
                      ],
                    ),

                    const SizedBox(height: 6),
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      InkWell(
                          onTap: _centerOnLocation,
                          child: _MapStatusPill(
                            icon: _recorder.reliable
                                ? Icons.gps_fixed
                                : Icons.gps_off,
                            label: [
                              _recorder.issue?.message ??
                                  (!_recorder.reliable
                                      ? 'Đang chờ GPS'
                                      : _recorder.precise
                                          ? 'GPS'
                                          : 'GPS gần đúng'),
                              if (_currentAccuracy != null)
                                '±${_currentAccuracy!.round()} m',
                            ].join(' · '),
                            color: _recorder.precise
                                ? AppTheme.safeColor
                                : Colors.amberAccent,
                          )),
                      InkWell(
                        onTap: _showGuide,
                        child: const _MapStatusPill(
                          icon: Icons.help_outline,
                          label: 'Hướng dẫn',
                          color: Colors.lightBlueAccent,
                        ),
                      ),
                      if (_isTracking &&
                          _gpxRoute != null &&
                          !_recorder.precise)
                        const _MapStatusPill(
                          icon: Icons.notifications_paused_outlined,
                          label: 'Tạm ngưng báo lệch tuyến · Cần GPS ±25 m',
                          color: Colors.amberAccent,
                        ),
                      if (_isOfflineMap)
                        InkWell(
                            onTap: _openOfflineMapManager,
                            child: _MapStatusPill(
                                icon: Icons.offline_pin_rounded,
                                label: _offlinePack == null
                                    ? 'OFFLINE · CHƯA TẢI NỀN'
                                    : _gpxRoute != null && !_routeCovered
                                        ? 'OFFLINE · THIẾU VÙNG TUYẾN'
                                        : 'OFFLINE · ĐỊA HÌNH',
                                color: AppTheme.safeColor)),
                    ]),

                    // Search results dropdown
                    if (_searchResults.isNotEmpty || _isSearching)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        constraints: const BoxConstraints(
                          maxHeight: 240,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1B2232).withAlpha(240),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _isSearching
                            ? const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppTheme.safeColor,
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                shrinkWrap: true,
                                itemCount: _searchResults.length,
                                separatorBuilder: (_, __) => const Divider(
                                  height: 1,
                                  color: Colors.white10,
                                ),
                                itemBuilder: (_, i) {
                                  final r = _searchResults[i];

                                  return ListTile(
                                    leading: const Icon(
                                      Icons.place_rounded,
                                      color: AppTheme.safeColor,
                                      size: 20,
                                    ),
                                    title: Text(
                                      r.displayName.split(',').first.trim(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                    ),
                                    subtitle: Text(
                                      r.displayName
                                          .split(',')
                                          .skip(1)
                                          .take(2)
                                          .join(',')
                                          .trim(),
                                      style: const TextStyle(
                                        color: Colors.white54,
                                        fontSize: 11,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    dense: true,
                                    onTap: () => _selectSearchResult(r),
                                  );
                                },
                              ),
                      ),

                    // Row 3: Active Nav HUD (only when active) + Compact Compass
                    if (!_showSearch && _searchResults.isEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Active Nav HUD (only visible during active trip / off-route / return)
                          Expanded(
                            child: (hasActiveNavHud ||
                                    (_isTracking &&
                                        _offRouteMonitor.isOffRoute) ||
                                    _isReturningAlongTrack)
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _offRouteMonitor.isOffRoute
                                          ? const Color(0xF23B1818)
                                          : const Color(0xF2161C2A),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: _offRouteMonitor.isOffRoute
                                            ? Colors.orangeAccent
                                            : _isReturningAlongTrack
                                                ? Colors.cyanAccent
                                                    .withAlpha(180)
                                                : const Color(0xFFFF7043)
                                                    .withAlpha(180),
                                        width: 1.5,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.black38,
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              _offRouteMonitor.isOffRoute
                                                  ? Icons.warning_amber_rounded
                                                  : _isReturningAlongTrack
                                                      ? Icons.undo_rounded
                                                      : Icons
                                                          .navigation_rounded,
                                              color: _offRouteMonitor.isOffRoute
                                                  ? Colors.orangeAccent
                                                  : _isReturningAlongTrack
                                                      ? Colors.cyanAccent
                                                      : const Color(0xFFFF7043),
                                              size: 18,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                _offRouteMonitor.isOffRoute
                                                    ? navGuidance == null
                                                        ? 'LỆCH TUYẾN · Chờ GPS'
                                                        : isPreEntryFar
                                                            ? 'CHƯA VÀO TUYẾN (cách ${(navGuidance.meters / 1000).toStringAsFixed(1)} km)'
                                                            : 'LỆCH TUYẾN (${navGuidance.meters.round()} m)'
                                                    : _isReturningAlongTrack
                                                        ? 'Quay về điểm đầu'
                                                        : 'Hướng tham khảo: ${_nextRouteDirection()} · ${_distanceToNextPointMeters().round()} m',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${_remainingRouteKm.toStringAsFixed(2)} km',
                                              style: TextStyle(
                                                color:
                                                    _offRouteMonitor.isOffRoute
                                                        ? Colors.orangeAccent
                                                        : const Color(
                                                            0xFFFFAB91,
                                                          ),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (_offRouteMonitor.isOffRoute &&
                                            navGuidance != null) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            isPreEntryFar
                                                ? 'Đi hướng ${navGuidance.direction} để tới điểm gần nhất trên tuyến'
                                                : 'Quay hướng ${navGuidance.direction} · '
                                                    '${navGuidance.meters.round()} m để về tuyến',
                                            style: const TextStyle(
                                              color: Colors.amberAccent,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          if (hasActiveNavHud ||
                              (_isTracking && _offRouteMonitor.isOffRoute) ||
                              _isReturningAlongTrack)
                            const SizedBox(width: 8),

                          // Right: Digital Compass (only shown during active journey)
                          if (hasJourneyTrack)
                            Tooltip(
                              message: isCompassCompact
                                  ? 'Chạm để mở rộng la bàn'
                                  : 'Chạm để thu gọn la bàn',
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() {
                                  _compassCompactOverride = !isCompassCompact;
                                }),
                                child: isCompassCompact
                                    ? _CompactCompassIndicator(
                                        heading: _heading,
                                        direction: _heading == null
                                            ? '--'
                                            : _bearingToCardinal(_heading!),
                                      )
                                    : _CompassIndicator(
                                        heading: _heading,
                                        direction: _heading == null
                                            ? '--'
                                            : _bearingToCardinal(_heading!),
                                      ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // ═══════════════════════════════════════════
          // 4. RIGHT FAB: ONLY "ĐỊNH VỊ LẠI"
          // ═══════════════════════════════════════════
          Positioned(
            bottom: (_isPreviewingRoute && !_isTracking) ||
                    (_displayedTripId != null && _trackPoints.isNotEmpty)
                ? 250
                : 24,
            right: 12,
            child: _MapFab(
              heroTag: 'gps_lock',
              icon: _isLockedToGPS
                  ? Icons.my_location_rounded
                  : Icons.location_searching_rounded,
              color: _isLockedToGPS ? AppTheme.safeColor : Colors.white,
              tooltip: 'Định vị lại',
              onPressed: _centerOnLocation,
            ),
          ),

          // ═══════════════════════════════════════════
          // 5. BOTTOM OVERLAYS (Preview / GPS Info / Progress Card / Start CTA)
          // ═══════════════════════════════════════════
          if (_isPreviewingRoute && !_isTracking)
            Positioned(
              bottom: 16,
              left: 12,
              right: 12,
              child: RoutePreviewCard(
                title:
                    gpxRoute?.name ?? _destinationName ?? 'Tuyến đường dự kiến',
                distanceKm: gpxRoute != null
                    ? _recorder.routeKm
                    : (_destinationPoint != null && _position != null
                        ? _haversineKm(_currentPosition, _destinationPoint!)
                        : 0),
                estimatedMinutes: _selectedTrail?.estimatedMinutes ??
                    (gpxRoute != null ? estimateHikingMinutes(gpxRoute) : 30),
                elevations: gpxElevations,
                elevationGainM: gpxRoute?.elevationGainMeters.round() ??
                    _selectedTrail?.elevationGainM ??
                    0,
                elevationLossM: gpxRoute?.elevationLossMeters.round() ??
                    _selectedTrail?.elevationLossM ??
                    0,
                isOfflineReady: _routeCovered,
                trailMeta: _selectedTrail,
                onDownloadOffline: _openOfflineMapManager,
                onStartNavigation: _startNavigationFromPreview,
                onClose: () => setState(() => _isPreviewingRoute = false),
              ),
            )
          else if (_showGpsInfo)
            Positioned(
              bottom: 24,
              left: 12,
              right: 72,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D1117).withAlpha(235),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.blueAccent.withAlpha(120),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Text(
                          '📡 THÔNG TIN GPS CHI TIẾT',
                          style: TextStyle(
                            color: Colors.blueAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close_rounded,
                              color: Colors.white70, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => setState(() => _showGpsInfo = false),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _StatRow(
                      icon: Icons.my_location_rounded,
                      value: _position == null
                          ? 'Đang chờ GPS'
                          : '${_currentPosition.latitude.toStringAsFixed(5)}, ${_currentPosition.longitude.toStringAsFixed(5)}',
                      color: Colors.white,
                    ),
                    if (_currentAltitude != null)
                      _StatRow(
                        icon: Icons.terrain_rounded,
                        value: '${_currentAltitude!.toStringAsFixed(0)} m',
                        color: Colors.white,
                      ),
                    if (_currentSpeed != null)
                      _StatRow(
                        icon: Icons.speed_rounded,
                        value:
                            '${(_currentSpeed! * 3.6).toStringAsFixed(1)} km/h',
                        color: Colors.white,
                      ),
                    if (_currentAccuracy != null)
                      _StatRow(
                        icon: Icons.gps_fixed_rounded,
                        value: '±${_currentAccuracy!.toStringAsFixed(0)} m',
                        color: Colors.white70,
                      ),
                  ],
                ),
              ),
            )
          else if (_displayedTripId != null &&
              (_trackPoints.isNotEmpty || _isTrackPaused))
            Positioned(
              bottom: 16,
              left: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2232).withAlpha(240),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _isTracking
                        ? AppTheme.safeColor.withAlpha(140)
                        : Colors.white24,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isTracking
                              ? Icons.fiber_manual_record_rounded
                              : _isTrackPaused
                                  ? Icons.pause_circle_filled_rounded
                                  : Icons.check_circle_rounded,
                          color: _isTracking
                              ? AppTheme.dangerColor
                              : _isTrackPaused
                                  ? Colors.amberAccent
                                  : AppTheme.safeColor,
                          size: 17,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                            child: Text(
                          _isTracking
                              ? 'ĐANG ĐI'
                              : _isTrackPaused
                                  ? 'ĐANG TẠM DỪNG'
                                  : 'ĐÃ LƯU CHUYẾN',
                          style: TextStyle(
                            color: _isTracking
                                ? AppTheme.dangerColor
                                : _isTrackPaused
                                    ? Colors.amberAccent
                                    : AppTheme.safeColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        )),
                        const Spacer(),
                        if (_isTracking || _isTrackPaused)
                          IconButton(
                              tooltip: 'Đánh dấu vị trí',
                              onPressed: _addWaypoint,
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.add_location_alt_outlined,
                                  color: Colors.amberAccent)),
                        if (_isTracking || _isTrackPaused || _isTrackSaved)
                          IconButton(
                            tooltip: 'Chụp ảnh kỷ niệm',
                            onPressed: _capturePhotoMemory,
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.only(left: 8),
                            constraints: const BoxConstraints(
                              minWidth: 38,
                              minHeight: 38,
                            ),
                            icon: const Icon(
                              Icons.photo_camera_rounded,
                              color: Colors.pinkAccent,
                              size: 23,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _TrackLegendItem(
                          color: Color(0xFF7986CB),
                          label: 'Tuyến tham khảo',
                        ),
                        _TrackLegendItem(
                          color: AppTheme.safeColor,
                          label: 'Đã đi',
                        ),
                        _TrackLegendItem(
                          color: Color(0xFFFF7043),
                          label: 'Còn lại',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _StatRow(
                            icon: Icons.timer_rounded,
                            value: _formatDuration(_trackElapsed),
                            color: Colors.white,
                          ),
                        ),
                        Expanded(
                          child: _StatRow(
                            icon: Icons.straighten_rounded,
                            value: '${_totalDistanceKm.toStringAsFixed(2)} km',
                            color: Colors.white,
                          ),
                        ),
                        Expanded(
                          child: _StatRow(
                            icon: Icons.flag_rounded,
                            value: totalRouteKm > 0
                                ? '${_remainingRouteKm.toStringAsFixed(2)} km · $completionPct%'
                                : '${_trackPoints.length} điểm',
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (_isTracking)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busy ? null : _toggleTracking,
                              icon: const Icon(Icons.pause_rounded, size: 17),
                              label: const Text('Tạm dừng'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.amberAccent,
                                side:
                                    const BorderSide(color: Colors.amberAccent),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                        if (_isTrackPaused)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busy ? null : _toggleTracking,
                              icon: const Icon(Icons.play_arrow_rounded,
                                  size: 17),
                              label: const Text('Tiếp tục'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.safeColor,
                                side:
                                    const BorderSide(color: AppTheme.safeColor),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                        if (_isTracking || _isTrackPaused) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _busy ? null : _confirmFinishTracking,
                              icon: const Icon(Icons.check_rounded, size: 17),
                              label: const Text('Kết thúc chuyến'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.safeColor,
                                foregroundColor: Colors.black,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                        ],
                        if (_isTrackSaved) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _exportCurrentTrackGpx,
                              icon:
                                  const Icon(Icons.ios_share_rounded, size: 16),
                              label: const Text('Xuất GPX'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.lightBlueAccent,
                                side: BorderSide(
                                  color: Colors.lightBlueAccent.withAlpha(150),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed:
                                  _busy ? null : _startNavigationFromPreview,
                              icon: const Icon(Icons.play_arrow_rounded,
                                  size: 17),
                              label: const Text('Đi chuyến mới'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.safeColor,
                                foregroundColor: Colors.black,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            )
          else
            Positioned(
              bottom: 20,
              left: 16,
              right: 76,
              child: FilledButton.icon(
                onPressed: _busy || _initializing || _preparing
                    ? null
                    : _gpxRoute == null
                        ? _toggleTracking
                        : _startNavigationFromPreview,
                icon: const Icon(Icons.play_arrow_rounded, size: 22),
                label: const Text(
                  'Bắt đầu đi',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.safeColor,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            )
        ],
      ),
    );
  }
}

class _GpxEndpointMarker extends StatelessWidget {
  const _GpxEndpointMarker({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xE0161C2A),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: color),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Icon(icon, color: color, size: 20),
        ],
      );
}

class _CompactCompassIndicator extends StatelessWidget {
  const _CompactCompassIndicator({
    required this.heading,
    required this.direction,
  });

  final double? heading;
  final String direction;

  @override
  Widget build(BuildContext context) => Container(
        width: 94,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF161C2A).withAlpha(242),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24),
          boxShadow: const [
            BoxShadow(color: Colors.black38, blurRadius: 8),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.rotate(
              angle: -(heading ?? 0) * math.pi / 180,
              child: const Icon(
                Icons.navigation_rounded,
                color: Colors.redAccent,
                size: 20,
              ),
            ),
            const SizedBox(width: 5),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  heading == null ? '--°' : '${heading!.round()}°',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
                Text(
                  direction,
                  style: const TextStyle(
                    color: AppTheme.safeColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class _CompassIndicator extends StatelessWidget {
  final double? heading;
  final String direction;

  const _CompassIndicator({
    required this.heading,
    required this.direction,
  });

  @override
  Widget build(BuildContext context) {
    final angle = heading ?? 0;

    return Container(
      width: 82,
      padding: const EdgeInsets.symmetric(
        vertical: 10,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF161C2A).withAlpha(242),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'LA BÀN',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Transform.rotate(
            angle: -angle * math.pi / 180,
            child: const Icon(
              Icons.navigation_rounded,
              color: Colors.redAccent,
              size: 34,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            heading == null ? '--°' : '${heading!.round()}°',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
          Text(
            direction,
            style: const TextStyle(
              color: AppTheme.safeColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Helper widgets ──────────────────────────────────────────────────────────

class _MapFab extends StatelessWidget {
  final String heroTag;
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onPressed;

  const _MapFab({
    required this.heroTag,
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: FloatingActionButton.small(
        heroTag: heroTag,
        backgroundColor: const Color(0xFF161C2A).withAlpha(242),
        foregroundColor: color,
        elevation: 4,
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withAlpha(45)),
        ),
        onPressed: onPressed,
        child: Icon(icon, size: 22),
      ),
    );
  }
}

class _MapIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  const _MapIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFF161C2A).withAlpha(242),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: Colors.white.withAlpha(45),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(
              icon,
              color: color ?? Colors.white,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrackLegendItem extends StatelessWidget {
  const _TrackLegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 4,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
}

class _StatRow extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;

  const _StatRow({
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: const Color(0xFFB0BAC9),
            size: 14,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WaypointMarker extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _WaypointMarker({
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black87,
        shape: BoxShape.circle,
        border: Border.all(
          color: color,
          width: 2,
        ),
      ),
      child: Icon(
        icon,
        color: color,
        size: 22,
      ),
    );
  }
}

class _PhotoThumbnailMarker extends StatelessWidget {
  final String photoPath;

  const _PhotoThumbnailMarker({
    required this.photoPath,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.pinkAccent,
          width: 3,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 6,
          ),
        ],
      ),
      child: ClipOval(
        child: Image.file(
          File(photoPath),
          width: 50,
          height: 50,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.broken_image_rounded,
            color: Colors.pinkAccent,
          ),
        ),
      ),
    );
  }
}

class _MapStatusPill extends StatelessWidget {
  const _MapStatusPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xE6161C2A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withAlpha(150)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              )),
        ]),
      );
}

class _DestinationMarker extends StatelessWidget {
  const _DestinationMarker();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: Colors.deepPurpleAccent.withAlpha(60),
            shape: BoxShape.circle,
          ),
        ),
        const Icon(
          Icons.flag_rounded,
          color: Colors.deepPurpleAccent,
          size: 32,
        ),
      ],
    );
  }
}
