import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/first_aid_entities.dart';
import '../bloc/first_aid_bloc.dart';
import '../widgets/cpr_dialog.dart';
import '../widgets/symptom_input_widget.dart';
import '../widgets/guide_card_widget.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_theme.dart';

/// Main First Aid screen — AI symptom prediction + guide listing
class FirstAidPage extends StatelessWidget {
  const FirstAidPage({super.key, this.initialQuery});
  final String? initialQuery;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<FirstAidBloc>()
        ..add(initialQuery == null
            ? const LoadAllGuidesEvent()
            : PredictFromSymptomsEvent(symptomText: initialQuery!)),
      child: _FirstAidView(initialQuery: initialQuery),
    );
  }
}

class _FirstAidView extends StatelessWidget {
  const _FirstAidView({this.initialQuery});
  final String? initialQuery;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🏥 Sơ Cứu Khẩn Cấp'),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_book_outlined),
            tooltip: 'Xem tất cả hướng dẫn',
            onPressed: context.watch<FirstAidBloc>().state is FirstAidLoading
                ? null
                : () => context
                    .read<FirstAidBloc>()
                    .add(const LoadAllGuidesEvent()),
          ),
          IconButton(
            icon:
                const Icon(Icons.favorite_rounded, color: AppTheme.dangerColor),
            tooltip: 'Hồi sức tim phổi (CPR Metronome)',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (ctx) => const CprDialog(),
            ),
          ),
        ],
      ),
      body: BlocBuilder<FirstAidBloc, FirstAidState>(
        builder: (context, state) {
          return Column(
            children: [
              // ── Connectivity Banner ──────────────────────────
              _ConnectivityBanner(),

              // ── Symptom Input Area ───────────────────────────
              IgnorePointer(
                  ignoring: state is FirstAidLoading,
                  child: SymptomInputWidget(initialText: initialQuery)),

              // ── Content Area ─────────────────────────────────
              Expanded(
                child: switch (state) {
                  ReviewSymptoms s =>
                    _ReviewPanel(key: ObjectKey(s), review: s),
                  FirstAidLoading() => _LoadingWidget(),
                  FirstAidLoaded s => _GuidesListWidget(guides: s.guides),
                  FirstAidError s => _ErrorWidget(message: s.message),
                  _ => const SizedBox.shrink(),
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ConnectivityBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppTheme.safeColor.withAlpha(30),
      child: Row(
        children: [
          Icon(Icons.wifi_off_rounded, size: 14, color: AppTheme.safeColor),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
            'AI ngoại tuyến • Chỉ để tham khảo. Nếu khẩn cấp, hãy gọi cấp cứu ngay.',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppTheme.safeColor,
                  fontSize: 12,
                ),
          )),
        ],
      ),
    );
  }
}

class _ReviewPanel extends StatefulWidget {
  const _ReviewPanel({super.key, required this.review});
  final ReviewSymptoms review;
  @override
  State<_ReviewPanel> createState() => _ReviewPanelState();
}

class _ReviewPanelState extends State<_ReviewPanel> {
  late final selection = Map.of(widget.review.matches);

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Symptom>>{};
    for (final s in widget.review.catalog) {
      final group =
          widget.review.matches.containsKey(s.id) ? 'AI nhận diện' : s.category;
      groups.putIfAbsent(group, () => []).add(s);
    }
    final detected = groups.remove('AI nhận diện');
    return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Text(
              detected == null
                  ? 'Chưa nhận diện được. Chọn triệu chứng bên dưới.'
                  : 'Kiểm tra triệu chứng và bối cảnh',
              style: Theme.of(context).textTheme.titleMedium),
          const Text(
              'Chạm để chuyển giữa Có, Không và bỏ chọn. Bỏ chọn nếu chưa rõ.'),
          if (detected != null) _chips(detected),
          FilledButton(
              onPressed: selection.containsValue(true)
                  ? () {
                      context
                          .read<FirstAidBloc>()
                          .add(ConfirmSymptoms(Map.of(selection)));
                    }
                  : null,
              child: const Text('Xác nhận và xem gợi ý')),
          for (final group in groups.entries)
            ExpansionTile(
                title: Text(group.key), children: [_chips(group.value)]),
        ]);
  }

  Widget _chips(List<Symptom> symptoms) => Wrap(spacing: 6, children: [
        for (final s in symptoms)
          FilterChip(
            label: Text(
                switch (selection[s.id]) {
                  true => 'Có • ${s.nameVi}',
                  false => 'Không • ${s.nameVi}',
                  null => s.nameVi,
                },
                maxLines: 3),
            selected: selection.containsKey(s.id),
            onSelected: (_) => setState(() {
              if (selection[s.id] == false) {
                selection.remove(s.id);
              } else {
                selection[s.id] = selection[s.id] == null;
              }
            }),
          )
      ]);
}

class _LoadingWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'AI đang phân tích triệu chứng...',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _GuidesListWidget extends StatelessWidget {
  final List<FirstAidGuide> guides;
  const _GuidesListWidget({required this.guides});

  @override
  Widget build(BuildContext context) {
    if (guides.isEmpty) {
      return Center(
        child: Text(
          'Chưa đủ thông tin. Hãy mô tả thêm hoặc mở cẩm nang.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: guides.length,
      itemBuilder: (_, i) => GuideCardWidget(guide: guides[i]),
    );
  }
}

class _ErrorWidget extends StatelessWidget {
  final String message;
  const _ErrorWidget({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded,
                size: 48, color: AppTheme.dangerColor),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
