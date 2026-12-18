import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:trekguard_ai/features/navigation/domain/off_route_monitor.dart';

void main() {
  const route = [
    LatLng(0, 0),
    LatLng(0, 0.01),
  ];
  const onRoute = LatLng(0, 0.005);
  const withinThirtyMeters = LatLng(0.0001, 0.005);
  const beyondThirtyMeters = LatLng(0.00036, 0.005);
  const nearRoute = LatLng(0.00009, 0.005);

  group('distanceToPolylineMeters', () {
    test('returns zero when the GPS point lies on the route segment', () {
      expect(
        OffRouteMonitor.distanceToPolylineMeters(onRoute, route),
        closeTo(0, 0.01),
      );
    });

    test('finds the closest segment across a multi-segment route', () {
      const multiSegmentRoute = [
        LatLng(0, 0),
        LatLng(0, 0.001),
        LatLng(0.001, 0.001),
        LatLng(0.001, 0.002),
        LatLng(0.002, 0.002),
      ];
      const pointNearThirdSegment = LatLng(0.0005, 0.001);

      expect(
        OffRouteMonitor.distanceToPolylineMeters(
          pointNearThirdSegment,
          multiSegmentRoute,
        ),
        lessThan(1),
      );
    });
  });

  group('OffRouteMonitor', () {
    late OffRouteMonitor monitor;

    setUp(() => monitor = OffRouteMonitor());

    OffRouteTransition update(
      LatLng position, {
      double accuracy = 5,
      bool tracking = true,
      List<LatLng>? points = route,
    }) =>
        monitor.update(
          routePoints: points,
          position: position,
          accuracyMeters: accuracy,
          isTracking: tracking,
        );

    test('does not alert when the user is on the route', () {
      expect(update(onRoute), OffRouteTransition.none);
      expect(monitor.isOffRoute, isFalse);
      expect(monitor.distanceToRouteMeters, closeTo(0, 0.01));
    });

    test('does not alert for a distance below 30 meters', () {
      expect(update(withinThirtyMeters), OffRouteTransition.none);
      expect(update(withinThirtyMeters), OffRouteTransition.none);
      expect(update(withinThirtyMeters), OffRouteTransition.none);
      expect(monitor.isOffRoute, isFalse);
      expect(monitor.distanceToRouteMeters, lessThan(30));
    });

    test('waits for three consecutive fixes beyond 30 meters', () {
      expect(update(beyondThirtyMeters), OffRouteTransition.none);
      expect(update(beyondThirtyMeters), OffRouteTransition.none);
      expect(monitor.isOffRoute, isFalse);
    });

    test('activates after three consecutive fixes beyond 30 meters', () {
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);

      expect(update(beyondThirtyMeters), OffRouteTransition.wentOffRoute);
      expect(monitor.isOffRoute, isTrue);
      expect(monitor.distanceToRouteMeters, greaterThan(30));
      expect(update(beyondThirtyMeters), OffRouteTransition.none);
    });

    test('returns only after three consecutive fixes below 20 meters', () {
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);

      expect(update(nearRoute), OffRouteTransition.none);
      expect(update(nearRoute), OffRouteTransition.none);
      expect(monitor.isOffRoute, isTrue);
      expect(update(nearRoute), OffRouteTransition.returnedToRoute);
      expect(monitor.isOffRoute, isFalse);
    });

    test('ignores poor accuracy and breaks consecutive-fix sequences', () {
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);

      expect(
        update(beyondThirtyMeters, accuracy: 26),
        OffRouteTransition.none,
      );
      expect(monitor.distanceToRouteMeters, isNull);
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);
      expect(monitor.isOffRoute, isFalse);
      expect(update(beyondThirtyMeters), OffRouteTransition.wentOffRoute);
    });

    test('poor accuracy does not clear an active alert using stale distance',
        () {
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);

      expect(update(nearRoute, accuracy: 75), OffRouteTransition.none);
      expect(monitor.isOffRoute, isTrue);
      expect(monitor.distanceToRouteMeters, isNull);
    });

    test('does not alert before tracking is enabled', () {
      expect(
        update(beyondThirtyMeters, tracking: false),
        OffRouteTransition.none,
      );
      expect(
        update(beyondThirtyMeters, tracking: false),
        OffRouteTransition.none,
      );
      expect(
        update(beyondThirtyMeters, tracking: false),
        OffRouteTransition.none,
      );
      expect(monitor.isOffRoute, isFalse);
    });

    test('stopping tracking resets an active alert and its counters', () {
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);
      expect(monitor.isOffRoute, isTrue);

      expect(
        update(beyondThirtyMeters, tracking: false),
        OffRouteTransition.none,
      );
      expect(monitor.isOffRoute, isFalse);
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);
      expect(monitor.isOffRoute, isFalse);
    });

    test('removing the GPX route resets the alert and counters', () {
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);
      update(beyondThirtyMeters);
      expect(monitor.isOffRoute, isTrue);

      expect(
        update(beyondThirtyMeters, points: null),
        OffRouteTransition.none,
      );
      expect(monitor.isOffRoute, isFalse);
      expect(monitor.distanceToRouteMeters, isNull);
    });

    test('invalid GPS coordinates cannot activate an alert', () {
      const invalidPosition = LatLng(double.nan, 0);
      for (var i = 0; i < 4; i++) {
        expect(update(invalidPosition), OffRouteTransition.none);
      }
      expect(monitor.isOffRoute, isFalse);
    });
  });
}
