import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/di/injection_container.dart';
import '../../../navigation/data/demo_session.dart';
import '../../../navigation/data/track_recorder.dart';
import '../../../first_aid/presentation/widgets/cpr_dialog.dart';

class SosPage extends StatefulWidget {
  const SosPage({super.key});
  @override
  State<SosPage> createState() => _SosState();
}

class _SosState extends State<SosPage> {
  final demo = DemoSession.current.value;
  Position? fix;
  Future<bool> Function()? settings;
  String status = 'Đang lấy vị trí…';
  bool loading = false;
  @override
  void initState() {
    super.initState();
    _locate();
  }

  Future<void> _locate() async {
    setState(() {
      loading = true;
      fix = null;
      settings = null;
      status = 'Đang lấy vị trí…';
    });
    try {
      final r = sl<TrackRecorder>();
      if (demo == null && r.reliable && r.fix!.isMocked)
        throw const GpsIssue(
            'Thiết bị đang cấp tọa độ giả lập. Hãy tắt vị trí giả và thử lại.');
      if (demo != null || r.reliable) {
        if (!r.reliable || demo?.lost == true)
          throw const GpsIssue(
              'Chưa có GPS đủ chính xác. Hãy khôi phục tín hiệu.');
        fix = r.fix;
      } else {
        await DeviceGps().authorize();
        final p = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 15)));
        if (p.isMocked)
          throw const GpsIssue(
              'Thiết bị đang cấp tọa độ giả lập. Hãy tắt vị trí giả và thử lại.');
        if (DateTime.now().difference(p.timestamp).inSeconds.abs() > 25 ||
            !p.latitude.isFinite ||
            p.latitude.abs() > 90 ||
            !p.longitude.isFinite ||
            p.longitude.abs() > 180 ||
            !p.accuracy.isFinite ||
            p.accuracy <= 0) throw const GpsIssue('Chưa có vị trí mới hợp lệ.');
        fix = p;
      }
    } on GpsIssue catch (e) {
      status = e.message;
      settings = e.settings;
    } catch (_) {
      status = 'Không lấy được vị trí. Kiểm tra GPS và quyền vị trí.';
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = fix;
    final message = p == null
        ? status
        : '${demo != null ? "[MÔ PHỎNG] " : ""}Tôi cần trợ giúp. Vị trí lúc ${p.timestamp.toLocal().toString().split(".").first}\n${p.latitude.toStringAsFixed(6)}, ${p.longitude.toStringAsFixed(6)} (±${p.accuracy.ceil()} m)';
    return Scaffold(
        appBar: AppBar(title: const Text('SOS • Vị trí của tôi')),
        body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(20), children: [
          const Icon(Icons.sos, size: 76, color: Colors.redAccent),
          Text(demo == null
              ? 'Ứng dụng chưa gửi tin hay gọi cứu hộ. Hãy liên hệ cứu hộ và cung cấp vị trí bên dưới.'
              : 'Chỉ xem trước tình huống giả lập. Không gọi, sao chép hay gửi tin.'),
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(message,
                      style: Theme.of(context).textTheme.titleLarge))),
          if ((p?.accuracy ?? 0) > 50)
            const Text('Sai số lớn • Hãy kiểm tra lại vị trí',
                style: TextStyle(color: Colors.orange)),
          if (p != null && demo == null)
            FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: message));
                  if (context.mounted)
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Đã sao chép. Chưa gửi tin.')));
                },
                icon: const Icon(Icons.copy),
                label: const Text('Sao chép nội dung SOS')),
          if (settings != null)
            OutlinedButton(
                onPressed: settings, child: const Text('Mở cài đặt vị trí')),
          OutlinedButton(
              onPressed: loading ? null : _locate,
              child: const Text('Cập nhật vị trí')),
          ListTile(
              leading: const Icon(Icons.favorite),
              title: const Text('Hướng dẫn CPR'),
              onTap: () => showDialog<void>(
                  context: context, builder: (_) => const CprDialog())),
          ListTile(
              leading: const Icon(Icons.medical_services),
              title: const Text('Mở sổ tay sơ cứu'),
              onTap: () => context.go('/first-aid'))
        ])));
  }
}
