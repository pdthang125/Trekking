import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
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
  const NavigationPage({
    super.key,
    this.showOfflineMapsButton = true,
  });

  /// Whether to show the button for opening Offline Maps.
  final bool showOfflineMapsButton;

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage>
    with SingleTickerProviderStateMixin {
  // ── Map ───────────────────────────────────────────────────────────────────
  final _mapController = MapController();

  /// Vị trí mặc định: Bán đảo Sơn Trà, Đà Nẵng
  static const _defaultCenter = LatLng(16.1189, 108.2782);

  /// Cung đường mẫu Sơn Trà để mô phỏng di chuyển khi demo trên máy ảo
  static const List<LatLng> _mockTrail = [
    LatLng(16.1189, 108.2782),
    LatLng(16.1194, 108.2790),
    LatLng(16.1200, 108.2794),
    LatLng(16.1204, 108.2802),
    LatLng(16.1211, 108.2808),
    LatLng(16.1214, 108.2817),
    LatLng(16.1221, 108.2822),
    LatLng(16.1224, 108.2832),
    LatLng(16.1232, 108.2838),
    LatLng(16.1235, 108.2848),
    LatLng(16.1243, 108.2853),
    LatLng(16.1246, 108.2863),
    LatLng(16.1254, 108.2870),
    LatLng(16.1257, 108.2880),
    LatLng(16.1264, 108.2887),
    LatLng(16.1268, 108.2898),
    LatLng(16.1272, 108.2912),
  ];

  // ── Chế độ vị trí: Mô phỏng GPX vs GPS Thực ──────────────────────────────
  /// Mặc định bật chế độ Mô phỏng GPX tại Đà Nẵng để tránh máy ảo nhảy sang Mỹ
  bool _useMockDaNang = true;
  bool _isTopographicMap = false;
  bool _isOfflineMap = false;
  String? _offlineTileRoot;
  String? _offlinePackId;
  Set<String> _downloadedPackIds = const {};
  GpxRoute? _gpxRoute;
  List<LatLng>? _gpxCoordinates;
  TrekkingTrail? _selectedTrail;
  bool _isPreviewingRoute = false;
  bool _showGpxInfo = false;
  final _offRouteMonitor = OffRouteMonitor();
  int _mockStepIndex = 0;
  int _demoSpeedMultiplier = 1;
  bool _demoForceOffRoute = false;

  // ── GPS / Vị trí ──────────────────────────────────────────────────────────
  /// Khởi tạo ngay tại Đà Nẵng thay vì null — blue dot hiển thị ngay
  LatLng _currentPosition = _defaultCenter;
  double? _currentAccuracy = 5.0;
  double? _currentSpeed = 0.0;
  double? _currentAltitude = 621.0;
  StreamSubscription<Position>? _positionSub;
  bool _isLockedToGPS = true;

  // ── La bàn số ─────────────────────────────────────────────────────────────
  StreamSubscription<CompassEvent>? _compassSub;
  double? _heading;
  bool? _compassCompactOverride;

  // ── Ghi vết (Track Recording) ─────────────────────────────────────────────
  bool _isTracking = false;
  bool _isTrackPaused = false;
  bool _isTrackSaved = false;
  String? _activeTripId;
  String? _displayedTripId;
  final List<LatLng> _trackPoints = [];
  final List<List<LatLng>> _trackSegments = [];
  final List<int> _trackSegmentBreaks = [];
  int _activeSegmentIndex = 0;
  LatLng? _lastRecordedTrackPosition;
  double _totalDistanceKm = 0.0;
  DateTime? _trackStartTime;
  Timer? _trackTimer;
  Duration _trackElapsed = Duration.zero;
  int _routeProgressIndex = 0;
  double _remainingRouteKm = 0;

  // ── Waypoints ─────────────────────────────────────────────────────────────
  final List<WaypointEntity> _waypointEntities = [];

  // ── Routing / Tìm đường ───────────────────────────────────────────────────
  List<LatLng> _routePoints = [];
  bool _isStraightLineFallback = false;
  bool _isReturningAlongTrack = false;
  LatLng? _destinationPoint;
  String? _destinationName;
  bool _isLoadingRoute = false;

  // ── Tìm kiếm ──────────────────────────────────────────────────────────────
  bool _showSearch = false;
  bool _isSearching = false;
  List<_SearchResult> _searchResults = [];
  Timer? _searchDebounce;
  final _searchController = TextEditingController();

  // ── Utilities ─────────────────────────────────────────────────────────────
  final _dio = Dio();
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

    _startGPS();
    _startCompass();
    _restoreSavedWaypoints();
    _restoreSavedTrackAndRoute();
    _loadOfflineMapSelection();
  }

  Future<void> _restoreSavedTrackAndRoute() async {
    try {
      final activeTrip = await sl<TripLocalDatasource>().getActiveTrip();
      final navigationStore = sl<NavigationLocalDatasource>();
      final TripEntity? trip = activeTrip;
      final savedPoints = trip == null
          ? <GpsPoint>[]
          : await navigationStore.getTrackPoints(trip.id);
      final prefs = await SharedPreferences.getInstance();
      final rawBreaks =
          prefs.getStringList('active_trip_segment_breaks_${trip?.id ?? ''}');
      final breaks = rawBreaks == null
          ? <int>[]
          : rawBreaks.map(int.tryParse).whereType<int>().toList();
      final routeJson = prefs.getString('offline_gpx_route');
      GpxRoute? savedRoute;
      if (routeJson != null) {
        final json = jsonDecode(routeJson) as Map<String, dynamic>;
        final points = (json['points'] as List).map((value) {
          final point = value as Map<String, dynamic>;
          return GpxRoutePoint(
            position: LatLng(
              (point['lat'] as num).toDouble(),
              (point['lon'] as num).toDouble(),
            ),
            elevationMeters: (point['elevation'] as num?)?.toDouble(),
          );
        }).toList();
        if (points.length >= 2) {
          savedRoute = GpxRoute(
            name: json['name'] as String? ?? 'GPX offline',
            points: points,
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _activeTripId = activeTrip?.id;
        _displayedTripId = trip?.id;
        _isTrackPaused = activeTrip != null;
        _isTrackSaved = false;
        _isPreviewingRoute = activeTrip == null && savedRoute != null;
        _trackPoints
          ..clear()
          ..addAll(savedPoints.map((point) => point.toLatLng()));
        _trackSegmentBreaks
          ..clear()
          ..addAll(breaks);
        _rebuildTrackSegments(savedPoints);
        _lastRecordedTrackPosition =
            savedPoints.isEmpty ? null : savedPoints.last.toLatLng();
        _trackStartTime = trip?.startedAt;
        _trackElapsed = savedPoints.length > 1
            ? savedPoints.last.recordedAt
                .difference(savedPoints.first.recordedAt)
            : Duration.zero;
        if (trip != null && trip.elapsedSeconds > 0) {
          _trackElapsed = Duration(seconds: trip.elapsedSeconds);
        }
        _totalDistanceKm = trip?.totalDistanceKm ?? 0;
        if (_totalDistanceKm == 0 && savedPoints.length > 1) {
          for (var i = 1; i < savedPoints.length; i++) {
            // A pause creates a new segment. Do not count the straight line
            // between the last fix before pause and the first fix after resume.
            if (savedPoints[i - 1].segmentIndex !=
                savedPoints[i].segmentIndex) {
              continue;
            }
            _totalDistanceKm += _haversineKm(
              savedPoints[i - 1].toLatLng(),
              savedPoints[i].toLatLng(),
            );
          }
        }
        if (savedPoints.isNotEmpty) {
          _currentPosition = savedPoints.last.toLatLng();
          _currentAltitude = savedPoints.last.altitude;
          _currentAccuracy = savedPoints.last.accuracy;
        }
        if (savedRoute != null) {
          _gpxRoute = savedRoute;
          _gpxCoordinates = List.unmodifiable(
            savedRoute.points.map((point) => point.position),
          );
        }
      });
      if (_gpxRoute == null && _useMockDaNang) {
        await _ensureDefaultDemoGpx();
      }
      if (_gpxCoordinates != null || _useMockDaNang) {
        _updateRouteProgress(_currentPosition);
        if (savedPoints.isNotEmpty) {
          _mockStepIndex = _nearestDemoRouteIndex(savedPoints.last.toLatLng());
        }
      }
      if (savedPoints.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          try {
            if (savedPoints.length > 1) {
              _mapController.fitCamera(
                CameraFit.bounds(
                  bounds: LatLngBounds.fromPoints(
                    savedPoints.map((point) => point.toLatLng()).toList(),
                  ),
                  padding: const EdgeInsets.all(80),
                ),
              );
            } else {
              _mapController.move(savedPoints.last.toLatLng(), 16);
            }
          } catch (error) {
            debugPrint('Could not fit restored track on map: $error');
            _mapController.move(savedPoints.last.toLatLng(), 16);
          }
        });
      }
    } catch (error) {
      debugPrint('Could not restore saved trip or GPX route: $error');
    }
  }

  Future<void> _loadOfflineMapSelection() async {
    try {
      final store = OfflineTileStore();
      final root = await store.root;
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getString('active_offline_map_pack');
      final available = await store.availablePacks();
      final selected = available.any((pack) => pack.id == savedId)
          ? savedId
          : (available.isEmpty ? null : available.first.id);
      store.dispose();
      if (!mounted) return;
      setState(() {
        _offlineTileRoot = root.path;
        _offlinePackId = selected;
        _downloadedPackIds = available.map((pack) => pack.id).toSet();
      });
    } catch (error) {
      debugPrint('Could not load offline map state: $error');
    }
  }

  Future<void> _toggleOfflineMap() async {
    if (!_isOfflineMap) {
      await _loadOfflineMapSelection();
      if (_offlinePackId == null || _offlineTileRoot == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content:
                    Text('Tải một gói tile trước để dùng bản đồ offline.')),
          );
        }
        return;
      }
    }
    if (mounted) setState(() => _isOfflineMap = !_isOfflineMap);
  }

  Future<void> _openOfflineMapManager() async {
    await context.push('/offline-maps');
    if (mounted) {
      await _loadOfflineMapSelection();
    }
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
    _positionSub?.cancel();
    _compassSub?.cancel();
    _trackTimer?.cancel();
    _searchDebounce?.cancel();
    _searchController.dispose();
    _pulseController.dispose();
    _mapController.dispose();
    _dio.close();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // GPS & Location Mode
  // ─────────────────────────────────────────────────────────────────────────

  /// Chuyển đổi giữa chế độ Demo Đà Nẵng và GPS thực
  Future<void> _toggleLocationMode() async {
    // Đang ở Demo → chuyển sang GPS thực
    if (_useMockDaNang) {
      _offRouteMonitor.reset();
      setState(() {
        _useMockDaNang = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🛰️ Đang kết nối GPS và lấy vị trí thực...'),
          duration: Duration(seconds: 2),
        ),
      );

      await _getCurrentRealPosition();
      return;
    }

    // Đang ở GPS thực → chuyển về Demo
    setState(() {
      _useMockDaNang = true;
      _offRouteMonitor.reset();
      _currentPosition = _defaultCenter;
      _currentAltitude = 621.0;
      _currentSpeed = 0.0;
      _currentAccuracy = 3.0;
      _isLockedToGPS = true;
      _mockStepIndex = 0;
    });

    _mapController.move(_defaultCenter, 15.5);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          '📍 Chế độ DEMO: Bán đảo Sơn Trà, Đà Nẵng',
        ),
        duration: Duration(seconds: 3),
      ),
    );
  }

  /// Kiểm tra quyền GPS và lấy tọa độ hiện tại ngay lập tức
  Future<void> _getCurrentRealPosition() async {
    try {
      // Kiểm tra dịch vụ định vị
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception(
          'GPS đang tắt. Hãy bật dịch vụ vị trí trên điện thoại.',
        );
      }

      // Kiểm tra quyền truy cập vị trí
      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw Exception('Bạn chưa cấp quyền truy cập vị trí.');
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Quyền vị trí bị từ chối vĩnh viễn. '
          'Hãy cấp quyền trong Cài đặt ứng dụng.',
        );
      }

      // Lấy tọa độ GPS mới nhất
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );

      if (!mounted) return;

      final newPosition = LatLng(
        position.latitude,
        position.longitude,
      );
      if (!_isValidGpsCoordinate(newPosition)) {
        throw const FormatException('GPS returned invalid coordinates.');
      }
      final offRouteTransition = _offRouteMonitor.update(
        routePoints: _gpxCoordinates,
        position: newPosition,
        accuracyMeters: position.accuracy,
        isTracking: _isTracking && !_useMockDaNang,
      );

      setState(() {
        _currentPosition = newPosition;
        _currentAccuracy = position.accuracy;
        _currentSpeed = position.speed;
        _currentAltitude = position.altitude;
        _isLockedToGPS = true;
      });

      // Khởi động luồng GPS nếu chưa có
      if (_positionSub == null) {
        _listenGPS();
      }

      // Di chuyển bản đồ đến vị trí thực
      _mapController.move(newPosition, 16.5);
      _showOffRouteTransition(offRouteTransition);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Đã lấy vị trí GPS thực!\n'
            'Lat: ${position.latitude.toStringAsFixed(5)}, '
            'Lon: ${position.longitude.toStringAsFixed(5)}\n'
            'Độ chính xác: ±${position.accuracy.toStringAsFixed(0)} m',
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _offRouteMonitor.reset();

      // Không giả vờ đang dùng GPS nếu không lấy được tọa độ
      setState(() {
        _useMockDaNang = true;
        _currentPosition = _defaultCenter;
        _currentAltitude = 621.0;
        _currentSpeed = 0.0;
        _currentAccuracy = 3.0;
        _isLockedToGPS = true;
      });

      _mapController.move(_defaultCenter, 15.5);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Không thể lấy GPS: $e'),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  /// Khởi tạo GPS khi mở màn hình
  Future<void> _startGPS() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        return;
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '⚠️ Chưa cấp quyền vị trí – đang dùng vị trí Đà Nẵng.',
              ),
            ),
          );
        }
        return;
      }

      _listenGPS();
    } catch (e) {
      debugPrint('GPS initialization error: $e');
    }
  }

  /// Lắng nghe vị trí GPS liên tục
  void _listenGPS() {
    // Tránh tạo nhiều GPS stream cùng lúc
    if (_positionSub != null) return;

    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    );

    _positionSub = Geolocator.getPositionStream(
      locationSettings: settings,
    ).listen(
      (pos) {
        // Đang ở Demo thì không cập nhật vị trí bằng GPS
        if (_useMockDaNang || !mounted) return;

        final newLatLng = LatLng(
          pos.latitude,
          pos.longitude,
        );
        // Ignore noisy fixes before they can distort the track or distance.
        if (!pos.accuracy.isFinite || pos.accuracy > 50) return;
        if (_isTracking &&
            _currentAccuracy != null &&
            _currentAccuracy! <= 30 &&
            pos.accuracy <= 30) {
          final jumpMeters = Geolocator.distanceBetween(
            _currentPosition.latitude,
            _currentPosition.longitude,
            newLatLng.latitude,
            newLatLng.longitude,
          );
          // A large jump between consecutive fixes is almost always GPS drift.
          if (jumpMeters > 250) return;
        }
        if (!_isValidGpsCoordinate(newLatLng)) {
          _offRouteMonitor.update(
            routePoints: _gpxCoordinates,
            position: newLatLng,
            accuracyMeters: pos.accuracy,
            isTracking: _isTracking,
          );
          return;
        }
        final offRouteTransition = _offRouteMonitor.update(
          routePoints: _gpxCoordinates,
          position: newLatLng,
          accuracyMeters: pos.accuracy,
          isTracking: _isTracking,
        );

        final lastRecorded = _lastRecordedTrackPosition;
        final shouldRecordTrackPoint = _isTracking &&
            pos.accuracy <= 30 &&
            (lastRecorded == null ||
                _haversineKm(lastRecorded, newLatLng) >= 0.005);
        if (shouldRecordTrackPoint && lastRecorded != null) {
          _totalDistanceKm += _haversineKm(lastRecorded, newLatLng);
        }

        setState(() {
          _currentPosition = newLatLng;
          _currentAccuracy = pos.accuracy;
          _currentSpeed = pos.speed;
          _currentAltitude = pos.altitude;

          if (shouldRecordTrackPoint) {
            _trackPoints.add(newLatLng);
            _appendTrackPointToSegment(newLatLng);
          }
        });

        if (shouldRecordTrackPoint) {
          _lastRecordedTrackPosition = newLatLng;
        }

        _updateRouteProgress(newLatLng);

        if (shouldRecordTrackPoint && _activeTripId != null) {
          sl<NavigationLocalDatasource>()
              .saveTrackPoint(
            tripId: _activeTripId!,
            point: GpsPoint(
              latitude: pos.latitude,
              longitude: pos.longitude,
              altitude: pos.altitude,
              accuracy: pos.accuracy,
              recordedAt: pos.timestamp,
              segmentIndex: _activeSegmentIndex,
            ),
          )
              .catchError((Object error) {
            debugPrint('Could not save GPS point: $error');
          });
        }

        // Theo dõi vị trí bằng camera nếu đang bật khóa GPS
        if (_isLockedToGPS) {
          _mapController.move(
            newLatLng,
            _mapController.camera.zoom,
          );
        }
        _showOffRouteTransition(offRouteTransition);
      },
      onError: (error) {
        debugPrint('GPS stream error: $error');
        _offRouteMonitor.invalidateGpsFix();

        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Lỗi luồng GPS: $error'),
              duration: const Duration(seconds: 4),
            ),
          );
        }
      },
    );
  }

  /// Lắng nghe cảm biến la bàn của thiết bị
  bool _isValidGpsCoordinate(LatLng position) =>
      position.latitude.isFinite &&
      position.longitude.isFinite &&
      position.latitude >= -90 &&
      position.latitude <= 90 &&
      position.longitude >= -180 &&
      position.longitude <= 180;

  void _showOffRouteTransition(OffRouteTransition transition) {
    if (!mounted || transition != OffRouteTransition.returnedToRoute) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Bạn đã quay lại tuyến trekking.'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
  }

  void _startCompass() {
    _compassSub = FlutterCompass.events?.listen(
      (CompassEvent event) {
        if (!mounted) return;

        final heading = event.heading;

        if (heading == null || !heading.isFinite) return;

        setState(() {
          _heading = (heading + 360) % 360;
        });
      },
    );
  }

  /// Đưa bản đồ về vị trí hiện tại
  void _centerOnLocation() {
    setState(() {
      _isLockedToGPS = true;
    });

    _mapController.move(
      _currentPosition,
      16.5,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Track Recording
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _ensureDefaultDemoGpx() async {
    try {
      final trail = TrailCatalog.daNangCentralTrails.first;
      final route = await trail.loadGpxRoute();
      if (!mounted || _gpxRoute != null) return;
      setState(() {
        _selectedTrail = trail;
        _gpxRoute = route;
        _gpxCoordinates = List.unmodifiable(
          route.points.map((p) => p.position),
        );
        if (_trackPoints.isEmpty) {
          _currentPosition = route.points.first.position;
          _currentAltitude = route.points.first.elevationMeters ?? 621.0;
        }
        if (!_isTracking && !_isTrackPaused && !_isTrackSaved) {
          _isPreviewingRoute = true;
        }
      });
      _updateRouteProgress(_currentPosition);
      if (route.points.length >= 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          try {
            _mapController.fitCamera(
              CameraFit.bounds(
                bounds: LatLngBounds.fromPoints(
                  route.points.map((p) => p.position).toList(),
                ),
                padding: const EdgeInsets.fromLTRB(48, 130, 48, 260),
              ),
            );
          } catch (_) {}
        });
      }
    } catch (error) {
      debugPrint('Could not load bundled demo GPX: $error');
    }
  }

  void _rebuildTrackSegments([List<GpsPoint> savedPoints = const []]) {
    _trackSegments.clear();
    if (_trackPoints.isEmpty) return;
    if (savedPoints.length == _trackPoints.length &&
        savedPoints.any((point) => point.segmentIndex > 0)) {
      _trackSegmentBreaks.clear();
      var currentIndex = savedPoints.first.segmentIndex;
      var currentSegment = <LatLng>[];
      for (var i = 0; i < _trackPoints.length; i++) {
        final segmentIndex = savedPoints[i].segmentIndex;
        if (segmentIndex != currentIndex && currentSegment.isNotEmpty) {
          _trackSegments.add(currentSegment);
          currentSegment = <LatLng>[];
          currentIndex = segmentIndex;
          _trackSegmentBreaks.add(i);
        }
        currentSegment.add(_trackPoints[i]);
      }
      if (currentSegment.isNotEmpty) _trackSegments.add(currentSegment);
      _activeSegmentIndex = currentIndex;
      return;
    }
    final breakSet = _trackSegmentBreaks.toSet();
    var currentSegment = <LatLng>[];
    for (var i = 0; i < _trackPoints.length; i++) {
      if (i > 0 && breakSet.contains(i) && currentSegment.isNotEmpty) {
        _trackSegments.add(currentSegment);
        currentSegment = <LatLng>[];
      }
      currentSegment.add(_trackPoints[i]);
    }
    if (currentSegment.isNotEmpty) {
      _trackSegments.add(currentSegment);
    }
    _activeSegmentIndex =
        _trackSegments.isEmpty ? 0 : _trackSegments.length - 1;
  }

  void _appendTrackPointToSegment(LatLng point) {
    if (_trackSegments.isEmpty) {
      _trackSegments.add([point]);
    } else {
      _trackSegments.last.add(point);
    }
  }

  Future<void> _persistSegmentBreaks(String tripId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'active_trip_segment_breaks_$tripId',
      _trackSegmentBreaks.map((e) => '$e').toList(),
    );
  }

  Future<void> _toggleTracking() async {
    if (_isTracking) {
      await _pauseTracking();
      return;
    }
    if (_isTrackPaused && _activeTripId != null) {
      await _resumeTracking();
      return;
    }

    try {
      final route = _gpxCoordinates ?? (_useMockDaNang ? _mockTrail : null);
      final startPosition = _useMockDaNang && route != null && route.isNotEmpty
          ? route.first
          : _currentPosition;
      final tripName = _gpxRoute?.name ??
          'Trekking ${DateTime.now().toLocal().toString().substring(0, 16)}';
      final trip = await sl<TripLocalDatasource>().createTrip(
        name: tripName,
        notes: _useMockDaNang
            ? 'MÔ PHỎNG GPX — ${_gpxRoute?.name ?? 'Sơn Trà'}'
            : 'Track GPS thực',
      );
      final now = DateTime.now();
      final first = GpsPoint(
        latitude: startPosition.latitude,
        longitude: startPosition.longitude,
        altitude: _currentAltitude,
        accuracy: _currentAccuracy,
        recordedAt: now,
        segmentIndex: 0,
      );
      await sl<NavigationLocalDatasource>().saveTrackPoint(
        tripId: trip.id,
        point: first,
      );
      if (!mounted) return;
      setState(() {
        _activeTripId = trip.id;
        _displayedTripId = trip.id;
        _isTracking = true;
        _isTrackPaused = false;
        _isTrackSaved = false;
        _isPreviewingRoute = false;
        _demoForceOffRoute = false;
        _trackPoints
          ..clear()
          ..add(startPosition);
        _trackSegmentBreaks.clear();
        _activeSegmentIndex = 0;
        _trackSegments
          ..clear()
          ..add([startPosition]);
        _lastRecordedTrackPosition = startPosition;
        _currentPosition = startPosition;
        _totalDistanceKm = 0;
        _trackElapsed = Duration.zero;
        _trackStartTime = now;
        _routeProgressIndex = 0;
        _isReturningAlongTrack = false;
        _mockStepIndex = route == null || route.isEmpty
            ? 0
            : _nearestDemoRouteIndex(startPosition);
      });
      await _persistSegmentBreaks(trip.id);
      _updateRouteProgress(_currentPosition);
      if (_isLockedToGPS) {
        _mapController.move(startPosition, _mapController.camera.zoom);
      }
      _offRouteMonitor.reset();
      _startTrackTimer();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể bắt đầu chuyến đi: $error')),
        );
      }
    }
  }

  int _nearestDemoRouteIndex(LatLng position) {
    final route = _gpxCoordinates ?? _mockTrail;
    var closest = 0;
    var closestDistance = double.infinity;
    for (var index = 0; index < route.length; index++) {
      final distance = _haversineKm(position, route[index]);
      if (distance < closestDistance) {
        closestDistance = distance;
        closest = index;
      }
    }
    return closest;
  }

  void _updateRouteProgress(LatLng position) {
    final route = _gpxCoordinates ?? (_useMockDaNang ? _mockTrail : null);
    if (route == null || route.length < 2) return;
    var closestIndex = 0;
    var closestDistance = double.infinity;
    for (var i = 0; i < route.length; i++) {
      final distance = _haversineKm(position, route[i]);
      if (distance < closestDistance) {
        closestDistance = distance;
        closestIndex = i;
      }
    }
    if (_isTracking && closestIndex < _routeProgressIndex) {
      closestIndex = _routeProgressIndex;
    }
    var remaining = 0.0;
    for (var i = closestIndex; i < route.length - 1; i++) {
      remaining += _haversineKm(route[i], route[i + 1]);
    }
    if (!mounted) {
      _routeProgressIndex = closestIndex;
      _remainingRouteKm = remaining;
      return;
    }
    setState(() {
      _routeProgressIndex = closestIndex;
      _remainingRouteKm = remaining;
    });
  }

  double _distanceToNextPointMeters() {
    final route = _gpxCoordinates ??
        (_routePoints.length >= 2
            ? _routePoints
            : (_useMockDaNang ? _mockTrail : null));
    if (route == null || route.length < 2) return 0;
    final nextIndex =
        (_routeProgressIndex + 1).clamp(0, route.length - 1).toInt();
    return _haversineKm(_currentPosition, route[nextIndex]) * 1000;
  }

  ({String direction, double meters})? _nearestRouteGuidance() {
    final route =
        _gpxCoordinates ?? (_routePoints.length >= 2 ? _routePoints : null);
    if (route == null || route.isEmpty) return null;
    var best = route.first;
    var bestDistKm = double.infinity;
    for (final pt in route) {
      final d = _haversineKm(_currentPosition, pt);
      if (d < bestDistKm) {
        bestDistKm = d;
        best = pt;
      }
    }
    return (
      direction: _bearingToCardinal(_bearing(_currentPosition, best)),
      meters: bestDistKm * 1000,
    );
  }

  String _nextRouteDirection() {
    final route = _gpxCoordinates ??
        (_routePoints.length >= 2
            ? _routePoints
            : (_useMockDaNang ? _mockTrail : null));
    if (route == null || route.length < 2) return '--';
    final nextIndex =
        (_routeProgressIndex + 1).clamp(0, route.length - 1).toInt();
    return _bearingToCardinal(
      _bearing(_currentPosition, route[nextIndex]),
    );
  }

  void _startTrackTimer() {
    _trackTimer?.cancel();
    _trackTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted || !_isTracking) return;
      final now = DateTime.now();
      setState(() {
        _trackElapsed += const Duration(seconds: 1);
      });
      if (!_useMockDaNang) return;

      final gpxPoints = _gpxRoute?.points;
      final route = _gpxCoordinates ?? _mockTrail;
      if (_mockStepIndex >= route.length - 1 &&
          _currentPosition == route.last) {
        await _pauseTracking(routeComplete: true);
        return;
      }

      // Advance by distance along the route, not by GPX vertex per tick.
      // This keeps bends on the road and avoids long diagonal chords across
      // terrain when route vertices are spaced far apart.
      var metersToAdvance = 12.0 * _demoSpeedMultiplier;
      var nextPoint = _currentPosition;
      while (metersToAdvance > 0 && _mockStepIndex < route.length - 1) {
        final target = route[_mockStepIndex + 1];
        final segmentMeters = _haversineKm(nextPoint, target) * 1000;
        if (segmentMeters <= 0.5) {
          _mockStepIndex++;
          nextPoint = target;
          continue;
        }
        if (metersToAdvance >= segmentMeters) {
          metersToAdvance -= segmentMeters;
          _mockStepIndex++;
          nextPoint = target;
        } else {
          final fraction = metersToAdvance / segmentMeters;
          nextPoint = LatLng(
            nextPoint.latitude +
                (target.latitude - nextPoint.latitude) * fraction,
            nextPoint.longitude +
                (target.longitude - nextPoint.longitude) * fraction,
          );
          metersToAdvance = 0;
        }
      }
      final reachedRouteEnd =
          _mockStepIndex >= route.length - 1 && nextPoint == route.last;
      // Nếu bật Giả lập lệch tuyến trong Demo: dịch vị trí sang ngang ~45m
      final simulatedPoint = _demoForceOffRoute
          ? LatLng(nextPoint.latitude + 0.00042, nextPoint.longitude)
          : nextPoint;

      final eleFromGpx = gpxPoints != null && _mockStepIndex < gpxPoints.length
          ? gpxPoints[_mockStepIndex].elevationMeters
          : null;
      final nowPoint = GpsPoint(
        latitude: simulatedPoint.latitude,
        longitude: simulatedPoint.longitude,
        altitude: eleFromGpx,
        accuracy: 3,
        recordedAt: now,
        segmentIndex: _activeSegmentIndex,
      );
      final tripId = _activeTripId;
      if (tripId != null) {
        try {
          await sl<NavigationLocalDatasource>().saveTrackPoint(
            tripId: tripId,
            point: nowPoint,
          );
        } catch (error) {
          debugPrint('Could not save demo GPS point: $error');
        }
      }
      final transition = _offRouteMonitor.update(
        routePoints: _gpxCoordinates,
        position: simulatedPoint,
        accuracyMeters: 3.0,
        isTracking: _isTracking,
      );
      if (!mounted) return;
      setState(() {
        _totalDistanceKm += _haversineKm(_currentPosition, simulatedPoint);
        _currentPosition = simulatedPoint;
        _currentAltitude = nowPoint.altitude;
        _currentSpeed = 12.0 * _demoSpeedMultiplier;
        _currentAccuracy = 3;
        _trackPoints.add(simulatedPoint);
        _appendTrackPointToSegment(simulatedPoint);
      });
      _lastRecordedTrackPosition = simulatedPoint;
      _updateRouteProgress(simulatedPoint);
      _showOffRouteTransition(transition);
      if (_isLockedToGPS) {
        _mapController.move(simulatedPoint, _mapController.camera.zoom);
      }
      if (reachedRouteEnd) await _pauseTracking(routeComplete: true);
    });
  }

  Future<void> _pauseTracking({bool routeComplete = false}) async {
    if (!_isTracking) return;
    _trackTimer?.cancel();
    _trackTimer = null;
    if (mounted) {
      setState(() {
        _isTracking = false;
        _isTrackPaused = true;
      });
    }
    await _persistTripProgress();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(routeComplete
              ? 'Đã đi hết tuyến mô phỏng. Bạn có thể lưu chuyến hoặc tiếp tục.'
              : 'Đã tạm dừng. Track và ảnh vẫn được lưu trong chuyến đi.'),
        ),
      );
    }
  }

  Future<void> _persistTripProgress() async {
    final tripId = _activeTripId;
    if (tripId == null) return;
    final existingTrip = await sl<TripLocalDatasource>().getTripById(tripId);
    final previousMax = existingTrip?.maxAltitude;
    final currentAltitude = _currentAltitude;
    final maxAltitude = previousMax == null
        ? currentAltitude
        : currentAltitude == null
            ? previousMax
            : math.max(previousMax, currentAltitude);
    await sl<TripLocalDatasource>().updateTrip(
      id: tripId,
      totalDistanceKm: _totalDistanceKm,
      maxAltitude: maxAltitude,
      elapsedSeconds: _trackElapsed.inSeconds,
    );
  }

  Future<void> _resumeTracking() async {
    final tripId = _activeTripId;
    final nextSegmentIndex =
        _trackSegments.isNotEmpty && _trackSegments.last.isNotEmpty
            ? _activeSegmentIndex + 1
            : _activeSegmentIndex;
    final resumePoint = GpsPoint(
      latitude: _currentPosition.latitude,
      longitude: _currentPosition.longitude,
      altitude: _currentAltitude,
      accuracy: _currentAccuracy,
      recordedAt: DateTime.now(),
      segmentIndex: nextSegmentIndex,
    );
    setState(() {
      _isTracking = true;
      _isTrackPaused = false;
      _isReturningAlongTrack = false;
      // Tách đoạn track mới khi tiếp tục sau tạm dừng (không nối giả xuyên địa hình)
      if (_trackSegments.isNotEmpty && _trackSegments.last.isNotEmpty) {
        _trackSegmentBreaks.add(_trackPoints.length);
      }
      _activeSegmentIndex = nextSegmentIndex;
      _trackPoints.add(_currentPosition);
      _trackSegments.add([_currentPosition]);
      _lastRecordedTrackPosition = _currentPosition;
    });
    if (tripId != null) {
      await sl<NavigationLocalDatasource>().saveTrackPoint(
        tripId: tripId,
        point: resumePoint,
      );
      await _persistSegmentBreaks(tripId);
    }
    _startTrackTimer();
  }

  Future<void> _resetDemoReplay() async {
    if (_activeTripId != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hãy lưu chuyến hiện tại trước khi đặt lại mô phỏng.'),
        ),
      );
      return;
    }
    _trackTimer?.cancel();
    _trackTimer = null;
    final route = _gpxCoordinates ?? _mockTrail;
    final startPos = route.isNotEmpty ? route.first : _defaultCenter;
    setState(() {
      _isTracking = false;
      _isTrackPaused = false;
      _isTrackSaved = false;
      _activeTripId = null;
      _displayedTripId = null;
      _isPreviewingRoute = _gpxRoute != null;
      _mockStepIndex = 0;
      _demoForceOffRoute = false;
      _trackPoints.clear();
      _trackSegments.clear();
      _trackSegmentBreaks.clear();
      _totalDistanceKm = 0;
      _trackElapsed = Duration.zero;
      _currentPosition = startPos;
      _offRouteMonitor.reset();
    });
    _updateRouteProgress(startPos);
    _mapController.move(startPos, 15.5);
  }

  void _cycleDemoSpeed() {
    setState(() {
      _demoSpeedMultiplier = switch (_demoSpeedMultiplier) {
        1 => 2,
        2 => 5,
        _ => 1,
      };
    });
  }

  void _toggleDemoOffRoute() {
    setState(() {
      _demoForceOffRoute = !_demoForceOffRoute;
    });
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _demoForceOffRoute
                  ? '⚠️ Đang giả lập đi lệch tuyến (~45m) để kiểm tra cảnh báo'
                  : '✅ Đã tắt giả lập lệch tuyến — quay lại bám tuyến GPX',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _confirmFinishTracking() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1B2232),
        title: const Text(
          'Lưu chuyến đi này?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Thời gian: ${_formatDuration(_trackElapsed)} · '
          'Quãng đường: ${_totalDistanceKm.toStringAsFixed(2)} km.\n'
          'Chuyến đi sẽ được lưu vào Lịch sử và giữ trên bản đồ để bạn xem lại hoặc xuất GPX.',
          style: const TextStyle(color: Colors.white70, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy', style: TextStyle(color: Colors.white70)),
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
    );
    if (confirmed == true) {
      await _finishTracking();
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
              SwitchListTile(
                secondary: const Icon(Icons.terrain_rounded,
                    color: Colors.lightBlueAccent),
                title: const Text('Nền bản đồ địa hình',
                    style: TextStyle(color: Colors.white)),
                subtitle: const Text('Chuyển OSM ↔ OpenTopoMap',
                    style: TextStyle(color: Colors.white60, fontSize: 12)),
                value: _isTopographicMap,
                activeColor: AppTheme.safeColor,
                onChanged: (val) {
                  Navigator.of(sheetCtx).pop();
                  setState(() => _isTopographicMap = val);
                },
              ),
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
                leading: const Icon(Icons.download_for_offline_rounded,
                    color: AppTheme.safeColor),
                title: const Text('Quản lý bản đồ offline',
                    style: TextStyle(color: Colors.white)),
                subtitle: Text(
                  _isOfflineMap
                      ? 'Đang dùng bản đồ offline'
                      : 'Tải gói bản đồ & tuyến GPX',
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
              if (_trackPoints.length >= 2)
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
              const Divider(color: Colors.white12, height: 24),
              const Text(
                'Menu Demo (chỉ phục vụ trình diễn)',
                style: TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              SwitchListTile(
                secondary: const Icon(Icons.science_rounded,
                    color: Colors.amberAccent),
                title: const Text('Chế độ Mô phỏng GPX',
                    style: TextStyle(color: Colors.white)),
                subtitle: Text(
                  _useMockDaNang
                      ? 'Đang mô phỏng theo tuyến GPX'
                      : 'Đang dùng GPS thật',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
                value: _useMockDaNang,
                activeColor: Colors.amberAccent,
                onChanged: (_) {
                  Navigator.of(sheetCtx).pop();
                  _toggleLocationMode();
                },
              ),
              if (_useMockDaNang) ...[
                ListTile(
                  leading: const Icon(Icons.speed_rounded,
                      color: Colors.amberAccent),
                  title: Text(
                    'Tốc độ mô phỏng (${_demoSpeedMultiplier}x)',
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _cycleDemoSpeed();
                  },
                ),
                ListTile(
                  leading:
                      const Icon(Icons.replay_rounded, color: Colors.white70),
                  title: const Text('Đặt lại demo về điểm đầu',
                      style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _resetDemoReplay();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportCurrentTrackGpx() async {
    if (_trackPoints.isEmpty) return;
    try {
      final segments = <List<GpxRoutePoint>>[
        for (final seg in _trackSegments)
          if (seg.isNotEmpty)
            [
              for (final pt in seg)
                GpxRoutePoint(
                  position: pt,
                  elevationMeters: _currentAltitude,
                  recordedAt: DateTime.now(),
                ),
            ],
      ];
      if (segments.isEmpty) {
        segments.add([
          for (final pt in _trackPoints)
            GpxRoutePoint(position: pt, recordedAt: DateTime.now()),
        ]);
      }
      final gpxXml = GpxRoute.toGpxXml(
        name: _gpxRoute?.name ?? 'TrekGuard Track',
        segments: segments,
        waypoints: [
          for (final wp in _waypointEntities)
            (
              name: wp.name,
              position: wp.position.toLatLng(),
              altitude: wp.position.altitude,
              note: wp.note,
            ),
        ],
      );
      final appDir = await getApplicationDocumentsDirectory();
      final exportDir = Directory('${appDir.path}/trek_gpx');
      if (!exportDir.existsSync()) exportDir.createSync(recursive: true);
      final fileName = 'trek_${DateTime.now().millisecondsSinceEpoch}.gpx';
      final file = File('${exportDir.path}/$fileName');
      await file.writeAsString(gpxXml, flush: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('📤 Đã xuất GPX (${segments.length} đoạn): $fileName'),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Không thể xuất GPX: $error')),
        );
      }
    }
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
        userPosition: _currentPosition,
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
      final route = await trail.loadGpxRoute();
      final coords = List<LatLng>.unmodifiable(
        route.points.map((p) => p.position),
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'offline_gpx_route',
        jsonEncode({
          'name': route.name,
          'points': [
            for (final point in route.points)
              {
                'lat': point.position.latitude,
                'lon': point.position.longitude,
                'elevation': point.elevationMeters,
              },
          ],
        }),
      );
      if (!mounted) return;
      setState(() {
        _selectedTrail = trail;
        _gpxRoute = route;
        _gpxCoordinates = coords;
        _routePoints = const [];
        _destinationPoint = coords.isEmpty ? null : coords.last;
        _destinationName = route.name;
        _isPreviewingRoute = true;
        _showGpsInfo = false;
        _showGpxInfo = false;
        _isLockedToGPS = false;
        _offRouteMonitor.reset();
      });
      _updateRouteProgress(_currentPosition);
      if (coords.length >= 2) {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(coords),
            padding: const EdgeInsets.fromLTRB(56, 130, 56, 260),
          ),
        );
      }
    } catch (error) {
      _showGpxImportError('Không thể tải tuyến ${trail.name}: $error');
    }
  }

  Future<void> _startNavigationFromPreview() async {
    setState(() {
      _isPreviewingRoute = false;
      _isLockedToGPS = true;
    });
    if (!_isTracking) {
      await _toggleTracking();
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

  Future<void> _finishTracking() async {
    if (_isTracking) {
      _trackTimer?.cancel();
      _trackTimer = null;
    }
    final tripId = _activeTripId;
    if (tripId == null) return;
    await _persistTripProgress();
    await sl<TripLocalDatasource>().endTrip(tripId);
    if (!mounted) return;
    setState(() {
      _activeTripId = null;
      _isTracking = false;
      _isTrackPaused = false;
      _isTrackSaved = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đã lưu chuyến đi · ${_trackPoints.length} điểm · '
          '${_totalDistanceKm.toStringAsFixed(2)} km',
        ),
        action: SnackBarAction(
          label: 'XEM',
          onPressed: () => context.go('/trail'),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Waypoints
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _addWaypointAt(LatLng position) async {
    final gpsPoint = GpsPoint(
      latitude: position.latitude,
      longitude: position.longitude,
      altitude: _currentAltitude,
      accuracy: _currentAccuracy,
      recordedAt: DateTime.now(),
    );

    showDialog(
      context: context,
      builder: (ctx) => WaypointDialog(
        currentPosition: gpsPoint,
        onSave: (waypoint) async {
          try {
            var tripId = _activeTripId ?? _displayedTripId;
            if (tripId == null) {
              final waypointTrip = await sl<TripLocalDatasource>().createTrip(
                name:
                    'Điểm đã lưu ${DateTime.now().toLocal().toString().substring(0, 10)}',
                notes: 'Chuyến chứa waypoint được tạo tự động',
              );
              tripId = waypointTrip.id;
              await sl<TripLocalDatasource>().endTrip(tripId);
              _displayedTripId = tripId;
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
            return;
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
    _addWaypointAt(_currentPosition);
  }

  void _showWaypointInfo(WaypointEntity wp) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B2232),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (_) {
        final catInfo = _categoryInfo(wp.category);

        return Padding(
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
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        setState(() => _waypointEntities.remove(wp));
                        sl<NavigationLocalDatasource>()
                            .deleteWaypoint(wp.id)
                            .catchError((Object error) {
                          debugPrint('Could not delete waypoint: $error');
                        });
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

  Future<void> _capturePhotoMemory() async {
    final pos = _currentPosition;
    final capturedAt = DateTime.now();
    final capturedDistanceKm = _totalDistanceKm;
    final capturedElapsedSeconds = _trackElapsed.inSeconds;
    final capturedSpeedMps =
        _currentSpeed == null ? null : math.max(0.0, _currentSpeed!);

    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1920,
      );

      if (photo == null) return;

      // Lưu ảnh vào thư mục tài liệu ứng dụng
      final appDir = await getApplicationDocumentsDirectory();
      final photosDir = Directory('${appDir.path}/trek_photos');

      if (!photosDir.existsSync()) {
        photosDir.createSync(recursive: true);
      }

      final fileName = 'memory_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final savedPath = '${photosDir.path}/$fileName';
      await File(photo.path).copy(savedPath);

      final gpsPoint = GpsPoint(
        latitude: pos.latitude,
        longitude: pos.longitude,
        altitude: _currentAltitude,
        accuracy: _currentAccuracy,
        recordedAt: capturedAt,
      );

      var tripId = _activeTripId ?? _displayedTripId;
      if (tripId == null) {
        final photoTrip = await sl<TripLocalDatasource>().createTrip(
          name:
              'Kỷ niệm ${DateTime.now().toLocal().toString().substring(0, 10)}',
          notes: 'Chuyến chứa ảnh kỷ niệm được tạo tự động',
        );
        tripId = photoTrip.id;
        await sl<TripLocalDatasource>().endTrip(tripId);
        _displayedTripId = tripId;
      }
      final wp = await sl<NavigationLocalDatasource>().addWaypoint(
        tripId: tripId,
        name:
            'Ảnh kỷ niệm ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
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
    _searchDebounce?.cancel();

    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    _searchDebounce = Timer(
      const Duration(milliseconds: 600),
      () => _searchLocations(query),
    );
  }

  Future<void> _searchLocations(String query) async {
    setState(() => _isSearching = true);

    try {
      final resp = await _dio.get(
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
    setState(() {
      _destinationPoint = destination;
      _destinationName = name;
      _routePoints = [];
      _isStraightLineFallback = false;
      _isReturningAlongTrack = false;
      _isLoadingRoute = true;
    });

    final from = _currentPosition;

    try {
      final url = 'https://router.project-osrm.org/route/v1/foot/'
          '${from.longitude},${from.latitude};'
          '${destination.longitude},${destination.latitude}'
          '?overview=full&geometries=geojson';

      final resp = await _dio.get(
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
          _isLoadingRoute = false;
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
      _isLoadingRoute = false;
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

  Future<void> _importGpxRoute() async {
    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        // Android's MimeTypeMap may not know the GPX extension and FilePicker
        // then rejects the resulting empty custom MIME filter. Validate the
        // selected filename below instead of relying on that native filter.
        type: FileType.any,
        withData: false,
        withReadStream: true,
      );
    } on PlatformException catch (error, stackTrace) {
      debugPrint('GPX picker failed: $error\n$stackTrace');
      _showGpxImportError(
        'Could not open the Android file picker (${error.code}): '
        '${error.message ?? 'unknown platform error'}',
      );
      return;
    } catch (error, stackTrace) {
      debugPrint('GPX picker failed: $error\n$stackTrace');
      _showGpxImportError('Could not open the file picker: $error');
      return;
    }

    // A cancelled picker is not an import failure and must not alter the
    // currently displayed GPX route.
    if (result == null || result.files.isEmpty) return;

    final file = result.files.single;
    if (!file.name.toLowerCase().endsWith('.gpx')) {
      _showGpxImportError('The selected file is not a .gpx file.');
      return;
    }

    late final List<int> bytes;
    try {
      bytes = await _readPickedGpx(file);
    } on FileSystemException catch (error, stackTrace) {
      debugPrint('GPX file read failed: $error\n$stackTrace');
      _showGpxImportError('Could not read the selected file: ${error.message}');
      return;
    } catch (error, stackTrace) {
      debugPrint('GPX file read failed: $error\n$stackTrace');
      _showGpxImportError('Could not read the selected file: $error');
      return;
    }
    if (bytes.isEmpty) {
      _showGpxImportError('The selected GPX file is empty.');
      return;
    }

    late final String source;
    try {
      source = GpxRoute.decodeBytes(bytes);
    } on FormatException catch (error, stackTrace) {
      debugPrint('GPX text decoding failed: $error\n$stackTrace');
      _showGpxImportError('Could not decode GPX text: ${error.message}');
      return;
    }

    late final GpxRoute route;
    try {
      route = GpxRoute.parse(source, fallbackName: file.name);
    } on FormatException catch (error, stackTrace) {
      debugPrint('GPX parse failed: $error\n$stackTrace');
      _showGpxImportError('Invalid GPX file: ${error.message}');
      return;
    } catch (error, stackTrace) {
      debugPrint('Unexpected GPX parser failure: $error\n$stackTrace');
      _showGpxImportError('GPX parser failed: $error');
      return;
    }

    if (!mounted) return;
    final points = route.points.map((point) => point.position).toList();
    _offRouteMonitor.reset();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'offline_gpx_route',
      jsonEncode({
        'name': route.name,
        'points': route.points
            .map((point) => {
                  'lat': point.position.latitude,
                  'lon': point.position.longitude,
                  'elevation': point.elevationMeters,
                })
            .toList(),
      }),
    );
    setState(() {
      _selectedTrail = null;
      _gpxRoute = route;
      _gpxCoordinates = List.unmodifiable(points);
      _isPreviewingRoute = true;
      _showGpxInfo = false;
    });
    _updateRouteProgress(_currentPosition);

    try {
      if (points.length == 1) {
        _mapController.move(points.single, 16);
      } else {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(points),
            padding: const EdgeInsets.all(72),
          ),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('GPX imported but camera fit failed: $error\n$stackTrace');
      _showGpxImportError('GPX loaded, but the map could not zoom to it.');
    }
  }

  Future<List<int>> _readPickedGpx(PlatformFile file) async {
    if (file.bytes != null) return file.bytes!;

    final stream = file.readStream;
    if (stream != null) {
      final builder = BytesBuilder(copy: false);
      await for (final chunk in stream) {
        builder.add(chunk);
      }
      return builder.takeBytes();
    }

    // FilePicker's Android implementation caches SAF content URIs into its
    // app cache and exposes that cached path here. Never treat the URI itself
    // as an ordinary filesystem path.
    final path = file.path;
    if (path != null && path.isNotEmpty) {
      return File(path).readAsBytes();
    }

    throw const FileSystemException(
      'FilePicker returned no bytes, stream, or cached file path.',
    );
  }

  Future<void> _clearImportedRoute() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('offline_gpx_route');
    if (!mounted) return;
    setState(() {
      _selectedTrail = null;
      _gpxRoute = null;
      _gpxCoordinates = null;
      _isPreviewingRoute = false;
      _routeProgressIndex = 0;
      _remainingRouteKm = 0;
      _offRouteMonitor.reset();
      _showGpxInfo = false;
    });
    if (_useMockDaNang) _updateRouteProgress(_currentPosition);
  }

  void _showGpxImportError(String message) {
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
  PopupMenuItem<bool> _mapTypeMenuItem({
    required bool value,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
  }) {
    return PopupMenuItem<bool>(
      value: value,
      height: 60,
      child: Row(
        children: [
          Icon(
            icon,
            color: selected ? AppTheme.safeColor : Colors.white70,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (selected)
            const Icon(
              Icons.check_rounded,
              color: AppTheme.safeColor,
              size: 18,
            ),
        ],
      ),
    );
  }

  // Build
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final hasRoute = _routePoints.length >= 2;
    final hasTrack = _trackSegments.any((seg) => seg.length >= 2) ||
        _trackPoints.length >= 2;
    final gpxRoute = _gpxRoute;
    final gpxPoints = gpxRoute?.points ?? const <GpxRoutePoint>[];
    final gpxPositions = gpxPoints.map((p) => p.position).toList();
    final isDemoPlan = gpxRoute == null && _useMockDaNang;
    final gpxElevations = gpxRoute?.elevations.toList() ?? const <double>[];
    final hasJourneyTrack = _isTracking || _isTrackPaused || _isTrackSaved;
    final progressIdx = gpxPositions.isEmpty
        ? 0
        : _routeProgressIndex.clamp(0, gpxPositions.length - 1);
    final aheadPoints = hasJourneyTrack && gpxPositions.length >= 2
        ? gpxPositions.sublist(progressIdx)
        : const <LatLng>[];
    final totalRouteKm = gpxRoute?.distanceKm ?? 0.0;
    final completionPct = totalRouteKm > 0
        ? (((totalRouteKm - _remainingRouteKm) / totalRouteKm) * 100)
            .clamp(0, 100)
            .round()
        : 0;
    final isCompassCompact = _compassCompactOverride ?? true;
    final hasActiveNavHud = _isTracking && (gpxPoints.length >= 2 || hasRoute);
    final navGuidance = _nearestRouteGuidance();

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // ═══════════════════════════════════════════
          // 1. FLUTTER MAP
          // ═══════════════════════════════════════════
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _defaultCenter,
              initialZoom: 14,
              maxZoom: 18.4,
              minZoom: 3,
              onPositionChanged: (camera, hasGesture) {
                if (hasGesture && _isLockedToGPS) {
                  setState(() => _isLockedToGPS = false);
                }
              },
              onLongPress: (tapPos, latLng) => _addWaypointAt(latLng),
            ),
            children: [
              // OSM Tile Layer
              TileLayer(
                urlTemplate: _isOfflineMap
                    ? '$_offlineTileRoot/$_offlinePackId/{z}/{x}/{y}.png'
                    : _isTopographicMap
                        ? 'https://a.tile.opentopomap.org/{z}/{x}/{y}.png'
                        : OfflineTileStore.tileServerTemplate,
                tileProvider:
                    _isOfflineMap ? FileTileProvider() : NetworkTileProvider(),
                userAgentPackageName: 'com.vku.trekguard',
                minNativeZoom: _isOfflineMap ? 10 : 0,
                maxNativeZoom: _isOfflineMap
                    ? 15
                    : _isTopographicMap
                        ? 17
                        : 19,
              ),

              // 1. Tuyến trekking có sẵn (mỏng & mờ, 3 px)
              if (gpxPositions.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: gpxPositions,
                      strokeWidth: 3,
                      color: const Color(0x707986CB),
                    ),
                  ],
                ),

              // Tuyến dự phòng nếu chưa tải xong GPX ở chế độ demo
              if (isDemoPlan)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _mockTrail,
                      strokeWidth: 3,
                      color: const Color(0x707986CB),
                      pattern: const StrokePattern.dotted(),
                    ),
                  ],
                ),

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
              if (aheadPoints.length >= 2 && !_isReturningAlongTrack)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: aheadPoints,
                      strokeWidth: 6,
                      color: const Color(0xFFFF7043),
                    ),
                  ],
                ),

              // Quay về theo track / OSRM route
              if (hasRoute)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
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
              if (_currentAccuracy != null)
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
                  final isPhoto =
                      wp.category == 'memory' && wp.photoPath != null;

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
                                label: 'Đỉnh Bàn Cờ',
                                color: Colors.redAccent,
                                icon: Icons.sports_score_rounded,
                              ),
                      ),
                  ],
                ),

              // Current position (blue dot for real GPS, amber-ringed icon for demo)
              AnimatedBuilder(
                animation: _pulseAnim,
                builder: (_, __) => MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentPosition,
                      width: _useMockDaNang ? 28 : 24,
                      height: _useMockDaNang ? 28 : 24,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (_useMockDaNang
                                  ? Colors.amberAccent
                                  : Colors.blue)
                              .withAlpha(
                            (_pulseAnim.value * 255).toInt(),
                          ),
                          border: Border.all(
                            color: Colors.white,
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (_useMockDaNang
                                      ? Colors.amberAccent
                                      : Colors.blue)
                                  .withAlpha(140),
                              blurRadius: 8 * _pulseAnim.value,
                              spreadRadius: 2 * _pulseAnim.value,
                            ),
                          ],
                        ),
                        child: _useMockDaNang
                            ? const Icon(
                                Icons.directions_walk_rounded,
                                size: 15,
                                color: Colors.black,
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ═══════════════════════════════════════════
          // Persistent attribution for the active tile provider.
          Positioned(
            left: 10,
            bottom: (_isPreviewingRoute && !_isTracking)
                ? 250
                : _displayedTripId != null && _trackPoints.isNotEmpty
                    ? 295
                    : _showGpsInfo || _isTracking
                        ? 150
                        : _destinationPoint != null
                            ? 96
                            : 8,
            child: IgnorePointer(
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width - 88,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xD9161C2A),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _isTopographicMap
                      ? 'Map data: © OpenStreetMap contributors, SRTM\n'
                          'Map style: © OpenTopoMap (CC-BY-SA)'
                      : '© OpenStreetMap contributors',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                    height: 1.2,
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
                                          _selectedTrail?.name ??
                                              gpxRoute?.name ??
                                              'Bản đồ Đà Nẵng – Sơn Trà',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (_useMockDaNang
                                                  ? Colors.amberAccent
                                                  : AppTheme.safeColor)
                                              .withAlpha(35),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          _useMockDaNang
                                              ? 'MÔ PHỎNG'
                                              : 'GPS THẬT',
                                          style: TextStyle(
                                            color: _useMockDaNang
                                                ? Colors.amberAccent
                                                : AppTheme.safeColor,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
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
                          onPressed: _openNearbyTrailsSheet,
                          icon: const Icon(Icons.alt_route_rounded, size: 17),
                          label: const Text(
                            'Tuyến khác',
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

                    if (_isOfflineMap) ...[
                      const SizedBox(height: 6),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: _MapStatusPill(
                          icon: Icons.offline_pin_rounded,
                          label: 'CHẾ ĐỘ OFFLINE',
                          color: AppTheme.safeColor,
                        ),
                      ),
                    ],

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
                                                    ? 'LỆCH TUYẾN (${(_offRouteMonitor.distanceToRouteMeters ?? 0).round()} m)'
                                                    : _isReturningAlongTrack
                                                        ? 'Quay về điểm đầu'
                                                        : 'Hướng tham khảo: ${_nextRouteDirection()} · ${(_distanceToNextPointMeters() ?? 0).round()} m',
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
                                            'Quay hướng ${navGuidance.direction} · '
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
                title: _selectedTrail?.name ??
                    gpxRoute?.name ??
                    _destinationName ??
                    'Tuyến đường dự kiến',
                distanceKm: gpxRoute?.distanceKm ??
                    (_destinationPoint != null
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
                isOfflineReady: _selectedTrail != null
                    ? _downloadedPackIds.contains(_selectedTrail!.offlinePackId)
                    : _offlinePackId != null,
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
                      value: '${_currentPosition.latitude.toStringAsFixed(5)}, '
                          '${_currentPosition.longitude.toStringAsFixed(5)}',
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
          else if (_displayedTripId != null && _trackPoints.isNotEmpty)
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
                        Text(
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
                        ),
                        const Spacer(),
                        Text(
                          _useMockDaNang ? 'Mô phỏng' : 'GPS thật',
                          style: TextStyle(
                            color: _useMockDaNang
                                ? Colors.amberAccent
                                : AppTheme.safeColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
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
                              onPressed: _toggleTracking,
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
                              onPressed: _toggleTracking,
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
                              onPressed: _confirmFinishTracking,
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
                              onPressed: _toggleTracking,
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
                onPressed: _startNavigationFromPreview,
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

// ─── Digital Compass ────────────────────────────────────────────────────────

class _OffRouteAlertBanner extends StatelessWidget {
  const _OffRouteAlertBanner({required this.distanceMeters});

  final double? distanceMeters;

  @override
  Widget build(BuildContext context) => Container(
        width: 250,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xF2A52222),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.redAccent.shade100),
          boxShadow: const [
            BoxShadow(color: Colors.black38, blurRadius: 8),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.white,
                  size: 19,
                ),
                SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Bạn đang đi lệch khỏi tuyến đường!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              distanceMeters == null
                  ? 'GPS chưa đủ chính xác để cập nhật khoảng cách.'
                  : 'Cách tuyến GPX gần nhất: '
                      '${distanceMeters!.toStringAsFixed(0)} m',
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ],
        ),
      );
}

class _GpxInfoValue extends StatelessWidget {
  const _GpxInfoValue({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white60, size: 13),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
        ],
      );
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
