import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// State transition produced by an accepted GPS update.
enum OffRouteTransition {
  /// No transition occurred.
  none,

  /// Three consecutive accurate fixes moved farther than the alert threshold.
  wentOffRoute,

  /// Three consecutive accurate fixes returned within the recovery threshold.
  returnedToRoute,
}

/// Detects when accurate, consecutive GPS fixes move away from a GPX polyline.
class OffRouteMonitor {
  /// Distance beyond which consecutive fixes count as off route.
  static const double offRouteThresholdMeters = 30;

  /// Distance within which consecutive fixes count as back on route.
  static const double returnThresholdMeters = 20;

  /// Maximum horizontal GPS accuracy accepted by the detector.
  static const double maximumAccuracyMeters = 25;

  /// Consecutive accepted fixes required before changing alert state.
  static const int requiredConsecutiveFixes = 3;

  /// Whether the current accepted GPS state is off route.
  bool isOffRoute = false;

  /// Distance to the nearest route segment from the last accepted fix.
  RouteMatch? match;
  double? get distanceToRouteMeters => match?.meters;
  int _farFixCount = 0;
  int _nearFixCount = 0;

  /// Consumes a GPS fix and returns only a newly changed alert state.
  ///
  /// The fix is ignored for decisions when it is invalid or its reported
  /// horizontal accuracy is worse than [maximumAccuracyMeters].
  OffRouteTransition update({
    required List<LatLng>? routePoints,
    required LatLng? position,
    required double? accuracyMeters,
    required bool isTracking,
    Set<int> breaks = const {},
  }) {
    if (!isTracking || routePoints == null || routePoints.length < 2) {
      reset();
      return OffRouteTransition.none;
    }

    if (!_isValidCoordinate(position) ||
        accuracyMeters == null ||
        !accuracyMeters.isFinite ||
        accuracyMeters <= 0 ||
        accuracyMeters > maximumAccuracyMeters) {
      invalidateGpsFix();
      return OffRouteTransition.none;
    }

    match = nearest(position!, routePoints, breaks: breaks);
    final distance = distanceToRouteMeters;
    if (distance == null || !distance.isFinite) {
      _farFixCount = 0;
      _nearFixCount = 0;
      match = null;
      return OffRouteTransition.none;
    }

    if (isOffRoute) {
      _farFixCount = 0;
      _nearFixCount = distance < returnThresholdMeters ? _nearFixCount + 1 : 0;
      if (_nearFixCount >= requiredConsecutiveFixes) {
        isOffRoute = false;
        _nearFixCount = 0;
        return OffRouteTransition.returnedToRoute;
      }
      return OffRouteTransition.none;
    }

    _nearFixCount = 0;
    _farFixCount = distance > offRouteThresholdMeters + accuracyMeters
        ? _farFixCount + 1
        : 0;
    if (_farFixCount >= requiredConsecutiveFixes) {
      isOffRoute = true;
      _farFixCount = 0;
      return OffRouteTransition.wentOffRoute;
    }
    return OffRouteTransition.none;
  }

  /// Clears the active alert, distance and consecutive-fix counters.
  void reset() {
    isOffRoute = false;
    invalidateGpsFix();
  }

  /// Discards stale distance and candidate streaks.
  ///
  /// The active alert state is preserved until a reliable fix changes it.
  void invalidateGpsFix() {
    match = null;
    _farFixCount = 0;
    _nearFixCount = 0;
  }

  /// Returns the closest distance from [position] to any GPX line segment.
  ///
  /// Coordinates are projected into a local tangent plane centered on the
  /// GPS fix. This is accurate for trekking-scale routes and treats every
  /// adjacent point pair as a segment, rather than only comparing waypoints.
  static double? distanceToPolylineMeters(
    LatLng position,
    List<LatLng> routePoints,
  ) =>
      nearest(position, routePoints)?.meters;

  static RouteMatch? nearest(LatLng position, List<LatLng> routePoints,
      {Set<int> breaks = const {}}) {
    if (!_isValidCoordinate(position) || routePoints.length < 2) return null;

    final originLatitude = position.latitude * math.pi / 180;
    final originLongitude = position.longitude;
    final projected = <_LocalPoint?>[
      for (final point in routePoints)
        _project(point, originLatitude, originLongitude),
    ];

    RouteMatch? result;
    var closestDistanceSquared = double.infinity;
    for (var i = 0; i < projected.length - 1; i++) {
      if (breaks.contains(i + 1)) continue;
      final start = projected[i];
      final end = projected[i + 1];
      if (start == null || end == null) continue;

      final segmentX = end.x - start.x;
      if ((routePoints[i].longitude - originLongitude).abs() > 90 &&
          (routePoints[i + 1].longitude - originLongitude).abs() > 90 &&
          start.x * end.x < 0) continue;
      final segmentY = end.y - start.y;
      final segmentLengthSquared = segmentX * segmentX + segmentY * segmentY;
      final projection = segmentLengthSquared == 0
          ? 0.0
          : (-(start.x * segmentX + start.y * segmentY) / segmentLengthSquared)
              .clamp(0.0, 1.0);
      final nearestX = start.x + projection * segmentX;
      final nearestY = start.y + projection * segmentY;
      final distanceSquared = nearestX * nearestX + nearestY * nearestY;
      if (distanceSquared < closestDistanceSquared) {
        closestDistanceSquared = distanceSquared;
        final a = routePoints[i];
        final b = routePoints[i + 1];
        final delta = (b.longitude - a.longitude + 540) % 360 - 180;
        final point = LatLng(
            a.latitude + projection * (b.latitude - a.latitude),
            (a.longitude + projection * delta + 540) % 360 - 180);
        result = RouteMatch(point, math.sqrt(distanceSquared), i, projection);
      }
    }

    return result;
  }

  static _LocalPoint? _project(
    LatLng coordinate,
    double originLatitude,
    double originLongitude,
  ) {
    if (!_isValidCoordinate(coordinate)) return null;
    final latitude = coordinate.latitude * math.pi / 180;
    var longitudeDelta = coordinate.longitude - originLongitude;
    if (longitudeDelta > 180) longitudeDelta -= 360;
    if (longitudeDelta < -180) longitudeDelta += 360;

    const earthRadiusMeters = 6371000.0;
    return _LocalPoint(
      x: earthRadiusMeters *
          longitudeDelta *
          math.pi /
          180 *
          math.cos(originLatitude),
      y: earthRadiusMeters * (latitude - originLatitude),
    );
  }

  static bool _isValidCoordinate(LatLng? point) =>
      point != null &&
      point.latitude.isFinite &&
      point.longitude.isFinite &&
      point.latitude >= -90 &&
      point.latitude <= 90 &&
      point.longitude >= -180 &&
      point.longitude <= 180;
}

class _LocalPoint {
  const _LocalPoint({required this.x, required this.y});

  final double x;
  final double y;
}

class RouteMatch {
  const RouteMatch(this.point, this.meters, this.index, this.fraction);
  final LatLng point;
  final double meters;
  final int index;
  final double fraction;
}
