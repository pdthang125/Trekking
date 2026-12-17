import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trekguard_ai/core/di/injection_container.dart';
import 'package:trekguard_ai/core/network/network_info.dart';
import 'package:trekguard_ai/features/ai_assistant/data/datasources/ai_local_datasource.dart';
import 'package:trekguard_ai/features/ai_assistant/data/datasources/ai_remote_datasource.dart';
import 'package:trekguard_ai/features/ai_assistant/data/repositories/ai_assistant_repository_impl.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/usecases/ai_chat_usecases.dart';
import 'package:trekguard_ai/features/ai_assistant/presentation/bloc/ai_assistant_bloc_handler.dart';
import 'package:trekguard_ai/features/ai_assistant/presentation/pages/ai_assistant_page.dart';
import 'package:trekguard_ai/features/first_aid/domain/entities/first_aid_entities.dart';

class _Local implements AiLocalDatasource {
  final result = Completer<FirstAidGuide?>();
  final calls = <String>[];
  @override
  Future<FirstAidGuide?> processOfflineQuery(String query) {
    calls.add(query);
    return result.future;
  }
}

class _Cloud implements AiRemoteDatasource {
  final result = Completer<String>();
  final calls = <String>[];
  CancelToken? token;

  @override
  Future<String> askGroq({
    required String prompt,
    required String apiKey,
    required Duration timeout,
    required CancelToken cancelToken,
  }) {
    calls.add(prompt);
    token = cancelToken;
    return result.future;
  }
}

class _Network implements NetworkInfo {
  final changes = StreamController<bool>.broadcast();
  @override
  Future<bool> get isConnected async => true;
  @override
  Stream<bool> get connectivityStream => changes.stream;
}

void main() {
  late _Local local;
  late _Cloud cloud;
  late _Network network;
  late AiAssistantRepositoryImpl repo;

  setUp(() {
    local = _Local();
    cloud = _Cloud();
    network = _Network();
    repo = AiAssistantRepositoryImpl(local, cloud);
  });
  tearDown(() => network.changes.close());

  for (final localFirst in [true, false]) {
    test(
        'Starts both branches and emits the faster one first (localFirst=$localFirst)',
        () async {
      final replies =
          StreamIterator(repo.sendMessage(query: 'hello', groqKey: 'key'));
      final next = replies.moveNext();
      expect(local.calls, ['hello']);
      expect(cloud.calls, ['hello']);
      if (localFirst) {
        local.result.complete(null);
      } else {
        cloud.result.complete('reply');
      }
      expect(await next, isTrue);
      expect(replies.current.source,
          localFirst ? MessageSource.localModel : MessageSource.groqCloud);
      if (localFirst) {
        cloud.result.completeError(TimeoutException('groq'));
      } else {
        local.result.completeError(StateError('local'));
      }
      expect(await replies.moveNext(), isTrue);
      expect(replies.current.status,
          localFirst ? ReplyStatus.timedOut : ReplyStatus.unavailable);
      expect(await replies.moveNext(), isFalse);
    });
  }

  test('Without credentials the only request is local', () async {
    local.result.complete(null);
    final reply = await repo.sendMessage(query: 'test', groqKey: '  ').single;
    expect(reply.status, ReplyStatus.noMatch);
    expect(cloud.calls, isEmpty);
  });

  test('Groq sends one user message and returns only the completed text',
      () async {
    final dio = Dio();
    late RequestOptions request;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      request = options;
      handler.resolve(Response<Object>(requestOptions: options, data: {
        'choices': [
          {
            'finish_reason': 'stop',
            'message': {
              'content': '<think>hidden</think>  Trả lời',
              'reasoning': 'hidden'
            }
          }
        ],
      }));
    }));
    final answer = await AiRemoteDatasourceImpl.withClient(dio).askGroq(
        prompt: 'test',
        apiKey: 'demo',
        timeout: const Duration(seconds: 1),
        cancelToken: CancelToken());
    expect(request.uri.toString(),
        'https://api.groq.com/openai/v1/chat/completions');
    expect(request.headers['Authorization'], 'Bearer demo');
    final data = request.data as Map<String, dynamic>;
    expect(data['messages'], hasLength(2));
    expect(
        (data['messages'] as List).last, {'role': 'user', 'content': 'test'});
    expect(answer, 'Trả lời');
  });

  for (final code in [401, 403, 429, 500]) {
    test('Groq HTTP $code leaves local available and hides raw errors',
        () async {
      final options = RequestOptions(path: '/chat');
      final replies =
          repo.sendMessage(query: 'test', groqKey: 'secret').toList();
      local.result.complete(null);
      cloud.result.completeError(DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response<Object>(
            requestOptions: options, statusCode: code, data: 'secret'),
      ));
      final results = await replies;
      expect(
          results.map((r) => r.status),
          containsAll([
            ReplyStatus.noMatch,
            switch (code) {
              401 || 403 => ReplyStatus.invalidKey,
              429 => ReplyStatus.rateLimited,
              _ => ReplyStatus.unavailable,
            },
          ]));
      expect(results.every((r) => r.text.isEmpty), isTrue);
    });
  }

  test('Stop and clear discard late results even when connectivity changes',
      () async {
    final bloc = AiAssistantBlocHandler(SendChatMessageUseCase(repo), network);
    addTearDown(bloc.close);
    await bloc.stream.firstWhere((s) => s.isOnline);
    bloc
      ..add(const ConfigureGroqEvent('demo'))
      ..add(const SendMessageEvent('one'));
    await bloc.stream.firstWhere((s) => s.busy);
    network.changes.add(false);
    expect((await bloc.stream.firstWhere((s) => !s.isOnline)).busy, isTrue);
    bloc.add(const StopReplyEvent());
    final stopped = await bloc.stream.firstWhere((s) => !s.busy);
    expect(stopped.messages.single.cloud?.status, ReplyStatus.stopped);
    expect(cloud.token?.isCancelled, isTrue);
    bloc
      ..add(const ClearHistoryEvent())
      ..add(const SendMessageEvent('two'));
    await bloc.stream.firstWhere((s) => s.busy);
    local.result.complete(null);
    cloud.result.complete('late');
    final last = await bloc.stream.firstWhere((s) => !s.busy);
    expect(last.messages.single.query, 'two');
    expect(last.messages.single.cloud?.status, ReplyStatus.offline);
    expect(cloud.calls, ['one']);
  });

  testWidgets('Enable Groq, see the local reply while waiting, then clear',
      (tester) async {
    // Create completers in the widget test's clock zone so pump drives them.
    local = _Local();
    cloud = _Cloud();
    repo = AiAssistantRepositoryImpl(local, cloud);
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    sl.registerFactory<AiAssistantBlocHandler>(
        () => AiAssistantBlocHandler(SendChatMessageUseCase(repo), network));
    addTearDown(() => sl.unregister<AiAssistantBlocHandler>());
    await tester.pumpWidget(const MaterialApp(home: AiAssistantPage()));
    await tester.pumpAndSettle();
    expect(find.text('Chỉ trên máy'), findsOneWidget);
    await tester.tap(find.text('Bật Groq'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'demo');
    await tester.pump();
    await tester.tap(find.text('Bật cho phiên này'));
    await tester.pumpAndSettle();
    expect(find.text('Trên máy + Groq'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'test');
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pump();
    local.result.complete(null);
    await tester.pump();
    await tester.pump();
    expect(find.text('Chọn thủ công'), findsOneWidget);
    expect(find.text('Đang chờ Groq…'), findsOneWidget);
    cloud.result.complete('Đã xong');
    await tester.pumpAndSettle();
    expect(find.text('Đã xong'), findsOneWidget);
    await tester.tap(find.byTooltip('Xóa cuộc trò chuyện'));
    await tester.pumpAndSettle();
    expect(find.text('Đã xong'), findsNothing);
    expect(find.text('Bạn cần hỗ trợ gì?'), findsOneWidget);
  });
}
