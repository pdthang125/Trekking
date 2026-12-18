import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../data/datasources/offline_tile_store.dart';

class InteractiveTiles extends TileProvider {
  static final _cache = CacheManager(Config('trek_map_view',
      stalePeriod: const Duration(days: 14), maxNrOfCacheObjects: 1500));

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      CachedNetworkImageProvider(getTileUrl(coordinates, options),
          cacheManager: _cache,
          headers: const {
            'User-Agent': 'TrekGuard/1.0 (com.example.trekguard_ai)'
          });
}

class TerrainProvider extends FileTileProvider {
  TerrainProvider(this.tiles);
  final Set<TileAddress> tiles;
  static final _empty = MemoryImage(base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='));
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    if (!tiles.contains((z: coordinates.z, x: coordinates.x, y: coordinates.y)))
      return _empty;
    return super.getImage(coordinates, options);
  }
}

const terrainCredits = '''Mapzen Terrain Tiles · AWS Open Data
Địa hình tô bóng do TrekGuard dựng từ dữ liệu độ cao. Đường đồng mức cách 50 m ở zoom 13–14, 200 m ở zoom 10–12.

SRTM, GMTED2010 và 3DEP của U.S. Geological Survey. ETOPO1 của NOAA.
ArcticDEM từ ảnh DigitalGlobe, Inc., tài trợ NSF 1043681, 1559691, 1542736.
Úc © Commonwealth of Australia (Geoscience Australia) 2017.
Áo © offene Daten Österreichs – DGM Österreich.
Canada · Open Government Licence – Canada.
Châu Âu · EU-DEM, dữ liệu Copernicus do Liên minh châu Âu tài trợ.
Mexico · INEGI, Continental relief 2016.
New Zealand © 2011 Crown copyright, Land Information New Zealand và Chính phủ New Zealand, bảo lưu mọi quyền.
Na Uy © Kartverket.
Anh © Environment Agency, bản quyền và quyền cơ sở dữ liệu 2015, bảo lưu mọi quyền.

https://github.com/tilezen/joerd/blob/master/docs/attribution.md''';
