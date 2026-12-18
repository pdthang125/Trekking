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

  // ── Chế độ vị trí: Mô phỏng Đà Nẵng vs GPS Thực ───────────────────────────
  /// Mặc định bật chế độ Đà Nẵng để tránh bị máy ảo Android kéo sang Mountain View
  bool _useMockDaNang = true;
  bool _isTopographicMap = false;
  bool _isOfflineMap = false;
  String? _offlineTileRoot;
  String? _offlinePackId;
  GpxRoute? _gpxRoute;
  List<LatLng>? _gpxCoordinates;
  bool _showGpxInfo = true;
  final _offRouteMonitor = OffRouteMonitor();
  int _mockStepIndex = 0;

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
      final trips = await sl<TripLocalDatasource>().getAllTrips();
      final activeTrip = await sl<TripLocalDatasource>().getActiveTrip();
      final navigationStore = sl<NavigationLocalDatasource>();
      TripEntity? trip = activeTrip;
      var savedPoints = trip == null
          ? <GpsPoint>[]
          : await navigationStore.getTrackPoints(trip.id);
      if (activeTrip == null) {
        // A waypoint-only/photo-only item may be newer than the last recorded
        // track. Restore the newest trip that actually has a path.
        for (final candidate in trips) {
          final candidatePoints = await navigationStore.getTrackPoints(candidate.id);
          if (candidatePoints.isNotEmpty) {
            trip = candidate;
            savedPoints = candidatePoints;
            break;
          }
        }
        trip ??= trips.isEmpty ? null : trips.first;
      }
      final prefs = await SharedPreferences.getInstance();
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
        _isTrackSaved = activeTrip == null && savedPoints.isNotEmpty;
        _trackPoints
          ..clear()
          ..addAll(savedPoints.map((point) => point.toLatLng()));
        _lastRecordedTrackPosition = savedPoints.isEmpty
            ? null
            : savedPoints.last.toLatLng();
        _trackStartTime = trip?.startedAt;
        _trackElapsed = savedPoints.length > 1
            ? savedPoints.last.recordedAt.difference(savedPoints.first.recordedAt)
            : Duration.zero;
        _totalDistanceKm = trip?.totalDistanceKm ?? 0;
        if (_totalDistanceKm == 0 && savedPoints.length > 1) {
          for (var i = 1; i < savedPoints.length; i++) {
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
            const SnackBar(content: Text('Tải một gói tile trước để dùng bản đồ offline.')),
          );
        }
        return;
      }
    }
    if (mounted) setState(() => _isOfflineMap = !_isOfflineMap);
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
        if (_isTracking && _currentAccuracy != null &&
            _currentAccuracy! <= 30 && pos.accuracy <= 30) {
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

  Future<void> _toggleTracking() async {
    if (_isTracking) {
      await _pauseTracking();
      return;
    }
    if (_isTrackPaused && _activeTripId != null) {
      _resumeTracking();
      return;
    }

    try {
      final route = _gpxCoordinates ?? (_useMockDaNang ? _mockTrail : null);
      final startPosition = _useMockDaNang &&
              _gpxCoordinates != null &&
              route!.isNotEmpty
          ? route.first
          : _currentPosition;
      final trip = await sl<TripLocalDatasource>().createTrip(
        name: 'Trekking ${DateTime.now().toLocal().toString().substring(0, 16)}',
        notes: _useMockDaNang ? 'DEMO — tuyến mô phỏng Sơn Trà' : 'Track GPS thực',
      );
      final now = DateTime.now();
      final first = GpsPoint(
        latitude: startPosition.latitude,
        longitude: startPosition.longitude,
        altitude: _currentAltitude,
        accuracy: _currentAccuracy,
        recordedAt: now,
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
        _trackPoints
          ..clear()
          ..add(startPosition);
        _lastRecordedTrackPosition = startPosition;
        _currentPosition = startPosition;
        _totalDistanceKm = 0;
        _trackElapsed = Duration.zero;
        _trackStartTime = now;
        _routeProgressIndex = 0;
        _routePoints = [];
        _destinationPoint = null;
        _destinationName = null;
        _isReturningAlongTrack = false;
        _mockStepIndex = route == null || route.isEmpty
            ? 0
            : _nearestDemoRouteIndex(startPosition);
      });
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

  String _nextRouteDirection() {
    final route = _gpxCoordinates ?? (_useMockDaNang ? _mockTrail : null);
    if (route == null || route.length < 2) return '--';
    final nextIndex = (_routeProgressIndex + 1).clamp(0, route.length - 1).toInt();
    return _bearingToCardinal(
      _bearing(_currentPosition, route[nextIndex]),
    );
  }

  void _startTrackTimer() {
    _trackTimer?.cancel();
    var demoTick = 0;
    _trackTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted || !_isTracking) return;
      final now = DateTime.now();
      setState(() {
        _trackElapsed += const Duration(seconds: 1);
      });
      if (!_useMockDaNang) return;

      demoTick++;
      if (demoTick % 2 != 0) return;
      final route = _gpxCoordinates ?? _mockTrail;
      if (_mockStepIndex >= route.length - 1) {
        await _pauseTracking(routeComplete: true);
        return;
      }

      final nextPoint = route[++_mockStepIndex];
      final nowPoint = GpsPoint(
        latitude: nextPoint.latitude,
        longitude: nextPoint.longitude,
        altitude: 621 - (_mockStepIndex % 6) * 8.0,
        accuracy: 3,
        recordedAt: now,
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
      if (!mounted) return;
      setState(() {
        _totalDistanceKm += _haversineKm(_currentPosition, nextPoint);
        _currentPosition = nextPoint;
        _currentAltitude = nowPoint.altitude;
        _currentSpeed = 1.1;
        _currentAccuracy = 3;
        _trackPoints.add(nextPoint);
      });
      _lastRecordedTrackPosition = nextPoint;
      _updateRouteProgress(nextPoint);
      if (_isLockedToGPS) {
        _mapController.move(nextPoint, _mapController.camera.zoom);
      }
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
    await sl<TripLocalDatasource>().updateTrip(
      id: tripId,
      totalDistanceKm: _totalDistanceKm,
      maxAltitude: _currentAltitude,
    );
  }

  void _resumeTracking() {
    setState(() {
      _isTracking = true;
      _isTrackPaused = false;
      _isReturningAlongTrack = false;
    });
    _startTrackTimer();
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
        content: Text('Đường quay về được tạo từ track đã lưu, dùng được offline.'),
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
                name: 'Điểm đã lưu ${DateTime.now().toLocal().toString().substring(0, 10)}',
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
        recordedAt: DateTime.now(),
      );

      var tripId = _activeTripId ?? _displayedTripId;
      if (tripId == null) {
        final photoTrip = await sl<TripLocalDatasource>().createTrip(
          name: 'Kỷ niệm ${DateTime.now().toLocal().toString().substring(0, 10)}',
          notes: 'Chuyến chứa ảnh kỷ niệm được tạo tự động',
        );
        tripId = photoTrip.id;
        await sl<TripLocalDatasource>().endTrip(tripId);
        _displayedTripId = tripId;
      }
      final wp = await sl<NavigationLocalDatasource>().addWaypoint(
        tripId: tripId,
        name: 'Ảnh kỷ niệm ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
        position: gpsPoint,
        category: 'memory',
        photoPath: savedPath,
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
      _gpxRoute = route;
      _gpxCoordinates = List.unmodifiable(points);
      _showGpxInfo = true;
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
      _gpxRoute = null;
      _gpxCoordinates = null;
      _routeProgressIndex = 0;
      _remainingRouteKm = 0;
      _offRouteMonitor.reset();
      _showGpxInfo = true;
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
    final hasTrack = _trackPoints.length >= 2;
    final gpxRoute = _gpxRoute;
    final gpxPoints = gpxRoute?.points ?? const <GpxRoutePoint>[];
    final isDemoPlan = gpxRoute == null && _useMockDaNang;
    final gpxElevations = gpxRoute?.elevations.toList() ?? const <double>[];
    final minimumGpxElevation =
        gpxElevations.isEmpty ? null : gpxElevations.reduce(math.min).round();
    final maximumGpxElevation =
        gpxElevations.isEmpty ? null : gpxElevations.reduce(math.max).round();
    final isCompassCompact =
        _compassCompactOverride ?? (gpxRoute != null && _showGpxInfo);
    final compassWidth = isCompassCompact ? 94.0 : 82.0;
    final gpxInfoMaxWidth =
        (MediaQuery.sizeOf(context).width - 100 - compassWidth)
            .clamp(110.0, 250.0);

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
                tileProvider: _isOfflineMap
                    ? FileTileProvider()
                    : NetworkTileProvider(),
                userAgentPackageName: 'com.vku.trekguard',
                minNativeZoom: _isOfflineMap ? 10 : 0,
                maxNativeZoom: _isOfflineMap
                    ? 15
                    : _isTopographicMap
                        ? 17
                        : 19,
              ),

              // Route (đường đến điểm đến)
              if (hasRoute)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 5,
                      color: _isStraightLineFallback
                          ? Colors.deepPurpleAccent.withAlpha(120)
                          : Colors.deepPurpleAccent.withAlpha(200),
                    ),
                  ],
                ),

              // Track (đường đã đi)
              if (isDemoPlan)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _mockTrail,
                      strokeWidth: 5,
                      color: Colors.amberAccent.withAlpha(170),
                      pattern: const StrokePattern.dotted(),
                    ),
                  ],
                ),

              if (hasTrack)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _trackPoints,
                      strokeWidth: 4,
              color: AppTheme.safeColor.withAlpha(
                _isReturningAlongTrack ? 70 : 220,
              ),
                    ),
                  ],
                ),

              // Imported GPX route stays separate from route and live track.
              if (gpxPoints.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: gpxPoints.map((point) => point.position).toList(),
                      strokeWidth: 5,
                      color: Colors.amberAccent,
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
                      width: 64,
                      height: 44,
                      child: _GpxEndpointMarker(
                        label: 'START',
                        color: Colors.greenAccent.shade700,
                        icon: Icons.flag_rounded,
                      ),
                    ),
                    if (gpxPoints.length > 1)
                      Marker(
                        point: gpxPoints.last.position,
                        width: 64,
                        height: 44,
                        child: const _GpxEndpointMarker(
                          label: 'END',
                          color: Colors.redAccent,
                          icon: Icons.sports_score_rounded,
                        ),
                      ),
                  ],
                ),

              // Current position (animated blue dot)
              AnimatedBuilder(
                animation: _pulseAnim,
                builder: (_, __) => MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentPosition,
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

          // ═══════════════════════════════════════════
          // Persistent attribution for the active tile provider.
          Positioned(
            left: 10,
            bottom: _displayedTripId != null && _trackPoints.isNotEmpty
                ? 285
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

          if (gpxRoute != null && (_showGpxInfo || _offRouteMonitor.isOffRoute))
            Positioned(
              top: 100,
              left: 64,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: gpxInfoMaxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_showGpxInfo)
                      Container(
                        width: 250,
                        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                        decoration: BoxDecoration(
                          color: const Color(0xF2161C2A),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.amberAccent.withAlpha(150),
                          ),
                          boxShadow: const [
                            BoxShadow(color: Colors.black38, blurRadius: 8),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.route_rounded,
                                  color: Colors.amberAccent,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    gpxRoute.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Close route information',
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 30,
                                    height: 30,
                                  ),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white70,
                                    size: 18,
                                  ),
                                  onPressed: () =>
                                      setState(() => _showGpxInfo = false),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 12,
                              runSpacing: 5,
                              children: [
                                _GpxInfoValue(
                                  icon: Icons.straighten_rounded,
                                  text:
                                      '${gpxRoute.distanceKm.toStringAsFixed(2)} km',
                                ),
                                _GpxInfoValue(
                                  icon: Icons.place_outlined,
                                  text: '${gpxRoute.points.length} points',
                                ),
                                _GpxInfoValue(
                                  icon: Icons.terrain_rounded,
                                  text: minimumGpxElevation == null
                                      ? 'Elevation unavailable'
                                      : '$minimumGpxElevation–'
                                          '$maximumGpxElevation m',
                                ),
                              ],
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.redAccent.shade100,
                                  visualDensity: VisualDensity.compact,
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                ),
                                onPressed: _clearImportedRoute,
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 16,
                                ),
                                label: const Text('Clear GPX'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_isTracking && _offRouteMonitor.isOffRoute)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _OffRouteAlertBanner(
                          distanceMeters:
                              _offRouteMonitor.distanceToRouteMeters,
                        ),
                      ),
                  ],
                ),
              ),
            ),

          // 2. TOP BAR (search + info)
          // ═══════════════════════════════════════════
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        // Search bar
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _showSearch = true),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              decoration: BoxDecoration(
                                color: const Color(0xFF161C2A).withAlpha(242),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _showSearch
                                      ? AppTheme.safeColor
                                      : Colors.white24,
                                  width: 1.5,
                                ),
                              ),
                              child: _showSearch
                                  ? TextField(
                                      controller: _searchController,
                                      autofocus: true,
                                      onChanged: _onSearchChanged,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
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
                                          vertical: 12,
                                        ),
                                      ),
                                    )
                                  : Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.search_rounded,
                                            color: Colors.white70,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _destinationName ??
                                                'Tìm kiếm địa điểm...',
                                            style: TextStyle(
                                              color: _destinationName != null
                                                  ? Colors.white
                                                  : const Color(
                                                      0xFFB0BAC9,
                                                    ),
                                              fontSize: 14,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Nút chuyển đổi Demo / GPS thực
                        _MapIconButton(
                          icon: _useMockDaNang
                              ? Icons.location_city_rounded
                              : Icons.satellite_alt_rounded,
                          color: _useMockDaNang
                              ? AppTheme.safeColor
                              : Colors.white70,
                          tooltip: _useMockDaNang
                              ? 'Đang ở chế độ Demo Đà Nẵng '
                                  '(Chạm để đổi sang GPS Thực)'
                              : 'Đang dùng GPS Thiết bị '
                                  '(Chạm để đổi sang Demo Đà Nẵng)',
                          onPressed: _toggleLocationMode,
                        ),
                        const SizedBox(width: 8),

                        _MapIconButton(
                          icon: _isOfflineMap
                              ? Icons.offline_pin_rounded
                              : Icons.cloud_download_rounded,
                          color: _isOfflineMap ? AppTheme.safeColor : Colors.white70,
                          tooltip: _isOfflineMap
                              ? 'Đang dùng tile đã tải · chạm để chuyển online'
                              : 'Chuyển sang bản đồ offline đã tải',
                          onPressed: _toggleOfflineMap,
                        ),
                        const SizedBox(width: 8),

                        // Offline map button
                        if (widget.showOfflineMapsButton)
                          _MapIconButton(
                            icon: Icons.download_rounded,
                            tooltip: 'Bản đồ ngoại tuyến',
                            onPressed: () => context.push('/offline-maps'),
                          ),
                      ],
                    ),

                    const SizedBox(height: 7),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 6,
                        children: [
                          _MapStatusPill(
                            icon: _useMockDaNang
                                ? Icons.science_rounded
                                : Icons.gps_fixed_rounded,
                            label: _useMockDaNang ? 'MÔ PHỎNG' : 'GPS THẬT',
                            color: _useMockDaNang
                                ? Colors.amberAccent
                                : AppTheme.safeColor,
                          ),
                          _MapStatusPill(
                            icon: Icons.route_rounded,
                            label: _isTracking ? 'ĐANG GHI TRACK' : 'CHƯA GHI',
                            color: _isTracking ? AppTheme.safeColor : Colors.white70,
                          ),
                          _MapStatusPill(
                            icon: _isOfflineMap
                                ? Icons.offline_pin_rounded
                                : _isTopographicMap
                                    ? Icons.terrain_rounded
                                    : Icons.cloud_done_rounded,
                            label: _isOfflineMap
                                ? 'BẢN ĐỒ OFFLINE'
                                : _isTopographicMap
                                    ? 'ĐỊA HÌNH ONLINE'
                                    : 'TILE SERVER',
                            color: _isOfflineMap
                                ? AppTheme.safeColor
                                : Colors.lightBlueAccent,
                          ),
                          if (_gpxRoute != null)
                            _MapStatusPill(
                              icon: Icons.navigation_rounded,
                              label:
                                  'GPX OFFLINE · ${_remainingRouteKm.toStringAsFixed(1)} KM · ${_nextRouteDirection()}',
                              color: Colors.amberAccent,
                            )
                          else if (_useMockDaNang)
                            const _MapStatusPill(
                              icon: Icons.alt_route_rounded,
                              label: 'TUYẾN DEMO SƠN TRÀ',
                              color: Colors.amberAccent,
                            ),
                          if (_destinationPoint != null)
                            _MapStatusPill(
                              icon: _isStraightLineFallback
                                  ? Icons.straighten_rounded
                                  : Icons.alt_route_rounded,
                              label: _isStraightLineFallback
                                  ? 'HƯỚNG THẲNG'
                                  : 'TUYẾN ĐƯỜNG',
                              color: Colors.deepPurpleAccent.shade100,
                            ),
                        ],
                      ),
                    ),

                    // Search results dropdown
                    if (_searchResults.isNotEmpty || _isSearching)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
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
                  ],
                ),
              ),
            ),
          ),

          // ═══════════════════════════════════════════
          if (!_showSearch && _searchResults.isEmpty)
            Positioned(
              top: 100,
              left: 10,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PopupMenuButton<bool>(
                    tooltip: 'Loại bản đồ',
                    color: const Color(0xFF1B2232),
                    elevation: 10,
                    offset: const Offset(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (isTopographic) {
                      setState(() => _isTopographicMap = isTopographic);
                    },
                    itemBuilder: (context) => [
                      _mapTypeMenuItem(
                        value: false,
                        icon: Icons.map_outlined,
                        title: 'Normal Map',
                        subtitle: 'OpenStreetMap',
                        selected: !_isTopographicMap,
                      ),
                      _mapTypeMenuItem(
                        value: true,
                        icon: Icons.terrain_rounded,
                        title: 'Topographic Map',
                        subtitle: 'OpenTopoMap',
                        selected: _isTopographicMap,
                      ),
                    ],
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF161C2A).withAlpha(242),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white24),
                        boxShadow: const [
                          BoxShadow(color: Colors.black38, blurRadius: 8),
                        ],
                      ),
                      child: const Icon(
                        Icons.layers_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF161C2A).withAlpha(220),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      _isTopographicMap ? 'TOPO' : 'OSM',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Material(
                    color: const Color(0xFF161C2A).withAlpha(242),
                    borderRadius: BorderRadius.circular(10),
                    child: Tooltip(
                      message: 'Import GPX route',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: _importGpxRoute,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white24),
                            boxShadow: const [
                              BoxShadow(color: Colors.black38, blurRadius: 8),
                            ],
                          ),
                          child: const Icon(
                            Icons.file_open_rounded,
                            color: Colors.amberAccent,
                            size: 21,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // 3. DIGITAL COMPASS
          // ═══════════════════════════════════════════
          Positioned(
            top: 100,
            right: 12,
            child: Tooltip(
              message: isCompassCompact
                  ? 'Tap to expand compass'
                  : 'Tap to compact compass',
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
          ),

          // ═══════════════════════════════════════════
          // 4. RIGHT FABs
          // ═══════════════════════════════════════════
          Positioned(
            bottom: 100,
            right: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // GPS follow lock
                _MapFab(
                  heroTag: 'gps_lock',
                  icon: _isLockedToGPS
                      ? Icons.gps_fixed_rounded
                      : Icons.gps_not_fixed_rounded,
                  color: _isLockedToGPS ? AppTheme.safeColor : Colors.white70,
                  tooltip: 'Căn giữa vị trí',
                  onPressed: _centerOnLocation,
                ),
                const SizedBox(height: 10),

                // Track record
                _MapFab(
                  heroTag: 'track_toggle',
                  icon: _isTracking
                      ? Icons.pause_rounded
                      : _isTrackPaused
                          ? Icons.play_arrow_rounded
                          : Icons.fiber_manual_record_rounded,
                  color: _isTracking
                      ? AppTheme.dangerColor
                      : _isTrackPaused
                          ? Colors.amberAccent
                          : Colors.white70,
                  tooltip: _isTracking
                      ? 'Tạm dừng ghi vết'
                      : _isTrackPaused
                          ? 'Tiếp tục ghi vết'
                          : 'Bắt đầu ghi vết',
                  onPressed: _toggleTracking,
                ),
                const SizedBox(height: 10),

                // Add waypoint
                _MapFab(
                  heroTag: 'add_waypoint',
                  icon: Icons.add_location_rounded,
                  color: Colors.amberAccent,
                  tooltip: 'Ghim điểm mốc',
                  onPressed: _addWaypoint,
                ),
                const SizedBox(height: 10),

                // Photo memory
                _MapFab(
                  heroTag: 'photo_memory',
                  icon: Icons.photo_camera_rounded,
                  color: Colors.pinkAccent,
                  tooltip: 'Chụp ảnh kỷ niệm',
                  onPressed: _capturePhotoMemory,
                ),
                const SizedBox(height: 10),

                // GPS info panel toggle
                _MapFab(
                  heroTag: 'gps_info',
                  icon: Icons.info_outline_rounded,
                  color: _showGpsInfo ? Colors.blueAccent : Colors.white,
                  tooltip: 'Thông tin GPS',
                  onPressed: () => setState(() => _showGpsInfo = !_showGpsInfo),
                ),
              ],
            ),
          ),

          // ═══════════════════════════════════════════
          // 5. TRACK STATS
          // ═══════════════════════════════════════════
          if (_displayedTripId != null && _trackPoints.isNotEmpty)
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
                  color: const Color(0xFF1B2232).withAlpha(230),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.safeColor.withAlpha(100),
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
                              ? 'ĐANG GHI'
                              : _isTrackPaused
                                  ? 'ĐÃ TẠM DỪNG'
                                  : 'CHUYẾN ĐÃ LƯU',
                          style: TextStyle(
                            color: _isTracking
                                ? AppTheme.dangerColor
                                : _isTrackPaused
                                    ? Colors.amberAccent
                                    : AppTheme.safeColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                        const Spacer(),
                        if (_useMockDaNang)
                          const Text(
                            'MÔ PHỎNG',
                            style: TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          )
                        else
                          const Text(
                            'GPS THẬT',
                            style: TextStyle(
                              color: AppTheme.safeColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _TrackLegendItem(
                          color: AppTheme.safeColor,
                          label: 'ĐƯỜNG ĐÃ ĐI',
                        ),
                        if (_gpxRoute != null)
                          const _TrackLegendItem(
                            color: Colors.amberAccent,
                            label: 'TUYẾN GPX',
                          ),
                        if (_isReturningAlongTrack)
                          const _TrackLegendItem(
                            color: Colors.deepPurpleAccent,
                            label: 'QUAY VỀ',
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _isOfflineMap
                          ? 'Đang lưu trên thiết bị · GPS vẫn ghi khi mất mạng'
                          : 'Track được lưu trên thiết bị',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _StatRow(
                      icon: Icons.timer_rounded,
                      value: _formatDuration(_trackElapsed),
                      color: Colors.white,
                    ),
                    _StatRow(
                      icon: Icons.straighten_rounded,
                      value: '${_totalDistanceKm.toStringAsFixed(2)} km',
                      color: Colors.white,
                    ),
                    _StatRow(
                      icon: Icons.location_pin,
                      value: '${_trackPoints.length} điểm',
                      color: Colors.white70,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (_isTracking)
                          OutlinedButton.icon(
                            onPressed: _toggleTracking,
                            icon: const Icon(Icons.pause_rounded, size: 17),
                            label: const Text('Tạm dừng'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.amberAccent,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        if (_isTrackPaused)
                          OutlinedButton.icon(
                            onPressed: _toggleTracking,
                            icon: const Icon(Icons.play_arrow_rounded, size: 17),
                            label: const Text('Tiếp tục'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.safeColor,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        if (_isTracking || _isTrackPaused)
                          FilledButton.icon(
                            onPressed: _finishTracking,
                            icon: const Icon(Icons.save_rounded, size: 16),
                            label: const Text('Lưu chuyến'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.safeColor,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        if (!_isTracking && _trackPoints.length > 1)
                          OutlinedButton.icon(
                            onPressed: _navigateBackAlongTrack,
                            icon: const Icon(Icons.undo_rounded, size: 17),
                            label: const Text('Quay về điểm đầu'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.deepPurpleAccent.shade100,
                              side: BorderSide(
                                color: Colors.deepPurpleAccent.withAlpha(150),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        if (_isTrackSaved)
                          TextButton.icon(
                            onPressed: _toggleTracking,
                            icon: const Icon(Icons.add_road_rounded, size: 17),
                            label: const Text('Ghi chuyến mới'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.safeColor,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          // ═══════════════════════════════════════════
          // 6. ROUTE BANNER
          // ═══════════════════════════════════════════
          if (_destinationPoint != null &&
              !_isTracking &&
              !(_displayedTripId != null && _trackPoints.isNotEmpty))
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
                  color: const Color(0xFF1B2232).withAlpha(230),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.deepPurpleAccent.withAlpha(120),
                  ),
                ),
                child: Row(
                  children: [
                    if (_isLoadingRoute)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.deepPurpleAccent,
                          strokeWidth: 2,
                        ),
                      )
                    else
                      const Icon(
                        Icons.directions_rounded,
                        color: Colors.deepPurpleAccent,
                        size: 20,
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _destinationName ?? 'Điểm đến',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${_haversineKm(_currentPosition, _destinationPoint!).toStringAsFixed(2)} km · '
                            '${_bearingToCardinal(_bearing(_currentPosition, _destinationPoint!))}',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                            ),
                          ),
                          if (_isStraightLineFallback)
                            const Text(
                              'Chỉ phương hướng đường thẳng · không phải tuyến đi bộ',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.amberAccent,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white54,
                        size: 20,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: _clearRoute,
                    ),
                  ],
                ),
              ),
            ),

          // ═══════════════════════════════════════════
          // 7. GPS INFO PANEL
          // ═══════════════════════════════════════════
          if (_showGpsInfo)
            Positioned(
              bottom: 24,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D1117).withAlpha(230),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.blueAccent.withAlpha(120),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '📡 GPS INFO',
                      style: TextStyle(
                        color: Colors.blueAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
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
            ),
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
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontFamily: 'monospace',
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
          Text(label, style: TextStyle(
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
