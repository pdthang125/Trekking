import '../../features/navigation/data/demo_session.dart';
import '../../features/navigation/domain/trail_catalog.dart';
import '../../features/navigation/data/track_recorder.dart';
import '../di/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';

/// Splash screen — shown on app start
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    );
    _scaleAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );

    _animController.forward();
    _navigateAfterDelay();
  }

  Future<void> _navigateAfterDelay() async {
    await Future<void>.delayed(const Duration(seconds: 3));
    if (mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1320),
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: ScaleTransition(
            scale: _scaleAnim,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ── Logo Icon ──────────────────────────────────
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.safeColor,
                        AppTheme.safeColor.withAlpha(180),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.safeColor.withAlpha(100),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.terrain_rounded,
                    size: 52,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 24),

                // ── App Name ───────────────────────────────────
                const Text(
                  'TrekGuard AI',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Người đồng hành leo núi thông minh',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14,
                    color: Colors.white.withAlpha(180),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 48),

                // ── Loading indicator ───────────────────────────
                SizedBox(
                  width: 120,
                  child: LinearProgressIndicator(
                    color: AppTheme.safeColor,
                    backgroundColor: Colors.white.withAlpha(30),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Đang tải dữ liệu offline...',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12,
                    color: Colors.white.withAlpha(200),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }
}

class HomeDashboardPage extends StatefulWidget {
  const HomeDashboardPage({super.key});
  @override
  State<HomeDashboardPage> createState() => _Dashboard();
}

class _Dashboard extends State<HomeDashboardPage> {
  bool busy = false;
  @override
  void initState() {
    super.initState();
    if (sl.isRegistered<TrackRecorder>()) _restoreTrip();
  }

  Future<void> _restoreTrip() async {
    try {
      await sl<TrackRecorder>().restorePending();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Chưa đọc được chuyến đang dở. Mở Bản đồ để thử lại.')));
    }
  }

  Future<void> _session({bool exit = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final old = DemoSession.current.value;
      var trail = old?.trail ?? TrailCatalog.daNangCentralTrails.first;
      var speed = old?.speed ?? 5;
      final ok = await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (ctx) => StatefulBuilder(
              builder: (ctx, update) => SafeArea(
                  child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                                exit ? 'Thoát mô phỏng?' : 'Trung tâm mô phỏng',
                                style:
                                    Theme.of(context).textTheme.headlineSmall),
                            const SizedBox(height: 12),
                            Text(old == null
                                ? 'GPS giả lập • Không cần di chuyển. Bạn có thể chụp ảnh và chọn lưu chuyến mô phỏng vào Lộ Trình khi kết thúc.'
                                : 'Dữ liệu tạm chưa lưu của phiên hiện tại sẽ bị xóa (các chuyến bạn đã bấm Lưu vào Lộ Trình vẫn được giữ).'),
                            if (!exit) ...[
                              for (final t in TrailCatalog.daNangCentralTrails)
                                ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(t == trail
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_off),
                                    title: Text(t.name),
                                    selected: t == trail,
                                    onTap: () => update(() => trail = t)),
                              const Text('Tốc độ di chuyển'),
                              Wrap(spacing: 6, children: [
                                for (final v in DemoSession.speeds)
                                  ChoiceChip(
                                      label: Text('$v×'),
                                      selected: speed == v,
                                      onSelected: (_) =>
                                          update(() => speed = v))
                              ]),
                              const Text(
                                  'Trên bản đồ, bấm Bắt đầu rồi mở Điều khiển để tạo tình huống.'),
                            ],
                            const SizedBox(height: 16),
                            FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(exit
                                    ? 'Xóa phiên và thoát'
                                    : old == null
                                        ? 'Mở bản đồ mô phỏng'
                                        : 'Xóa phiên và chạy lại')),
                            TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Hủy'))
                          ])))));
      if (ok != true || !mounted) return;
      await old?.close();
      if (!exit) {
        await DemoSession.start(trail, speed);
        if (mounted) context.go('/navigation?action=prepare');
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = DemoSession.current.value;
    final recorder =
        sl.isRegistered<TrackRecorder>() ? sl<TrackRecorder>() : null;
    final active = recorder?.active == true;
    Widget link(IconData icon, String title, String subtitle, VoidCallback tap,
            {Color? color}) =>
        Card(
            child: ListTile(
                leading: Icon(icon, color: color ?? AppTheme.safeColor),
                title: Text(title),
                subtitle: Text(subtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: tap));
    return Scaffold(
        body: SafeArea(
            child: AbsorbPointer(
                absorbing: busy,
                child: ListView(padding: const EdgeInsets.all(18), children: [
                  Row(children: [
                    const Icon(Icons.terrain,
                        size: 32, color: AppTheme.safeColor),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text('TrekGuard AI',
                            style: Theme.of(context).textTheme.titleLarge)),
                    FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: Colors.red.shade800,
                            foregroundColor: Colors.white),
                        onPressed: () => context.push('/sos'),
                        child: const Text('SOS'))
                  ]),
                  const SizedBox(height: 22),
                  Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: const LinearGradient(
                              colors: [Color(0xff174738), Color(0xff10242c)])),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                                demo?.trail.name ??
                                    (active
                                        ? recorder!.paused
                                            ? 'Chuyến đang tạm dừng'
                                            : 'Đang ghi chuyến đi'
                                        : 'Sẵn sàng lên đường?'),
                                style:
                                    Theme.of(context).textTheme.headlineSmall),
                            const SizedBox(height: 8),
                            Text(demo != null
                                ? 'GPS giả lập • ${demo.speed}×'
                                : active
                                    ? '${recorder!.distanceKm.toStringAsFixed(2)} km • ${recorder.points.length} điểm GPS. Mở bản đồ để ${recorder.paused ? "tiếp tục" : "theo dõi"} hoặc kết thúc.'
                                    : 'Đi tự do hoặc theo tuyến GPX. Kiểm tra GPS, pin và bản đồ trước khi đi.'),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                                onPressed: () => context.go(active
                                    ? '/navigation'
                                    : '/navigation?action=prepare'),
                                icon: const Icon(Icons.explore),
                                label: Text(active
                                    ? 'Trở lại bản đồ'
                                    : 'Bắt đầu chuyến đi'))
                          ])),
                  const SizedBox(height: 16),
                  if (busy) const LinearProgressIndicator(),
                  if (demo == null) ...[
                    link(Icons.route, 'Thư viện GPX',
                        'Nhập, chọn, đổi tên hoặc xóa tuyến', () async {
                      final selected = await context.push<bool>('/gpx');
                      if (context.mounted && selected == true)
                        context.go('/navigation?action=preview');
                    }),
                    link(
                        Icons.download_for_offline,
                        'Bản đồ ngoại tuyến',
                        'Tải vùng trước khi mất mạng',
                        () => context.push('/offline-maps')),
                  ],
                  link(Icons.medical_services_outlined, 'Sơ cứu ngoại tuyến',
                      'Tra cứu ngay trên máy', () => context.go('/first-aid')),
                  link(Icons.history, 'Nhật ký chuyến đi',
                      'Thống kê, ảnh và xuất GPX', () => context.go('/trail')),
                  link(
                      Icons.science_outlined,
                      demo == null ? 'Trung tâm mô phỏng' : 'Đặt lại mô phỏng',
                      '3 tuyến • Tự điều khiển tình huống',
                      () => _session(),
                      color: Colors.orange),
                  if (demo != null)
                    OutlinedButton(
                        onPressed: () => _session(exit: true),
                        child: const Text('Thoát mô phỏng'))
                ]))));
  }
}
