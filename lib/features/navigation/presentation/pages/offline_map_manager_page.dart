import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/datasources/offline_tile_store.dart';

class OfflineMapManagerPage extends StatefulWidget {
  const OfflineMapManagerPage({super.key, this.suggestions = const []});
  final List<OfflineMapPack> suggestions;
  @override
  State<OfflineMapManagerPage> createState() => _OfflineMapManagerPageState();
}

class _OfflineMapManagerPageState extends State<OfflineMapManagerPage> {
  final _store = OfflineTileStore();
  List<OfflineMapPack> _packs = [];
  final _sizes = <String, int>{};
  final _ready = <String>{};
  final _counts = <String, int>{};
  String? _selected;
  String? _downloading;
  CancelToken? _cancel;
  double _progress = 0;
  int _doneTiles = 0;
  int _totalTiles = 0;
  double? _lastPreload;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _lastPreload = OfflineTileStore.daNangPreloadProgress.value;
    OfflineTileStore.daNangPreloadProgress.addListener(_onPreloadChanged);
    _refresh();
  }

  void _onPreloadChanged() {
    if (!mounted) return;
    final next = OfflineTileStore.daNangPreloadProgress.value;
    final finished = _lastPreload != null && next == null;
    _lastPreload = next;
    if (finished) {
      unawaited(_refresh());
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    OfflineTileStore.daNangPreloadProgress.removeListener(_onPreloadChanged);
    _cancel?.cancel();
    _store.dispose();
    super.dispose();
  }

  void _message(String message) {
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _refresh() async {
    try {
      final list = {
        for (final pack in [...widget.suggestions, ...await _store.allPacks()])
          pack.id: pack
      };
      _ready.clear();
      _sizes.clear();
      _counts.clear();
      for (final id in list.keys) {
        if (!mounted) return;
        _counts[id] = list[id]!.tileCount;
        if (await _store.isPackAvailable(id)) _ready.add(id);
        _sizes[id] = await _store.packSizeBytes(id);
      }
      final prefs = await SharedPreferences.getInstance();
      _selected = prefs.getString('active_offline_map_pack');
      _packs = list.values.toList();
    } catch (e) {
      _message('Không thể kiểm tra bộ nhớ bản đồ. $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _select(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_offline_map_pack', id);
    await prefs.setBool('use_offline_map', true);
    if (mounted) setState(() => _selected = id);
  }

  Future<void> _download(OfflineMapPack pack) async {
    final token = CancelToken();
    setState(() {
      _busy = true;
      _cancel = token;
      _downloading = pack.id;
      _progress = 0;
      _doneTiles = 0;
      _totalTiles = pack.tileCount;
    });
    try {
      if (pack.id == 'da_nang') {
        await OfflineTileStore.cancelDaNangPreload();
      }
      await _store.downloadPack(pack, cancelToken: token,
          onProgress: (done, total) {
        if (mounted) {
          setState(() {
            _doneTiles = done;
            _totalTiles = total;
            _progress = total > 0 ? done / total : 0;
          });
        }
      });
      await _select(pack.id);
      _message('Đã bật bản đồ địa hình · ${pack.name}');
    } on DioException catch (e) {
      if (!token.isCancelled) {
        if (e.type == DioExceptionType.connectionError ||
            e.error is SocketException) {
          _message(
              'Không có kết nối mạng. Kiểm tra Wi-Fi/4G rồi nhấn Tiếp tục.');
        } else if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          _message(
              'Kết nối máy chủ bản đồ bị quá thời gian. Nhấn Tiếp tục để tải phần còn lại.');
        } else {
          _message(
              'Chưa tải đủ bản đồ. Kiểm tra mạng và bộ nhớ rồi nhấn Tiếp tục.');
        }
      }
    } on FileSystemException {
      if (!token.isCancelled) {
        _message(
            'Không thể ghi dữ liệu bản đồ. Kiểm tra dung lượng bộ nhớ máy.');
      }
    } catch (_) {
      if (!token.isCancelled) {
        _message(
            'Chưa tải đủ bản đồ. Kiểm tra mạng và bộ nhớ rồi nhấn Tiếp tục.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _cancel = null;
          _downloading = null;
        });
        await _refresh();
      }
    }
  }

  Future<void> _delete(OfflineMapPack pack) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
                title: const Text('Xóa bản đồ đã tải?'),
                content: Text(
                    'Gói “${pack.name}” sẽ bị xóa khỏi máy. GPX, chuyến đi và ảnh vẫn được giữ.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(d),
                      child: const Text('Hủy')),
                  FilledButton(
                      onPressed: () => Navigator.pop(d, true),
                      child: const Text('Xóa gói'))
                ]));
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _store.deletePack(pack.id);
      if (_selected == pack.id) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('active_offline_map_pack');
        await prefs.setBool('use_offline_map', false);
      }
    } catch (e) {
      _message('Không xóa được gói. $e');
    } finally {
      if (mounted) await _refresh();
    }
  }

  String _size(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).ceil()} KB'
      : '${(bytes / 1048576).toStringAsFixed(1)} MB';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: const Text('Bản đồ ngoại tuyến'),
            leading: IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back))),
        body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Đã dùng ${_size(_sizes.values.fold<int>(0, (a, b) => a + b))}',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
              'Địa hình tô bóng • Zoom 10–14. Gói tải xong tự bật. Có thêm đường và nhãn quanh 3 tuyến mẫu ở Đà Nẵng. GPX và mốc lưu riêng.'),
          const SizedBox(height: 8),
          const Text(
              'Mapzen Terrain Tiles · USGS · NOAA · © OpenStreetMap contributors (ODbL)',
              style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 16),
          if (_busy && _downloading == null) const LinearProgressIndicator(),
          for (final pack in _packs) _card(pack),
        ])),
      );

  Widget _card(OfflineMapPack pack) {
    final id = pack.id;
    final size = _sizes[id] ?? 0;
    final installed = _ready.contains(id);
    final active = installed && id == _selected;
    final loading = id == _downloading;
    final preload = id == 'da_nang' && !installed && _downloading == null
        ? OfflineTileStore.daNangPreloadProgress.value
        : null;
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(pack.name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                    '${_counts[id] ?? 0} tile · ${_size(size)}${installed ? "" : " đã lưu"}'),
                if (loading) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(value: _progress),
                  TextButton(
                      onPressed: () => _cancel?.cancel(),
                      child: Text(
                          'Dừng tải · $_doneTiles/$_totalTiles tile (${(_progress * 100).floor()}%)')),
                ] else if (preload != null) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(value: preload),
                  const SizedBox(height: 4),
                  Text(
                      'Đang tải sẵn Đà Nẵng · ${(preload * 100).floor()}%',
                      style: const TextStyle(color: Colors.white70)),
                ] else
                  Row(children: [
                    Expanded(
                        child: TextButton.icon(
                      onPressed: _busy
                          ? null
                          : () => installed ? _select(id) : _download(pack),
                      icon: Icon(
                          active
                              ? Icons.check_circle
                              : installed
                                  ? Icons.layers
                                  : Icons.download,
                          color: AppTheme.safeColor),
                      label: Text(active
                          ? 'Đã chọn'
                          : installed
                              ? 'Dùng gói này'
                              : size > 0
                                  ? 'Tiếp tục'
                                  : 'Tải xuống'),
                    )),
                    if (size > 0)
                      IconButton(
                          tooltip: 'Xóa gói',
                          onPressed: _busy ? null : () => _delete(pack),
                          icon: const Icon(Icons.delete_outline)),
                  ]),
              ],
            )));
  }
}
