import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/navigation_entities.dart';

/// Hộp thoại Tạo Điểm Mốc (Waypoint) trên bản đồ ngoại tuyến
/// Hỗ trợ: chọn loại (category), ghi chú, và thêm ảnh kỷ niệm (tuỳ chọn)
class WaypointDialog extends StatefulWidget {
  final GpsPoint currentPosition;
  final Future<void> Function(WaypointEntity waypoint)? onSave;

  const WaypointDialog({
    super.key,
    required this.currentPosition,
    this.onSave,
  });

  @override
  State<WaypointDialog> createState() => _WaypointDialogState();
}

class _WaypointDialogState extends State<WaypointDialog> {
  final _nameController = TextEditingController();
  final _noteController = TextEditingController();

  String _selectedCategory = 'general';
  XFile? _pickedPhoto;

  bool _isSavingPhoto = false;

  final List<({String id, String label, IconData icon, Color color})>
      _categories = [
    (
      id: 'water',
      label: 'Nguồn nước',
      icon: Icons.water_drop_rounded,
      color: Colors.blueAccent
    ),
    (
      id: 'camp',
      label: 'Cắm trại',
      icon: Icons.cabin_rounded,
      color: AppTheme.safeColor
    ),
    (
      id: 'danger',
      label: 'Nguy hiểm',
      icon: Icons.warning_rounded,
      color: AppTheme.dangerColor
    ),
    (
      id: 'viewpoint',
      label: 'Ngắm cảnh',
      icon: Icons.photo_camera_rounded,
      color: Colors.purpleAccent
    ),
    (
      id: 'shelter',
      label: 'Trú ẩn',
      icon: Icons.roofing_rounded,
      color: Colors.orangeAccent
    ),
    (
      id: 'summit',
      label: 'Đỉnh núi',
      icon: Icons.landscape_rounded,
      color: Colors.tealAccent
    ),
    (
      id: 'memory',
      label: 'Kỷ niệm',
      icon: Icons.photo_rounded,
      color: Colors.pinkAccent
    ),
    (
      id: 'general',
      label: 'Khác',
      icon: Icons.location_on_rounded,
      color: Colors.amberAccent
    ),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() => _isSavingPhoto = true);
    try {
      final file = await ImagePicker()
          .pickImage(source: source, imageQuality: 85, maxWidth: 1920);
      if (mounted && file != null) setState(() => _pickedPhoto = file);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(source == ImageSource.camera
              ? 'Không mở được máy ảnh. Kiểm tra quyền camera.'
              : 'Không mở được thư viện ảnh.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _isSavingPhoto = false);
    }
  }

  void _removePhoto() => setState(() => _pickedPhoto = null);

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tên điểm mốc!')),
      );
      return;
    }

    final newWaypoint = WaypointEntity(
      id: const Uuid().v4(),
      tripId: 'active_trip',
      name: name,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      position: widget.currentPosition,
      synced: false,
      category: _selectedCategory,
      photoPath: _pickedPhoto?.path,
    );

    setState(() => _isSavingPhoto = true);
    try {
      await widget.onSave?.call(newWaypoint);
      if (mounted) Navigator.of(context).pop(newWaypoint);
    } catch (_) {
      if (mounted) setState(() => _isSavingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1B2232),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Tiêu đề ──────────────────────────────────────
            Row(
              children: [
                const Icon(Icons.add_location_alt_rounded,
                    color: AppTheme.safeColor, size: 26),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'TẠO ĐIỂM MỐC (WAYPOINT)',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white60),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(color: Colors.white12),
            const SizedBox(height: 10),

            // ── Toạ độ GPS ───────────────────────────────────
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.gps_fixed_rounded,
                      color: AppTheme.safeColor, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${widget.currentPosition.latitude.toStringAsFixed(5)}, ${widget.currentPosition.longitude.toStringAsFixed(5)}'
                      '${widget.currentPosition.altitude != null ? ' (${widget.currentPosition.altitude!.toStringAsFixed(0)}m)' : ''}',
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontFamily: 'monospace'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ── Tên điểm mốc ─────────────────────────────────
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Tên điểm mốc *',
                labelStyle: const TextStyle(color: Colors.white60),
                hintText: 'VD: Nguồn nước suối, Bãi hạ trại...',
                hintStyle: const TextStyle(color: Colors.white30),
                filled: true,
                fillColor: Colors.white.withAlpha(10),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: AppTheme.safeColor, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // ── Danh mục ────────────────────────────────────
            const Text('Loại điểm mốc',
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _categories.map((cat) {
                final isSelected = _selectedCategory == cat.id;
                return ChoiceChip(
                  avatar: Icon(cat.icon,
                      size: 15, color: isSelected ? Colors.black : cat.color),
                  label: Text(cat.label),
                  selected: isSelected,
                  selectedColor: cat.color,
                  backgroundColor: Colors.white10,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.black : Colors.white,
                    fontWeight:
                        isSelected ? FontWeight.w800 : FontWeight.normal,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _selectedCategory = cat.id),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // ── Ảnh kỷ niệm ──────────────────────────────────
            const Text('Ảnh kỷ niệm (tuỳ chọn)',
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (_pickedPhoto != null) ...[
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(_pickedPhoto!.path),
                        height: 150, width: double.infinity, fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                      onTap: _removePhoto,
                      child: Container(
                        decoration: const BoxDecoration(
                            color: Colors.black54, shape: BoxShape.circle),
                        padding: const EdgeInsets.all(4),
                        child: const Icon(Icons.close_rounded,
                            color: Colors.white, size: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ] else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSavingPhoto
                          ? null
                          : () => _pickPhoto(ImageSource.camera),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.pinkAccent,
                        side: const BorderSide(color: Colors.pinkAccent),
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: _isSavingPhoto
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  color: Colors.pinkAccent, strokeWidth: 2))
                          : const Icon(Icons.camera_alt_rounded, size: 18),
                      label: Text(_isSavingPhoto ? 'Đang mở...' : 'Chụp ảnh'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSavingPhoto
                          ? null
                          : () => _pickPhoto(ImageSource.gallery),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.lightBlueAccent,
                        side: const BorderSide(color: Colors.lightBlueAccent),
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.photo_library_rounded, size: 18),
                      label: const Text('Thư viện'),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 14),

            // ── Ghi chú ──────────────────────────────────────
            TextField(
              controller: _noteController,
              maxLines: 2,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Ghi chú (tuỳ chọn)',
                labelStyle: const TextStyle(color: Colors.white60),
                hintText: 'VD: Nước chảy quanh năm, cần lọc trước khi uống...',
                hintStyle: const TextStyle(color: Colors.white30),
                filled: true,
                fillColor: Colors.white.withAlpha(10),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),

            // ── Nút Lưu ──────────────────────────────────────
            ElevatedButton.icon(
              onPressed: _isSavingPhoto ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.safeColor,
                foregroundColor: Colors.black,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text('LƯU ĐIỂM MỐC NGOẠI TUYẾN',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            ),
          ],
        ),
      ),
    );
  }
}
