import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:trekguard_ai/core/network/network_info.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/usecases/ai_chat_usecases.dart';
import 'package:trekguard_ai/features/ai_assistant/presentation/bloc/ai_assistant_bloc.dart';

export 'ai_assistant_bloc.dart';

class _ReplyReceived extends AiAssistantEvent {
  const _ReplyReceived(this.request, this.reply);
  final int request;
  final AiReply reply;
}

@injectable
class AiAssistantBlocHandler extends Bloc<AiAssistantEvent, AiAssistantState> {
  AiAssistantBlocHandler(this._sendChatMessage, NetworkInfo network)
      : super(const AiAssistantState()) {
    on<SendMessageEvent>(_send);
    on<_ReplyReceived>((event, emit) {
      if (event.request != _request || !state.busy) return;
      final updated = state.messages.last.withReply(event.reply);
      emit(state.copyWith(messages: [...state.messages]..last = updated));
    });
    on<ConnectivityChangedEvent>((event, emit) {
      emit(state.copyWith(isOnline: event.isOnline));
    });
    on<ConfigureGroqEvent>((event, emit) {
      if (state.busy) return;
      _key = event.key.trim();
      emit(state.copyWith(groqEnabled: _key.isNotEmpty));
    });
    on<StopReplyEvent>((event, emit) {
      if (!state.busy) return;
      _cancel();
      var turn = state.messages.last;
      for (final part in [turn.local, turn.cloud]) {
        if (part != null && part.pending) {
          turn = turn.withReply(AiReply(part.source, ReplyStatus.stopped));
        }
      }
      emit(state.copyWith(messages: [...state.messages]..last = turn));
    });
    on<ClearHistoryEvent>((event, emit) {
      _cancel();
      emit(state.copyWith(messages: const []));
    });

    var receivedUpdate = false;
    _networkSubscription = network.connectivityStream.listen((online) {
      receivedUpdate = true;
      if (!isClosed) add(ConnectivityChangedEvent(isOnline: online));
    }, onError: (Object _) {
      if (!isClosed) add(const ConnectivityChangedEvent(isOnline: false));
    });
    unawaited(
        network.isConnected.catchError((Object _) => false).then((online) {
      if (!isClosed && !receivedUpdate) {
        add(ConnectivityChangedEvent(isOnline: online));
      }
    }));
  }

  final SendChatMessageUseCase _sendChatMessage;
  late final StreamSubscription<bool> _networkSubscription;
  StreamSubscription<AiReply>? _replies;
  int _request = 0;
  String _key = '';

  void _send(SendMessageEvent event, Emitter<AiAssistantState> emit) {
    final query = event.query.trim();
    if (query.isEmpty || state.busy) return;

    final request = ++_request;
    final turn = ChatMessageEntity(
      query: query,
      cloud: state.groqEnabled
          ? AiReply(MessageSource.groqCloud,
              state.isOnline ? ReplyStatus.loading : ReplyStatus.offline)
          : null,
    );
    emit(state.copyWith(messages: [...state.messages, turn]));
    _replies = _sendChatMessage(query, groqKey: state.isOnline ? _key : null)
        .listen((reply) {
      if (!isClosed && request == _request) add(_ReplyReceived(request, reply));
    });
  }

  void _cancel() {
    ++_request;
    unawaited(_replies?.cancel());
    _replies = null;
  }

  @override
  Future<void> close() async {
    _cancel();
    _key = '';
    await _networkSubscription.cancel();
    await super.close();
  }
}
