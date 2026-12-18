import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/datasources/offline_tile_store.dart';
import '../../domain/trail_catalog.dart';

/// Màn hình Quản lý Bản đồ Ngoại tuyến (Offline Map Manager)
/// Cho phép tải trước gạch bản đồ OpenStreetMap về bộ nhớ điện thoại để đi rừng không cần mạng
class OfflineMapManagerPage extends StatefulWidget {
  const OfflineMapManagerPage({super.key});

  @override
  State<OfflineMapManagerPage> createState() => _OfflineMapManagerPageState();
}

class _OfflineMapManagerPageState extends State<OfflineMapManagerPage> {
  double _usedStorageMb = 0.0;
  final double _maxStorageMb = 500.0;
  final _tileStore = OfflineTileStore();

  // Danh sách các gói bản đồ dã ngoại trọng điểm
  final List<Map<String, dynamic>> _mapPacks = [
    {
      'id': 'da_nang',
      'title': 'Bán đảo Sơn Trà & Đỉnh Bàn Cờ',
      'location': 'Đà Nẵng',
      'isDownloaded': false,
      'zoomRange': 'Zoom 10–15',
    },
    {
      'id': 'ba_na',
      'title': 'Rừng nguyên sinh Bà Nà - Núi Chúa',
      'location': 'Đà Nẵng',
      'isDownloaded': false,
      'zoomRange': 'Zoom 10–15',
    },
    {
      'id': 'hai_van',
      'title': 'Đèo Hải Vân & Vườn QG Bạch Mã',
      'location': 'Đà Nẵng - Huế',
      'isDownloaded': false,
      'zoomRange': 'Zoom 10–15',
    },
  ];

  String? _downloadingId;
  String? _activePackId;
  CancelToken? _downloadCancelToken;
  double _downloadProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _refreshStorage();
  }

  Future<void> _refreshStorage() async {
    final bytes = await _tileStore.totalSizeBytes();
    for (final pack in _mapPacks) {
      final packId = pack['id'] as String;
      pack['isDownloaded'] = await _tileStore.isPackAvailable(packId);
      pack['sizeMb'] = (await _tileStore.packSizeBytes(packId)) / (1024 * 1024);
    }
    final prefs = await SharedPreferences.getInstance();
    var activeId = prefs.getString('active_offline_map_pack');
    final installed = OfflineTileStore.packs
        .where((pack) => _mapPacks.any((entry) =>
            entry['id'] == pack.id && entry['isDownloaded'] == true))
        .toList();
    if (!installed.any((pack) => pack.id == activeId)) {
      activeId = installed.isEmpty ? null : installed.first.id;
      if (activeId == null) {
        await prefs.remove('active_offline_map_pack');
      } else {
        await prefs.setString('active_offline_map_pack', activeId);
      }
    }
    if (!mounted) return;
    setState(() {
      _usedStorageMb = bytes / (1024 * 1024);
      _activePackId = activeId;
    });
  }

  @override
  void dispose() {
    _downloadCancelToken?.cancel('Page closed');
    _tileStore.dispose();
    super.dispose();
  }

  Future<void> _startDownload(String id) async {
    final pack = OfflineTileStore.packs.firstWhere((item) => item.id == id);
    final count = pack.tileCount;
    if (count > 2500) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gói vượt giới hạn 2.500 tile cho bản demo.')),
      );
      return;
    }
    final token = CancelToken();
    setState(() {
      _downloadingId = id;
      _downloadProgress = 0;
      _downloadCancelToken = token;
    });
    try {
      await _tileStore.downloadPack(
        pack,
        cancelToken: token,
        onProgress: (completed, total) {
          if (!mounted) return;
          setState(() => _downloadProgress = total == 0 ? 0 : completed / total);
        },
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('active_offline_map_pack', id);
      _activePackId = id;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã lưu ${pack.name} để dùng offline.')),
      );
    } on DioException catch (error) {
      if (!CancelToken.isCancel(error) && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không tải được tile từ tile server: ${error.message}')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi tải bản đồ: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _downloadingId = null;
          _downloadCancelToken = null;
        });
        await _refreshStorage();
      }
    }
  }

  Future<void> _deletePack(String id) async {
    await _tileStore.deletePack(id);
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('active_offline_map_pack') == id) {
      await prefs.remove('active_offline_map_pack');
    }
    await _refreshStorage();
  }

  Future<void> _selectPack(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_offline_map_pack', id);
    if (mounted) setState(() => _activePackId = id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1320),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        title: const Text(
          'BẢN ĐỒ NGOẠI TUYẾN',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Bảng hiển thị dung lượng bộ nhớ đệm ─────────────
            _buildStorageCard(),
            const SizedBox(height: 24),

            // ── Tiêu đề danh sách ────────────────────────────────
            const Row(
              children: [
                Icon(Icons.terrain_rounded, color: AppTheme.safeColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  'CÁC KHU VỰC TREKKING ĐỀ XUẤT',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white70, letterSpacing: 0.5),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ── Danh sách gói bản đồ ─────────────────────────────
            ..._mapPacks.map((pack) => _buildMapPackCard(pack)).toList(),
            const SizedBox(height: 20),

            // ── Nút tải vùng toạ độ tuỳ chỉnh ────────────────────
            OutlinedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Chức năng quét vùng Bounding Box trên bản đồ đang sẵn sàng!')),
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white24),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.crop_free_rounded),
              label: const Text('Khoanh vùng toạ độ tuỳ chọn trên bản đồ để tải về'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStorageCard() {
    final percent = _usedStorageMb / _maxStorageMb;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2232),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.sd_storage_rounded, color: AppTheme.safeColor, size: 22),
              const SizedBox(width: 8),
              const Text(
                'BỘ NHỚ ĐỆM BẢN ĐỒ NGOẠI TUYẾN',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white70),
              ),
              const Spacer(),
              Text(
                '${_usedStorageMb.toStringAsFixed(0)} / ${_maxStorageMb.toStringAsFixed(0)} MB',
                style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 8,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(
                percent > 0.8 ? AppTheme.dangerColor : AppTheme.safeColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tile được tải từ OpenStreetMap (zoom 10–15) kèm tuyến GPX & điểm mốc để xem bản đồ và dẫn đường khi mất mạng.',
            style: TextStyle(color: Color(0xFFB0BAC9), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildMapPackCard(Map<String, dynamic> pack) {
    final isDownloaded = pack['isDownloaded'] as bool;
    final isDownloading = _downloadingId == pack['id'];
    final definition = OfflineTileStore.packs
        .firstWhere((item) => item.id == pack['id']);
    final associatedTrails = TrailCatalog.daNangCentralTrails
        .where((trail) => trail.offlinePackId == pack['id'])
        .toList();
    final sizeMb = pack['sizeMb'] as double? ?? 0;
    final packDetails = isDownloaded
        ? '${pack['location']} · ${pack['zoomRange']} · ${sizeMb.toStringAsFixed(1)} MB'
        : '${pack['location']} · ${pack['zoomRange']} · ${definition.tileCount} tile';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2232),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDownloaded ? AppTheme.safeColor.withAlpha(80) : Colors.white10,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDownloaded ? AppTheme.safeColor.withAlpha(30) : Colors.white10,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.map_rounded,
                  color: isDownloaded ? AppTheme.safeColor : Colors.white60,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pack['title'] as String,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      packDetails,
                      style: const TextStyle(fontSize: 12, color: Color(0xFFB0BAC9)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (associatedTrails.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bao gồm ${associatedTrails.length} tuyến GPX & điểm mốc:',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final trail in associatedTrails)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.route_rounded,
                            size: 13,
                            color: AppTheme.safeColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${trail.name} (${trail.distanceKm.toStringAsFixed(1)} km · ${trail.lastUpdated})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (isDownloading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: _downloadProgress,
                minHeight: 6,
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.safeColor),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Đang tải tile từ server: ${(_downloadProgress * 100).toInt()}% '
              '(${(_downloadProgress * definition.tileCount).floor()}/${definition.tileCount})',
              style: const TextStyle(color: AppTheme.safeColor, fontSize: 12, fontWeight: FontWeight.w600),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _downloadCancelToken?.cancel('Cancelled by user'),
                icon: const Icon(Icons.close_rounded, size: 16),
                label: const Text('Hủy tải'),
                style: TextButton.styleFrom(foregroundColor: Colors.white70),
              ),
            ),
          ] else ...[
            Row(
              children: [
                if (isDownloaded) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.safeColor.withAlpha(30),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle_rounded, color: AppTheme.safeColor, size: 14),
                        const SizedBox(width: 4),
                        Text('Đã sẵn sàng Offline', style: TextStyle(color: AppTheme.safeColor, fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _activePackId == pack['id']
                        ? null
                        : () => _selectPack(pack['id'] as String),
                    icon: Icon(
                      _activePackId == pack['id']
                          ? Icons.check_circle_rounded
                          : Icons.map_outlined,
                      size: 15,
                    ),
                    label: Text(
                      _activePackId == pack['id'] ? 'Đang dùng' : 'Chọn gói này',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.safeColor,
                      side: BorderSide(
                        color: AppTheme.safeColor.withAlpha(120),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54, size: 20),
                    tooltip: 'Xoá khỏi bộ nhớ',
                    onPressed: () => _deletePack(pack['id'] as String),
                  ),
                ] else ...[
                  const Spacer(),
                    ElevatedButton.icon(
                      onPressed: _downloadingId == null
                          ? () => _startDownload(pack['id'] as String)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2B354B),
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: Text(
                      'Tải tile (${definition.tileCount})',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
