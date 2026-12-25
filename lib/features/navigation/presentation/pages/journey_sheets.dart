part of 'navigation_page.dart';

extension _JourneySheets on _NavigationPageState {
  Future<T?> _panel<T>(Widget Function(BuildContext) body) =>
      showModalBottomSheet<T>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (ctx) => SafeArea(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
                  child: body(ctx))));
  Future<void> _library({bool pick = false}) async {
    if (demo != null) return;
    final old = _gpxRoute;
    final selected = await context.push<bool>(pick ? '/gpx?pick=1' : '/gpx');
    if (!mounted || identical(old, _gpxRoute) && selected != true) return;
    _refreshRoute(selected == true);
  }

  Future<void> _prepareJourney() async {
    if (_recorder.active) {
      if (_recorder.paused) await _toggleTracking();
      return;
    }
    int? battery;
    try {
      battery = await Battery().batteryLevel;
    } catch (_) {}
    if (!mounted) return;
    final route = _gpxRoute;
    final pack = _offlinePack;
    final routeCovered = _routeCovered;
    final choice = await _panel<String>((ctx) => ListenableBuilder(
        listenable: _recorder,
        builder: (ctx, _) {
          final covered = route == null
              ? pack != null &&
                  _position != null &&
                  pack.covers([_currentPosition])
              : pack != null && routeCovered;
          final startMatch = route != null &&
                  _position != null &&
                  (_recorder.coordinates?.length ?? 0) >= 2
              ? OffRouteMonitor.nearest(
                  _currentPosition,
                  _recorder.coordinates!,
                  breaks: route.breaks,
                )
              : null;
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Trước khi khởi hành',
                    style: Theme.of(ctx).textTheme.headlineSmall),
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.route),
                    title: Text(route?.name ?? 'Đi tự do'),
                    subtitle: Text(route == null
                        ? 'Ghi track không cần GPX'
                        : '${_recorder.routeKm.toStringAsFixed(2)} km • Có cảnh báo lệch tuyến')),
                if (startMatch != null && startMatch.meters > 100 && demo == null)
                  Card(
                    color: Colors.amber.withAlpha(28),
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.warning_amber_rounded,
                          color: Colors.amberAccent),
                      title: Text(
                        'Bạn đang cách tuyến ${(startMatch.meters / 1000).toStringAsFixed(1)} km',
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: const Text(
                        'Bắt đầu từ xa sẽ hiển thị trạng thái Chưa vào tuyến. Dùng Trung tâm mô phỏng để chạy thử ngay.',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: TextButton(
                        onPressed: () => Navigator.pop(ctx, 'demo'),
                        child: const Text('Mở mô phỏng'),
                      ),
                    ),
                  ),
                if (demo == null)
                  Wrap(spacing: 8, children: [
                    if (route != null)
                      OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, 'free'),
                          child: const Text('Đi tự do')),
                    OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, 'library'),
                        child: const Text('Chọn tuyến GPX'))
                  ]),
                ListTile(
                    leading: Icon(Icons.gps_fixed,
                        color: _recorder.precise
                            ? AppTheme.safeColor
                            : Colors.orange),
                    title: Text(_recorder.issue?.message ??
                        (_recorder.accuracy == null
                            ? 'Đang tìm GPS…'
                            : 'GPS ${demo == null ? "" : "giả lập "}±${_recorder.accuracy!.ceil()} m')),
                    subtitle: const Text('≤ 50 m để ghi • ≤ 25 m để báo lệch'),
                    onTap: _centerOnLocation),
                ListTile(
                    leading: Icon(Icons.map,
                        color: covered ? AppTheme.safeColor : Colors.orange),
                    title: Text(covered
                        ? 'Trong vùng gói ${pack.name}'
                        : 'Chưa xác nhận đủ bản đồ offline'),
                    subtitle: Text(demo != null
                        ? 'Dùng gói đã tải trước phiên'
                        : covered
                            ? (_isOfflineMap
                                ? 'Đang dùng ngoại tuyến'
                                : 'Đã tải • Chạm để bật ngoại tuyến')
                            : 'Chọn hoặc tải vùng / hành lang tuyến'),
                    onTap: demo != null
                        ? null
                        : () => Navigator.pop(ctx,
                            covered && !_isOfflineMap ? 'enable' : 'maps')),
                ListTile(
                    leading: Icon(Icons.battery_std,
                        color: battery != null && battery <= 20
                            ? Colors.orange
                            : null),
                    title: Text(battery == null
                        ? 'Không đọc được pin'
                        : 'Pin thiết bị $battery%')),
                ListTile(
                    leading: const Icon(Icons.medical_services),
                    title: const Text('Sổ tay sơ cứu ngoại tuyến'),
                    onTap: () => Navigator.pop(ctx, 'aid')),
                FilledButton(
                    onPressed: _recorder.reliable
                        ? () => Navigator.pop(ctx, 'start')
                        : null,
                    child: const Text('Bắt đầu ghi track'))
              ]);
        }));
    if (!mounted) return;
    if (choice == 'start') await _toggleTracking();
    if (choice == 'library') await _library();
    if (choice == 'aid') context.go('/first-aid');
    if (choice == 'demo') context.go('/home');
    if (choice == 'maps' || choice == 'free' || choice == 'enable') {
      if (choice == 'enable') {
        await _toggleOfflineMap();
      } else if (choice == 'maps') {
        await _openOfflineMapManager();
      } else {
        await _clearImportedRoute();
      }
      if (mounted) await _prepareJourney();
    }
  }

  Future<void> _controls() async {
    final d = demo!;
    final action = await _panel<String>((ctx) => ListenableBuilder(
        listenable: _recorder,
        builder: (ctx, _) => StatefulBuilder(
            builder: (ctx, refresh) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Điều khiển • ${d.state}',
                          style: Theme.of(ctx).textTheme.titleLarge),
                      Text(_recorder.issue?.message ??
                          (_isTracking
                              ? 'Sai số ${d.accuracy.round()} m • Lệch tuyến ${_recorder.deviations} lần'
                              : 'Bắt đầu ghi track để di chuyển')),
                      Wrap(spacing: 6, children: [
                        for (final v in DemoSession.speeds)
                          ChoiceChip(
                              label: Text('$v×'),
                              selected: d.speed == v,
                              onSelected: (_) => refresh(() => d.speed = v))
                      ]),
                      Wrap(spacing: 8, children: [
                        FilledButton(
                            onPressed: !_isTracking || d.lost
                                ? null
                                : () {
                                    d.target = 120;
                                    Navigator.pop(ctx);
                                  },
                            child: const Text('Đi lệch 120 m')),
                        OutlinedButton(
                            onPressed: !_isTracking
                                ? null
                                : () {
                                    d.target = 0;
                                    Navigator.pop(ctx);
                                  },
                            child: const Text('Về tuyến')),
                      ]),
                      Wrap(spacing: 6, children: [
                        for (final v in [5, 35, 100])
                          ChoiceChip(
                              label: Text('±$v m'),
                              selected: d.accuracy == v,
                              onSelected: (_) =>
                                  refresh(() => d.accuracy = v.toDouble()))
                      ]),
                      Wrap(spacing: 8, children: [
                        OutlinedButton(
                            onPressed: () {
                              d.lost = !d.lost;
                              Navigator.pop(ctx);
                            },
                            child: Text(d.lost ? 'Khôi phục GPS' : 'Mất GPS')),
                        OutlinedButton(
                            onPressed:
                                !_isTracking || d.lost || !_recorder.precise
                                    ? null
                                    : () {
                                        d.jump = true;
                                        Navigator.pop(ctx);
                                      },
                            child: const Text('Nhiễu 500 m'))
                      ]),
                      SwitchListTile(
                          value: d.offline,
                          onChanged: (_) => Navigator.pop(ctx, 'offline'),
                          title: const Text('Ngắt mạng bản đồ'),
                          subtitle: Text(_offlinePack?.name ??
                              'Chưa tải gói • Chỉ thấy đường GPX và track')),
                      ListTile(
                          leading:
                              const Icon(Icons.sos, color: Colors.redAccent),
                          title: const Text('Tai nạn • Xem thử SOS'),
                          onTap: () => Navigator.pop(ctx, 'sos')),
                      ListTile(
                          leading: const Icon(Icons.medical_services),
                          title: const Text('Sơ cứu ngoại tuyến'),
                          onTap: () => Navigator.pop(ctx, 'aid')),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, 'home'),
                          child:
                              const Text('Về Trang chủ để đặt lại hoặc thoát'))
                    ]))));
    if (!mounted) return;
    if (action == 'offline') await _toggleOfflineMap();
    if (action == 'sos') await context.push('/sos');
    if (action == 'aid') context.go('/first-aid');
    if (action == 'home') context.go('/home');
  }
}
