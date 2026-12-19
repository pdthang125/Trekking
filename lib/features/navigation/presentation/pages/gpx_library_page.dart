import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/gpx_library.dart';
import '../../data/track_recorder.dart';
import '../../domain/trail_catalog.dart';

class GpxLibraryPage extends StatefulWidget {
  const GpxLibraryPage({super.key, this.importOnOpen = false});
  final bool importOnOpen;
  @override
  State<GpxLibraryPage> createState() => _LibraryState();
}

class _LibraryState extends State<GpxLibraryPage> {
  final library = sl<GpxLibrary>();
  final recorder = sl<TrackRecorder>();
  List<SavedRoute>? entries;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    _reload().then((_) {
      if (mounted && widget.importOnOpen && error == null) _import();
    });
  }

  Future<void> _reload() async {
    try {
      final rows = await library.list();
      if (mounted)
        setState(() {
          entries = rows;
          error = null;
        });
    } catch (_) {
      if (mounted) setState(() => error = 'Không đọc được thư viện trên máy.');
    }
  }

  void _message(String text) {
    if (mounted)
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _run(Future<void> Function() work) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await work();
    } catch (_) {
      _message('Không cập nhật được thư viện GPX. Hãy kiểm tra bộ nhớ máy.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _open({String? id, TrekkingTrail? trail}) => _run(() async {
        if (recorder.active) {
          final ok = await showDialog<bool>(
              context: context,
              builder: (d) => AlertDialog(
                      title: const Text('Đổi tuyến đang theo dõi?'),
                      content: const Text(
                          'Chuyến hiện tại vẫn được giữ. Tiến độ và cảnh báo lệch tuyến sẽ theo tuyến vừa chọn.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(d),
                            child: const Text('Hủy')),
                        FilledButton(
                            onPressed: () => Navigator.pop(d, true),
                            child: const Text('Đổi tuyến'))
                      ]));
          if (ok != true || !mounted) return;
        }
        final key = id ?? await library.save(await trail!.loadGpxRoute());
        final route = await library.select(key);
        recorder.setRoute(route);
        if (mounted) context.pop(true);
      });

  Future<void> _edit(SavedRoute row, bool remove) async {
    var name = row.name;
    final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
                title:
                    Text(remove ? 'Xóa tuyến khỏi thư viện?' : 'Đổi tên tuyến'),
                content: remove
                    ? Text(
                        '“$name”${row.selected ? " sẽ được bỏ khỏi bản đồ." : "."} Các chuyến đã ghi và tệp gốc vẫn được giữ.')
                    : TextFormField(
                        initialValue: name,
                        maxLength: 100,
                        autofocus: true,
                        onChanged: (v) => name = v.trim()),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(d),
                      child: const Text('Hủy')),
                  FilledButton(
                      onPressed: () => Navigator.pop(d, true),
                      child: Text(remove ? 'Xóa' : 'Lưu'))
                ]));
    if (!mounted || ok != true) return;
    if (!remove && name.isEmpty) {
      _message('Tên tuyến không được để trống.');
      return;
    }
    await _run(() async {
      if (remove) {
        await library.delete(row.id);
        if (row.selected) recorder.setRoute(null);
      } else {
        await library.rename(row.id, name);
        final route = recorder.route;
        if (row.selected && route != null) recorder.renameRoute(name);
      }
      await _reload();
    });
  }

  static const _maxSize = 16 * 1024 * 1024;
  Future<List<int>> _read(PlatformFile file) async {
    if (!file.name.toLowerCase().endsWith('.gpx'))
      throw const FormatException('Cần tệp .gpx');
    if (file.size > _maxSize) throw const FormatException('Vượt 16 MB');
    final bytes = file.bytes;
    if (bytes != null && bytes.length <= _maxSize) return bytes;
    final stream = file.readStream ??
        (file.path == null ? null : File(file.path!).openRead());
    if (stream == null) throw const FileSystemException();
    final builder = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      if (builder.length + chunk.length > _maxSize)
        throw const FormatException('Vượt 16 MB');
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  Future<void> _import() => _run(() async {
        FilePickerResult? pick;
        try {
          // Some Android providers don't register a MIME type for GPX.
          pick = await FilePicker.platform.pickFiles(
              type: FileType.any, allowMultiple: true, withReadStream: true);
        } catch (_) {
          _message('Không mở được trình chọn tệp.');
          return;
        }
        if (!mounted || pick == null || pick.files.isEmpty) return;
        final failures = <String>[];
        final ids = <String>{};
        for (final file in pick.files) {
          if (!mounted) return;
          try {
            final bytes = await _read(file);
            ids.add(await library.importFile(bytes, file.name));
          } on FormatException {
            failures.add(
                '${file.name} • ${file.size > _maxSize ? "Vượt 16 MB" : "Cần GPX hợp lệ và ít nhất 2 điểm cùng đoạn"}');
          } catch (_) {
            failures.add('${file.name} • Không đọc hoặc lưu được tệp');
          }
        }
        await _reload();
        if (!mounted) return;
        if (failures.isNotEmpty) {
          await showDialog<void>(
              context: context,
              builder: (d) => AlertDialog(
                      title: Text('Đã nhận ${ids.length} tuyến'),
                      content: SingleChildScrollView(
                          child: Text(failures.join('\n'))),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(d),
                            child: const Text('Đóng'))
                      ]));
        } else {
          _message(
              'Đã nhận ${ids.length} tuyến • Chọn một tuyến để mở bản đồ.');
        }
      });

  @override
  Widget build(BuildContext context) {
    final rows = entries ?? const <SavedRoute>[];
    return Scaffold(
        appBar: AppBar(title: const Text('Thư viện GPX')),
        body: SafeArea(
            child: Column(children: [
          if (busy || entries == null && error == null)
            const LinearProgressIndicator(),
          if (error != null)
            ListTile(
                title: Text(error!),
                trailing: TextButton(
                    onPressed: _reload, child: const Text('Thử lại'))),
          Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: [
            FilledButton.icon(
                onPressed: busy ? null : _import,
                icon: const Icon(Icons.file_open),
                label: const Text('Nhập GPX từ máy')),
            const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                    'Chọn một hoặc nhiều tệp .gpx, tối đa 16 MB mỗi tệp. Tuyến lưu trên máy và dùng được khi mất mạng.')),
            Text('Đã lưu (${rows.length})',
                style: Theme.of(context).textTheme.titleMedium),
            if (rows.isEmpty && entries != null)
              const ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Chưa có tuyến đã lưu.'),
                  subtitle: Text(
                      'Bạn có thể bắt đầu với một tuyến có sẵn bên dưới.')),
            for (final row in rows)
              Card(
                  child: ListTile(
                      leading: Icon(
                          row.selected ? Icons.check_circle : Icons.route,
                          color: row.selected ? AppTheme.safeColor : null),
                      title: Text(row.name,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                          '${row.selected ? "Đang chọn • " : ""}${row.km.toStringAsFixed(2)} km • ${row.count} điểm'),
                      onTap: busy ? null : () => _open(id: row.id),
                      trailing: PopupMenuButton<String>(
                          enabled: !busy,
                          onSelected: (v) => _edit(row, v == 'delete'),
                          itemBuilder: (_) => const [
                                PopupMenuItem(
                                    value: 'rename', child: Text('Đổi tên')),
                                PopupMenuItem(
                                    value: 'delete', child: Text('Xóa tuyến'))
                              ]))),
            const SizedBox(height: 20),
            Text('Tuyến có sẵn',
                style: Theme.of(context).textTheme.titleMedium),
            for (final t in TrailCatalog.daNangCentralTrails)
              ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.terrain),
                  title: Text(t.name),
                  subtitle: Text(
                      '${t.region} • ${t.distanceKm.toStringAsFixed(2)} km'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: busy ? null : () => _open(trail: t))
          ]))
        ])));
  }
}
