import 'dart:convert';

import 'package:latlong2/latlong.dart';
import 'package:xml/xml.dart';

import 'entities/navigation_entities.dart';

/// A route parsed from a GPX document.
///
/// This model is independent from GPS tracks and turn-by-turn route state in
/// NavigationPage.
class GpxRoute {
  /// Creates a parsed GPX route.
  const GpxRoute({
    required this.name,
    required this.points,
  });

  /// The GPX route or track name, or the selected filename when unnamed.
  final String name;

  /// Ordered valid coordinates from the selected GPX geometry.
  final List<GpxRoutePoint> points;

  Set<int> get breaks => {
        for (var i = 1; i < points.length; i++)
          if (points[i].segmentIndex != points[i - 1].segmentIndex) i,
      };

  List<List<LatLng>> get segments {
    final result = <List<LatLng>>[];
    for (var i = 0; i < points.length; i++) {
      if (i == 0 || points[i].segmentIndex != points[i - 1].segmentIndex) {
        result.add([]);
      }
      result.last.add(points[i].position);
    }
    return result;
  }

  /// Total distance between consecutive coordinates, in kilometers.
  double get distanceKm {
    const distance = Distance(roundResult: false);
    var meters = 0.0;
    for (var i = 1; i < points.length; i++) {
      if (points[i].segmentIndex != points[i - 1].segmentIndex) continue;
      meters += distance.as(
        LengthUnit.Meter,
        points[i - 1].position,
        points[i].position,
      );
    }
    return meters / 1000;
  }

  /// Available elevation values, in meters.
  Iterable<double> get elevations =>
      points.map((point) => point.elevationMeters).whereType<double>();

  /// Total elevation gain across consecutive points with elevation, in meters.
  double get elevationGainMeters {
    var gain = 0.0;
    double? prev;
    int? segment;
    for (final point in points) {
      if (segment != point.segmentIndex) prev = null;
      segment = point.segmentIndex;
      final ele = point.elevationMeters;
      if (ele == null) continue;
      if (prev != null && ele > prev) gain += ele - prev;
      prev = ele;
    }
    return gain;
  }

  /// Total elevation loss across consecutive points with elevation, in meters.
  double get elevationLossMeters {
    var loss = 0.0;
    double? prev;
    int? segment;
    for (final point in points) {
      if (segment != point.segmentIndex) prev = null;
      segment = point.segmentIndex;
      final ele = point.elevationMeters;
      if (ele == null) continue;
      if (prev != null && ele < prev) loss += prev - ele;
      prev = ele;
    }
    return loss;
  }

  static String fromRecording(
      TripEntity trip, List<GpsPoint> points, List<WaypointEntity> waypoints) {
    final segments = <List<GpxRoutePoint>>[];
    int? last;
    for (final p in points) {
      if (last != p.segmentIndex) segments.add([]);
      last = p.segmentIndex;
      segments.last.add(GpxRoutePoint(
          position: p.toLatLng(),
          recordedAt: p.recordedAt,
          elevationMeters: p.altitude));
    }
    final selected = waypoints.where((w) => w.tripId == trip.id).toList();
    return toGpxXml(name: trip.name, segments: segments, waypoints: [
      for (final wp in selected)
        (
          name: wp.name,
          position: wp.position.toLatLng(),
          altitude: wp.position.altitude,
          note: wp.note
        )
    ], waypointTimes: [
      for (final wp in selected) wp.capturedAt ?? wp.position.recordedAt
    ]);
  }

  /// Exports recorded track segments and optional waypoints as GPX 1.1 XML.
  static String toGpxXml({
    required String name,
    required List<List<GpxRoutePoint>> segments,
    List<({String name, LatLng position, double? altitude, String? note})>
        waypoints = const [],
    List<DateTime> waypointTimes = const [],
  }) {
    final buffer = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln(
        '<gpx version="1.1" creator="TrekGuard AI" '
        'xmlns="http://www.topografix.com/GPX/1/1">',
      )
      ..writeln('  <metadata>')
      ..writeln('    <name>${_escapeXml(name)}</name>')
      ..writeln('    <time>${DateTime.now().toUtc().toIso8601String()}</time>')
      ..writeln('  </metadata>');

    for (var i = 0; i < waypoints.length; i++) {
      final wp = waypoints[i];
      buffer.writeln(
        '  <wpt lat="${wp.position.latitude.toStringAsFixed(6)}" '
        'lon="${wp.position.longitude.toStringAsFixed(6)}">',
      );
      if (wp.altitude != null) {
        buffer.writeln('    <ele>${wp.altitude!.toStringAsFixed(1)}</ele>');
      }
      if (i < waypointTimes.length)
        buffer.writeln(
            '    <time>${waypointTimes[i].toUtc().toIso8601String()}</time>');
      buffer.writeln('    <name>${_escapeXml(wp.name)}</name>');
      if (wp.note != null && wp.note!.trim().isNotEmpty) {
        buffer.writeln('    <desc>${_escapeXml(wp.note!.trim())}</desc>');
      }
      buffer.writeln('  </wpt>');
    }

    buffer
      ..writeln('  <trk>')
      ..writeln('    <name>${_escapeXml(name)}</name>');

    for (final segment in segments) {
      if (segment.isEmpty) continue;
      buffer.writeln('    <trkseg>');
      for (final point in segment) {
        buffer.write(
          '      <trkpt lat="${point.position.latitude.toStringAsFixed(6)}" '
          'lon="${point.position.longitude.toStringAsFixed(6)}">',
        );
        if (point.elevationMeters != null) {
          buffer
              .write('<ele>${point.elevationMeters!.toStringAsFixed(1)}</ele>');
        }
        if (point.recordedAt != null) {
          buffer.write(
            '<time>${point.recordedAt!.toUtc().toIso8601String()}</time>',
          );
        }
        buffer.writeln('</trkpt>');
      }
      buffer.writeln('    </trkseg>');
    }

    buffer
      ..writeln('  </trk>')
      ..writeln('</gpx>');
    return buffer.toString();
  }

  static String _escapeXml(String input) => input
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  /// Parses a GPX document, preferring tracks, then routes, then waypoints.
  // ignore: sort_constructors_first
  factory GpxRoute.parse(
    String source, {
    String fallbackName = 'GPX route',
  }) {
    if (source.trim().isEmpty) {
      throw const FormatException('The GPX file is empty.');
    }

    late final XmlDocument document;
    try {
      document = XmlDocument.parse(source);
    } on XmlParserException catch (error) {
      throw FormatException('Malformed GPX XML: $error');
    }
    final elements = document.descendants.whereType<XmlElement>().toList();
    if (document.rootElement.name.local != 'gpx') {
      throw const FormatException('The selected file is not a GPX document.');
    }

    List<GpxRoutePoint> readPoints(String elementName) {
      final result = <GpxRoutePoint>[];
      XmlElement? parent;
      var segment = 0;
      for (final element in elements) {
        if (element.name.local != elementName) continue;
        if (parent != null && !identical(parent, element.parentElement))
          segment++;
        parent = element.parentElement;
        final point = _readPoint(element, segment);
        if (point != null) result.add(point);
      }
      return result;
    }

    var points = readPoints('trkpt');
    if (points.length < 2) points = readPoints('rtept');
    if (points.length < 2) points = readPoints('wpt');
    if (points.isEmpty) {
      throw const FormatException('No valid GPS points were found in the GPX.');
    }

    XmlElement? nameElement;
    for (final element in elements) {
      if (element.name.local != 'name') continue;
      final parent = element.parentElement;
      if (parent != null &&
          const {'metadata', 'trk', 'rte'}.contains(parent.name.local)) {
        nameElement = element;
        break;
      }
    }
    final name = nameElement?.innerText.trim();

    return GpxRoute(
      name: name == null || name.isEmpty ? fallbackName : name,
      points: List.unmodifiable(points),
    );
  }

  /// Decodes GPX XML bytes using their byte-order mark or XML declaration.
  static String decodeBytes(List<int> bytes) {
    if (bytes.isEmpty) {
      throw const FormatException('The selected GPX file is empty.');
    }

    var start = 0;
    String decoded;
    if (_startsWith(bytes, const [0xEF, 0xBB, 0xBF])) {
      start = 3;
      decoded = utf8.decode(bytes.sublist(start));
    } else if (_startsWith(bytes, const [0xFF, 0xFE])) {
      decoded = _decodeUtf16(bytes, littleEndian: true, start: 2);
    } else if (_startsWith(bytes, const [0xFE, 0xFF])) {
      decoded = _decodeUtf16(bytes, littleEndian: false, start: 2);
    } else if (_startsWith(bytes, const [0x00, 0x3C, 0x00, 0x3F])) {
      decoded = _decodeUtf16(bytes, littleEndian: false, start: 0);
    } else if (_startsWith(bytes, const [0x3C, 0x00, 0x3F, 0x00])) {
      decoded = _decodeUtf16(bytes, littleEndian: true, start: 0);
    } else {
      final declaration = latin1.decode(bytes.take(256).toList());
      final encoding = RegExp(
        r'''encoding\s*=\s*["']([^"']+)["']''',
        caseSensitive: false,
      ).firstMatch(declaration)?.group(1)?.toLowerCase();

      if (encoding == 'iso-8859-1' || encoding == 'latin1') {
        decoded = latin1.decode(bytes);
      } else if (encoding == null ||
          encoding == 'utf-8' ||
          encoding == 'utf8') {
        decoded = utf8.decode(bytes);
      } else if (encoding == 'us-ascii' || encoding == 'ascii') {
        decoded = ascii.decode(bytes);
      } else {
        throw FormatException('Unsupported GPX text encoding: $encoding.');
      }
    }

    // An XML declaration may include a UTF-8 BOM in a String passed to the
    // parser, so remove the decoded marker when present.
    if (decoded.isNotEmpty && decoded.codeUnitAt(0) == 0xFEFF) {
      decoded = decoded.substring(1);
    }
    return decoded;
  }

  static bool _startsWith(List<int> bytes, List<int> prefix) {
    if (bytes.length < prefix.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[i] != prefix[i]) return false;
    }
    return true;
  }

  static String _decodeUtf16(
    List<int> bytes, {
    required bool littleEndian,
    required int start,
  }) {
    if ((bytes.length - start).isOdd) {
      throw const FormatException(
        'The GPX file has an incomplete UTF-16 byte.',
      );
    }
    final codeUnits = <int>[];
    for (var i = start; i < bytes.length; i += 2) {
      codeUnits.add(
        littleEndian
            ? bytes[i] | (bytes[i + 1] << 8)
            : (bytes[i] << 8) | bytes[i + 1],
      );
    }
    return String.fromCharCodes(codeUnits);
  }

  static GpxRoutePoint? _readPoint(XmlElement element, int segmentIndex) {
    final latitude = double.tryParse(element.getAttribute('lat') ?? '');
    final longitude = double.tryParse(element.getAttribute('lon') ?? '');
    if (latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return null;
    }

    XmlElement? elevationElement;
    for (final child in element.children.whereType<XmlElement>()) {
      if (child.name.local == 'ele') {
        elevationElement = child;
        break;
      }
    }
    final elevation = double.tryParse(elevationElement?.innerText.trim() ?? '');

    return GpxRoutePoint(
      position: LatLng(latitude, longitude),
      segmentIndex: segmentIndex,
      recordedAt: DateTime.tryParse(element.childElements
              .where((e) => e.name.local == 'time')
              .firstOrNull
              ?.innerText
              .trim() ??
          ''),
      elevationMeters: elevation?.isFinite ?? false ? elevation : null,
    );
  }
}

/// One geographic point from a GPX route or track.
class GpxRoutePoint {
  /// Creates a point with an optional elevation in meters.
  const GpxRoutePoint({
    required this.position,
    this.elevationMeters,
    this.recordedAt,
    this.segmentIndex = 0,
  });

  /// Geographic coordinate for this GPX point.
  final LatLng position;

  /// Elevation in meters, when the GPX point contains a valid value.
  final double? elevationMeters;

  /// Optional timestamp when exporting recorded GPS tracks.
  final DateTime? recordedAt;
  final int segmentIndex;
}
