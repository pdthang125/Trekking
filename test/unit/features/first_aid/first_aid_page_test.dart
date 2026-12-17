import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trekguard_ai/core/di/injection_container.dart';
import 'package:trekguard_ai/core/network/network_info.dart';
import 'package:trekguard_ai/features/first_aid/data/datasources/first_aid_ai_service.dart';
import 'package:trekguard_ai/features/first_aid/data/datasources/first_aid_local_datasource.dart';
import 'package:trekguard_ai/features/first_aid/data/datasources/first_aid_remote_datasource.dart';
import 'package:trekguard_ai/features/first_aid/data/repositories/first_aid_repository_impl.dart';
import 'package:trekguard_ai/features/first_aid/domain/entities/first_aid_entities.dart';
import 'package:trekguard_ai/features/first_aid/domain/usecases/first_aid_usecases.dart';
import 'package:trekguard_ai/features/first_aid/presentation/bloc/first_aid_bloc.dart';
import 'package:trekguard_ai/features/first_aid/presentation/pages/first_aid_detail_page.dart';
import 'package:trekguard_ai/features/first_aid/presentation/pages/first_aid_page.dart';
import 'package:trekguard_ai/features/first_aid/presentation/widgets/guide_card_widget.dart';
import 'package:trekguard_ai/models/first_aid_models.dart' as ai;

// Assets load outside the fake clock. Return their values through futures
// created in the widget's zone so pumpAndSettle observes the completed load.
class _Catalog extends FirstAidAiService {
  late final Map<String, FirstAidGuide> entries;
  late final List<ai.Symptom> symptoms;

  Future<void> preload() async {
    entries = await super.guides;
    symptoms = await super.catalog;
  }

  @override
  Future<Map<String, FirstAidGuide>> get guides async => entries;
  @override
  Future<List<ai.Symptom>> get catalog async => symptoms;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('first aid manual selection, catalog and detail', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'), (call) async => 1);

    final service = _Catalog();

    final repo = FirstAidRepositoryImpl(
        localDatasource: FirstAidLocalDatasourceImpl(service),
        remoteDatasource: FirstAidRemoteDatasourceImpl(),
        networkInfo: NetworkInfo(Connectivity()));
    sl.registerFactory<FirstAidBloc>(() => FirstAidBloc(
        service: service,
        getAllGuidesUseCase: GetAllFirstAidGuidesUseCase(repo),
        searchGuidesUseCase: SearchFirstAidGuidesUseCase(repo),
        getGuideByIdUseCase: GetFirstAidGuideByIdUseCase(repo),
        seedDatabaseUseCase: SeedFirstAidDatabaseUseCase(repo)));
    addTearDown(sl.reset);
    await tester.runAsync(service.preload);
    await tester.pumpWidget(const MaterialApp(home: FirstAidPage()));
    await tester.pumpAndSettle();
    expect(find.byType(GuideCardWidget), findsWidgets);
    await tester.tap(find.byType(GuideCardWidget).first);
    await tester.pumpAndSettle();
    expect(find.byType(FirstAidDetailPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.checklist));
    await tester.pumpAndSettle();
    expect(find.byType(ExpansionTile), findsWidgets);
    await tester.tap(find.byType(ExpansionTile).first);
    await tester.pumpAndSettle();
    expect(find.byType(FilterChip), findsWidgets);
  });
}
