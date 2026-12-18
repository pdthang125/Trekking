import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Render a Terrarium elevation tile once on download. RGB encodes meters
/// as (red * 256 + green + blue / 256) - 32768, not display colors.
Future<Uint8List> terrainPng(Uint8List data, int zoom, int tileY) async {
  final codec = await ui.instantiateImageCodec(data);
  final ui.Image source;
  try {
    source = (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
  final heights = Float32List(256 * 256);
  try {
    if (source.width != 256 || source.height != 256)
      throw const FormatException('Kích thước tile không hợp lệ');
    final rgba = (await source.toByteData())!.buffer.asUint8List();
    for (var i = 0; i < heights.length; i++) {
      final k = i * 4;
      heights[i] = rgba[k] * 256 + rgba[k + 1] + rgba[k + 2] / 256 - 32768;
    }
  } finally {
    source.dispose();
  }

  // Hillshade from the northwest. Scale gradients by the ground resolution.
  final n = math.pi * (1 - 2 * (tileY + 0.5) / (1 << zoom));
  final meters = 156543.03 / (1 << zoom) * 2 / (math.exp(n) + math.exp(-n));
  final contour = zoom >= 13 ? 50 : 200;
  final pixels = Uint8List(heights.length * 4);
  for (var i = 0; i < heights.length; i++) {
    final h = heights[i];
    final west = i % 256 == 0 ? h : heights[i - 1];
    final north = i < 256 ? h : heights[i - 256];
    final dx = ((i % 256 == 255 ? h : heights[i + 1]) - west) / (2 * meters);
    final dy = ((i >= 65280 ? h : heights[i + 256]) - north) / (2 * meters);
    final light = (0.8 + 0.55 * (dx + dy)) / math.sqrt(1 + dx * dx + dy * dy);
    final line = h >= contour &&
        ((h / contour).floor() != (west / contour).floor() ||
            (h / contour).floor() != (north / contour).floor());
    final shade = ((light - 0.8) * 105).clamp(-88, 38) - (line ? 38 : 0);
    final level = (h / 1500).clamp(0.0, 1.0);
    final k = i * 4;
    pixels[k] = h <= 0 ? 123 : (158 + 66 * level + shade).round().clamp(0, 255);
    pixels[k + 1] =
        h <= 0 ? 193 : (195 - 17 * level + shade).round().clamp(0, 255);
    pixels[k + 2] =
        h <= 0 ? 224 : (148 - 26 * level + shade).round().clamp(0, 255);
    pixels[k + 3] = 255;
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
  final descriptor = ui.ImageDescriptor.raw(buffer,
      width: 256, height: 256, pixelFormat: ui.PixelFormat.rgba8888);
  final encoded = await descriptor.instantiateCodec();
  try {
    final image = (await encoded.getNextFrame()).image;
    try {
      return (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    encoded.dispose();
    descriptor.dispose();
    buffer.dispose();
  }
}
