import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trekguard_ai/core/env/env.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trekguard_ai/core/di/injection_container.dart';
import 'package:trekguard_ai/core/network/network_info.dart';
import 'package:trekguard_ai/features/ai_assistant/data/datasources/ai_remote_datasource.dart';
import 'package:trekguard_ai/features/ai_assistant/data/repositories/ai_assistant_repository_impl.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/usecases/ai_chat_usecases.dart';
import 'package:trekguard_ai/features/ai_assistant/presentation/bloc/ai_assistant_bloc_handler.dart';
import 'package:trekguard_ai/features/ai_assistant/presentation/pages/ai_assistant_page.dart';

class _Cloud implements AiRemoteDatasource {
  final result = Completer<String>();
  final calls = <String>[];
  CancelToken? token;

  @override
  Future<String> askGroq({
    required String prompt,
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
  late _Cloud cloud;
  late _Network network;
  late AiAssistantRepositoryImpl repo;

  setUp(() {
    cloud = _Cloud();
    network = _Network();
    repo = AiAssistantRepositoryImpl(cloud);
  });
  tearDown(() => network.changes.close());

  test('Missing app key prevents network requests', () async {
    final dio = Dio();
    var sent = false;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      sent = true;
      handler.reject(DioException(requestOptions: options));
    }));
    final repo = AiAssistantRepositoryImpl(
        AiRemoteDatasourceImpl.withClient(dio, apiKey: ' '));
    expect((await repo.sendMessage(query: 'test').single).status,
        ReplyStatus.missingConfig);
    expect(sent, isFalse);
  });

  testWidgets('Android debug can send without dart defines', (tester) async {
    const channel = MethodChannel('trekguard/debug_config');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'groq');
      return {'key': 'demo', 'model': 'qwen/qwen3.8-27b'};
    });
    final dio = Dio();
    late RequestOptions request;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      request = options;
      handler.resolve(Response<Object>(requestOptions: options, data: {
        'choices': [
          {
            'finish_reason': 'stop',
            'message': {'content': 'Xin chào'}
          }
        ],
      }));
    }));
    final answer = await tester.runAsync(() =>
        AiRemoteDatasourceImpl.withClient(dio).askGroq(
            prompt: 'hello',
            timeout: const Duration(seconds: 2),
            cancelToken: CancelToken()));
    expect(answer, 'Xin chào');
    expect(request.headers['Authorization'], 'Bearer demo');
    expect(request.data['model'], 'qwen/qwen3.8-27b');
    expect(request.data['reasoning_effort'], 'none');
  },
      skip:
          Env.groqApiKey.isNotEmpty || const bool.hasEnvironment('GROQ_MODEL'));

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
    final answer = await AiRemoteDatasourceImpl.withClient(dio, apiKey: 'demo')
        .askGroq(
            prompt: 'test',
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
    test('Groq HTTP $code hides raw errors', () async {
      final options = RequestOptions(path: '/chat');
      final replies = repo.sendMessage(query: 'test').toList();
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
    bloc.add(const SendMessageEvent('one'));
    await bloc.stream.firstWhere((s) => s.busy);
    network.changes.add(false);
    expect((await bloc.stream.firstWhere((s) => !s.isOnline)).busy, isTrue);
    bloc.add(const StopReplyEvent());
    final stopped = await bloc.stream.firstWhere((s) => !s.busy);
    expect(stopped.messages.single.reply.status, ReplyStatus.stopped);
    expect(cloud.token?.isCancelled, isTrue);
    bloc
      ..add(const ClearHistoryEvent())
      ..add(const SendMessageEvent('two'));
    final last = await bloc.stream.firstWhere(
        (s) => s.messages.isNotEmpty && s.messages.single.query == 'two');
    cloud.result.complete('late');
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state, same(last));
    expect(last.messages.single.query, 'two');
    expect(last.messages.single.reply.status, ReplyStatus.offline);
    expect(cloud.calls, ['one']);
  });

  testWidgets('Chat directly with Groq then clear', (tester) async {
    // Create completers in the widget test's clock zone so pump drives them.
    cloud = _Cloud();
    repo = AiAssistantRepositoryImpl(cloud);
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    sl.registerFactory<AiAssistantBlocHandler>(
        () => AiAssistantBlocHandler(SendChatMessageUseCase(repo), network));
    addTearDown(() => sl.unregister<AiAssistantBlocHandler>());
    await tester.pumpWidget(const MaterialApp(home: AiAssistantPage()));
    await tester.pumpAndSettle();
    expect(find.text('Groq Cloud'), findsOneWidget);
    expect(find.text('Bật Groq'), findsNothing);
    await tester.enterText(find.byType(TextField), 'test');
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pump();
    await tester.pump();
    expect(cloud.calls, ['test']);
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
