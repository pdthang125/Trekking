import 'package:injectable/injectable.dart';
import 'package:trekguard_ai/features/first_aid/data/datasources/first_aid_local_datasource.dart';
import 'package:trekguard_ai/features/first_aid/domain/entities/first_aid_entities.dart';

abstract class AiLocalDatasource {
  Future<FirstAidGuide?> processOfflineQuery(String query);
}

@Injectable(as: AiLocalDatasource)
class AiLocalDatasourceImpl implements AiLocalDatasource {
  AiLocalDatasourceImpl(this._firstAidLocal);

  final FirstAidLocalDatasource _firstAidLocal;

  @override
  Future<FirstAidGuide?> processOfflineQuery(String query) async {
    final guides = await _firstAidLocal.searchBySymptoms(query);
    return guides.firstOrNull;
  }
}
