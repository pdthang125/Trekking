import 'package:injectable/injectable.dart';
import '../../domain/entities/first_aid_entities.dart';
import 'first_aid_ai_service.dart';

abstract class FirstAidLocalDatasource {
  Future<List<FirstAidGuide>> getAllGuides();
  Future<List<FirstAidGuide>> searchGuides(String query);
  Future<List<FirstAidGuide>> searchBySymptoms(String symptomText);
  Future<FirstAidGuide?> getGuideById(String id);
  Future<List<Symptom>> getAllSymptoms();
  Future<bool> isDataReady();
  Future<void> seedFromAssets();
}

@Injectable(as: FirstAidLocalDatasource)
class FirstAidLocalDatasourceImpl implements FirstAidLocalDatasource {
  FirstAidLocalDatasourceImpl(this.service);
  final FirstAidAiService service;

  @override
  Future<List<FirstAidGuide>> getAllGuides() async =>
      (await service.guides).values.toList();

  @override
  Future<List<FirstAidGuide>> searchGuides(String query) async {
    final key = query.trim().toLowerCase();
    return (await getAllGuides())
        .where((g) => [g.conditionNameVi, g.descriptionVi, ...g.tags]
            .any((s) => s.toLowerCase().contains(key)))
        .toList();
  }

  @override
  Future<List<FirstAidGuide>> searchBySymptoms(String symptomText) =>
      service.predict(symptomText);

  @override
  Future<FirstAidGuide?> getGuideById(String id) async =>
      (await service.guides)[id];

  @override
  Future<List<Symptom>> getAllSymptoms() async => [
        for (final s in await service.catalog)
          Symptom(id: s.id, name: s.name, nameVi: s.name, category: s.group)
      ];

  @override
  Future<bool> isDataReady() async => (await service.guides).isNotEmpty;

  @override
  Future<void> seedFromAssets() async {
    await service.guides;
    await service.catalog;
  }
}
