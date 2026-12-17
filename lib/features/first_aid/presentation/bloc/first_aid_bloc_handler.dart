import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../data/datasources/first_aid_ai_service.dart';
import '../../domain/entities/first_aid_entities.dart';
import '../../domain/usecases/first_aid_usecases.dart';
import '../../../../core/usecases/usecase.dart';
import 'first_aid_states_events.dart';

export 'first_aid_states_events.dart';

@injectable
class FirstAidBlocHandler extends Bloc<FirstAidEvent, FirstAidState> {
  final FirstAidAiService service;
  final GetAllFirstAidGuidesUseCase getAllGuidesUseCase;
  final SearchFirstAidGuidesUseCase searchGuidesUseCase;
  final GetFirstAidGuideByIdUseCase getGuideByIdUseCase;
  final SeedFirstAidDatabaseUseCase seedDatabaseUseCase;
  final FlutterTts _tts = FlutterTts();

  FirstAidBlocHandler({
    required this.service,
    required this.getAllGuidesUseCase,
    required this.searchGuidesUseCase,
    required this.getGuideByIdUseCase,
    required this.seedDatabaseUseCase,
  }) : super(const FirstAidInitial()) {
    on<LoadAllGuidesEvent>(_onLoadAll);
    on<PredictFromSymptomsEvent>(_onPredict);
    on<SearchGuidesEvent>(_onSearch);
    on<LoadGuideDetailEvent>(_onLoadDetail);
    on<SpeakGuideEvent>(_onSpeak);
    on<StopSpeakingEvent>(_onStopSpeaking);

    on<ConfirmSymptoms>((event, emit) async {
      emit(const FirstAidLoading());
      try {
        emit(FirstAidLoaded(
            guides: await service.rank(event.selection), isFromAI: true));
      } catch (_) {
        emit(const FirstAidError(
            message: 'Không thể xếp hạng. Hãy mở cẩm nang.'));
      }
    });
    _initTts();
  }

  void _initTts() {
    _tts.setLanguage('vi-VN');
    _tts.setSpeechRate(0.5);
    _tts.setVolume(1.0);
    _tts.setPitch(1.0);
  }

  Future<void> _onLoadAll(
    LoadAllGuidesEvent event,
    Emitter<FirstAidState> emit,
  ) async {
    emit(const FirstAidLoading());
    final result = await getAllGuidesUseCase(NoParams());
    result.fold(
      (failure) => emit(FirstAidError(message: failure.message)),
      (guides) => emit(FirstAidLoaded(guides: guides)),
    );
  }

  Future<void> _onPredict(
    PredictFromSymptomsEvent event,
    Emitter<FirstAidState> emit,
  ) async {
    emit(const FirstAidLoading());
    try {
      final result = event.symptomText.isEmpty
          ? null
          : await service.extract(event.symptomText);
      final catalog = await service.catalog;
      emit(ReviewSymptoms([
        for (final s in catalog)
          Symptom(id: s.id, name: s.name, nameVi: s.name, category: s.group)
      ], {
        if (result != null)
          for (final s in result.extractedSymptoms) s.symptomId: !s.isNegated
      }));
    } catch (_) {
      emit(const FirstAidError(
          message: 'Không thể phân tích. Hãy mở cẩm nang.'));
    }
  }

  Future<void> _onSearch(
    SearchGuidesEvent event,
    Emitter<FirstAidState> emit,
  ) async {
    emit(const FirstAidLoading());
    final result = await searchGuidesUseCase(event.query);
    result.fold(
      (failure) => emit(FirstAidError(message: failure.message)),
      (guides) => emit(FirstAidLoaded(guides: guides, query: event.query)),
    );
  }

  Future<void> _onLoadDetail(
    LoadGuideDetailEvent event,
    Emitter<FirstAidState> emit,
  ) async {
    emit(const FirstAidLoading());
    final result = await getGuideByIdUseCase(event.guideId);
    result.fold(
      (failure) => emit(FirstAidError(message: failure.message)),
      (guide) => emit(FirstAidDetailLoaded(guide: guide)),
    );
  }

  Future<void> _onSpeak(
    SpeakGuideEvent event,
    Emitter<FirstAidState> emit,
  ) async {
    final guide = event.guide;
    emit(FirstAidSpeaking(guide: guide, currentStep: 0));

    // Read each step sequentially
    for (int i = 0; i < guide.steps.length; i++) {
      if (state is! FirstAidSpeaking) break; // user stopped
      emit(FirstAidSpeaking(guide: guide, currentStep: i));
      final text = 'Bước ${i + 1}: ${guide.steps[i].instructionVi}';
      await _tts.speak(text);
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  }

  Future<void> _onStopSpeaking(
    StopSpeakingEvent event,
    Emitter<FirstAidState> emit,
  ) async {
    await _tts.stop();
    emit(const FirstAidInitial());
  }

  @override
  Future<void> close() {
    _tts.stop();
    return super.close();
  }
}
