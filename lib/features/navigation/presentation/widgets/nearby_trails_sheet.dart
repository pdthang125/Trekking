import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/trail_catalog.dart';

/// Bottom sheet khám phá các tuyến trekking gần vị trí hiện tại.
class NearbyTrailsSheet extends StatefulWidget {
  const NearbyTrailsSheet({
    super.key,
    required this.userPosition,
    required this.downloadedPackIds,
    required this.onSelectTrail,
    this.fallbackPosition,
  });

  final LatLng? userPosition;
  final LatLng? fallbackPosition;
  final Set<String> downloadedPackIds;
  final ValueChanged<TrekkingTrail> onSelectTrail;

  @override
  State<NearbyTrailsSheet> createState() => _NearbyTrailsSheetState();
}

class _NearbyTrailsSheetState extends State<NearbyTrailsSheet> {
  TrailDifficulty? _selectedDifficulty;
  double? _maxDistanceToTrailheadKm;

  LatLng? get _effectivePosition =>
      widget.userPosition ?? widget.fallbackPosition;
  bool get _usingFallback =>
      widget.userPosition == null && widget.fallbackPosition != null;

  List<({TrekkingTrail trail, double distKm})> get _filteredTrails {
    final pos = _effectivePosition;
    final items = TrailCatalog.daNangCentralTrails.map((trail) {
      return (
        trail: trail,
        distKm:
            pos == null ? double.infinity : trail.distanceFromUserKm(pos)
      );
    }).where((item) {
      if (_selectedDifficulty != null &&
          item.trail.difficulty != _selectedDifficulty) {
        return false;
      }
      if (pos != null &&
          _maxDistanceToTrailheadKm != null &&
          item.distKm > _maxDistanceToTrailheadKm!) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.distKm.compareTo(b.distKm));
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredTrails;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.explore_rounded, color: AppTheme.safeColor),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Tuyến trekking gần tôi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${items.length} tuyến',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (_usingFallback)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 14, color: Colors.amberAccent),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Chưa có GPS · ước tính khoảng cách từ VKU Đà Nẵng',
                        style: TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'Tất cả độ khó',
                    selected: _selectedDifficulty == null,
                    onTap: () => setState(() => _selectedDifficulty = null),
                  ),
                  const SizedBox(width: 8),
                  for (final diff in TrailDifficulty.values) ...[
                    _FilterChip(
                      label: diff.label,
                      selected: _selectedDifficulty == diff,
                      onTap: () => setState(() => _selectedDifficulty = diff),
                    ),
                    const SizedBox(width: 8),
                  ],
                  _FilterChip(
                    label: '≤ 5 km',
                    selected: _maxDistanceToTrailheadKm == 5,
                    onTap: () => setState(
                      () => _maxDistanceToTrailheadKm =
                          _maxDistanceToTrailheadKm == 5 ? null : 5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: '≤ 20 km',
                    selected: _maxDistanceToTrailheadKm == 20,
                    onTap: () => setState(
                      () => _maxDistanceToTrailheadKm =
                          _maxDistanceToTrailheadKm == 20 ? null : 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: '≤ 30 km',
                    selected: _maxDistanceToTrailheadKm == 30,
                    onTap: () => setState(
                      () => _maxDistanceToTrailheadKm =
                          _maxDistanceToTrailheadKm == 30 ? null : 30,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Không có tuyến phù hợp với bộ lọc.',
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => setState(() {
                              _selectedDifficulty = null;
                              _maxDistanceToTrailheadKm = null;
                            }),
                            child: const Text('Xóa bộ lọc'),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, index) {
                        final item = items[index];
                        final trail = item.trail;
                        final isOfflineReady = widget.downloadedPackIds
                            .contains(trail.offlinePackId);
                        return _TrailCard(
                          trail: trail,
                          distanceToStartKm: item.distKm,
                          isEstimatedDistance: _usingFallback,
                          isOfflineReady: isOfflineReady,
                          onTap: () => widget.onSelectTrail(trail),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppTheme.safeColor,
      backgroundColor: const Color(0xFF1B2334),
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white,
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}

class _TrailCard extends StatelessWidget {
  const _TrailCard({
    required this.trail,
    required this.distanceToStartKm,
    required this.isEstimatedDistance,
    required this.isOfflineReady,
    required this.onTap,
  });

  final TrekkingTrail trail;
  final double distanceToStartKm;
  final bool isEstimatedDistance;
  final bool isOfflineReady;
  final VoidCallback onTap;

  Color _difficultyColor(TrailDifficulty difficulty) => switch (difficulty) {
        TrailDifficulty.easy => AppTheme.safeColor,
        TrailDifficulty.moderate => AppTheme.warningColor,
        TrailDifficulty.hard => AppTheme.dangerColor,
      };

  @override
  Widget build(BuildContext context) {
    final diffColor = _difficultyColor(trail.difficulty);
    return Material(
      color: const Color(0xFF1B2334),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trail.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${trail.region} · Điểm vào: ${trail.trailheadName}',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.infoColor.withAlpha(35),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      distanceToStartKm.isInfinite
                          ? 'Chưa có GPS'
                          : isEstimatedDistance
                              ? '~${distanceToStartKm.toStringAsFixed(1)} km'
                              : 'Cách ${distanceToStartKm.toStringAsFixed(1)} km',
                      style: const TextStyle(
                        color: Colors.lightBlueAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _MetaPill(
                    icon: Icons.straighten_rounded,
                    text: '${trail.distanceKm.toStringAsFixed(1)} km',
                  ),
                  _MetaPill(
                    icon: Icons.schedule_rounded,
                    text: '~${trail.estimatedMinutes} phút',
                  ),
                  _MetaPill(
                    icon: Icons.terrain_rounded,
                    text:
                        '+${trail.elevationGainM}m / -${trail.elevationLossM}m',
                  ),
                  _MetaPill(
                    icon: Icons.flag_rounded,
                    text: trail.difficulty.label,
                    color: diffColor,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${trail.surfaceType} — ${trail.terrainNotes}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _StatusBadge(
                    icon: Icons.route_rounded,
                    label: 'Có GPX',
                    color: AppTheme.safeColor,
                  ),
                  const SizedBox(width: 6),
                  _StatusBadge(
                    icon: isOfflineReady
                        ? Icons.offline_pin_rounded
                        : Icons.cloud_download_outlined,
                    label:
                        isOfflineReady ? 'Offline sẵn sàng' : 'Chưa tải tile',
                    color: isOfflineReady
                        ? AppTheme.safeColor
                        : AppTheme.warningColor,
                  ),
                  const Spacer(),
                  Text(
                    'Cập nhật ${trail.lastUpdated}',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.text,
    this.color,
  });

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.white70;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: c),
          const SizedBox(width: 4),
          Text(
            text,
            style:
                TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
