import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trekguard_ai/core/di/injection_container.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';
import 'package:trekguard_ai/features/ai_assistant/presentation/bloc/ai_assistant_bloc_handler.dart';

class AiAssistantPage extends StatelessWidget {
  const AiAssistantPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<AiAssistantBlocHandler>(),
        child: const _AiAssistantView(),
      );
}

class _AiAssistantView extends StatefulWidget {
  const _AiAssistantView();

  @override
  State<_AiAssistantView> createState() => _AiAssistantViewState();
}

class _AiAssistantViewState extends State<_AiAssistantView> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  void _send([String? quickText]) {
    final text = (quickText ?? _controller.text).trim();
    final bloc = context.read<AiAssistantBlocHandler>();
    if (text.isEmpty || bloc.state.busy) return;
    if (quickText == null) _controller.clear();
    FocusScope.of(context).unfocus();
    bloc.add(SendMessageEvent(text));
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AiAssistantBlocHandler>();
    final theme = Theme.of(context);
    return BlocConsumer<AiAssistantBlocHandler, AiAssistantState>(
      listenWhen: (before, after) =>
          before.messages.length < after.messages.length,
      listener: (_, state) {
        // Scroll only on send. A late cloud reply must not interrupt reading.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scroll.hasClients) {
            _scroll.jumpTo(_scroll.position.maxScrollExtent);
          }
        });
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('TrekGuard AI'),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete_sweep_outlined),
                tooltip: 'Xóa cuộc trò chuyện',
                onPressed: state.messages.isEmpty
                    ? null
                    : () {
                        _controller.clear();
                        bloc.add(const ClearHistoryEvent());
                      },
              ),
            ],
          ),
          body: SafeArea(
              top: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 8, 12),
                    child: Row(children: [
                      Icon(
                          state.isOnline
                              ? Icons.cloud_done_outlined
                              : Icons.cloud_off_outlined,
                          size: 18,
                          color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(
                              state.isOnline
                                  ? 'Groq Cloud'
                                  : 'Groq Cloud • Ngoại tuyến',
                              style: theme.textTheme.labelLarge)),
                    ]),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: state.messages.isEmpty
                        ? _Suggestions(onSelected: _send)
                        : ListView.builder(
                            controller: _scroll,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.all(16),
                            itemCount: state.messages.length,
                            itemBuilder: (_, i) =>
                                _Turn(message: state.messages[i]),
                          ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                    child: Row(children: [
                      Expanded(
                          child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 3,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: 'Nhắn tin với Groq Cloud',
                          hintMaxLines: 1,
                          isDense: true,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22)),
                        ),
                      )),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: state.busy ? 'Dừng chờ' : 'Gửi',
                        onPressed: state.busy
                            ? () => bloc.add(const StopReplyEvent())
                            : _send,
                        icon: Icon(state.busy
                            ? Icons.stop_rounded
                            : Icons.arrow_upward_rounded),
                      ),
                    ]),
                  ),
                ],
              )),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.onSelected});
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prompts = [
      'Cần mang gì cho chuyến đi rừng một ngày?',
      'Làm sao để giữ đồ khô khi trời mưa?',
      'Chọn giày trekking như thế nào?',
    ];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 12),
        Align(
            alignment: Alignment.centerLeft,
            child: Icon(Icons.landscape_outlined,
                size: 42, color: theme.colorScheme.primary)),
        const SizedBox(height: 12),
        Text('Bạn cần hỗ trợ gì?', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text(
            'Mỗi câu hỏi được gửi riêng đến Groq Cloud. Không gửi lịch sử trò chuyện.'),
        const SizedBox(height: 20),
        for (final prompt in prompts)
          Card(
              child: ListTile(
            title: Text(prompt, style: theme.textTheme.bodyMedium),
            trailing: const Icon(Icons.north_east_rounded, size: 18),
            onTap: () => onSelected(prompt),
          )),
        const SizedBox(height: 16),
        Text('AI có thể nhầm. Nếu khẩn cấp, hãy liên hệ cấp cứu ngay.',
            style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _Turn extends StatelessWidget {
  const _Turn({required this.message});
  final ChatMessageEntity message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(
          alignment: Alignment.centerRight,
          child: Container(
            constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * .83),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
                color: colors.primary, borderRadius: BorderRadius.circular(18)),
            child:
                Text(message.query, style: TextStyle(color: colors.onPrimary)),
          )),
      const SizedBox(height: 12),
      _Answer(reply: message.reply),
      const SizedBox(height: 16),
    ]);
  }
}

class _Answer extends StatelessWidget {
  const _Answer({required this.reply});
  final AiReply reply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = switch (reply.status) {
      ReplyStatus.loading => 'Đang chờ Groq…',
      ReplyStatus.ready => reply.text,
      ReplyStatus.offline =>
        'Không có kết nối đến Groq. Câu hỏi sẽ không tự gửi lại.',
      ReplyStatus.timedOut => 'Quá thời gian chờ. Hãy thử lại sau.',
      ReplyStatus.missingConfig =>
        'Bản ứng dụng này chưa được cấu hình Groq Cloud.',
      ReplyStatus.invalidKey =>
        'Ứng dụng chưa được phép truy cập Groq. Vui lòng liên hệ hỗ trợ.',
      ReplyStatus.rateLimited => 'Đã đạt giới hạn Groq. Vui lòng thử lại sau.',
      ReplyStatus.unavailable => 'Groq chưa trả lời được. Hãy thử lại sau.',
      ReplyStatus.stopped => 'Đã dừng chờ.',
    };
    return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              if (reply.pending)
                const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
              else
                Icon(Icons.cloud_outlined,
                    size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                  child: Text('Groq • Tham khảo',
                      style: theme.textTheme.labelLarge)),
            ]),
            const SizedBox(height: 6),
            SelectableText(text,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
          ],
        ));
  }
}
