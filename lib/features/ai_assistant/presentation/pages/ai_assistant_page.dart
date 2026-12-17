import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trekguard_ai/core/di/injection_container.dart';
import 'package:trekguard_ai/core/env/env.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';
import 'package:trekguard_ai/features/ai_assistant/presentation/bloc/ai_assistant_bloc_handler.dart';
import 'package:trekguard_ai/features/first_aid/presentation/pages/first_aid_page.dart';
import 'package:trekguard_ai/features/first_aid/presentation/widgets/guide_card_widget.dart';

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

  Future<void> _configure(bool enabled) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _GroqDialog(enabled: enabled),
    );
    if (mounted && result != null) {
      context.read<AiAssistantBlocHandler>().add(ConfigureGroqEvent(result));
    }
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
        final hybrid = state.groqEnabled && state.isOnline;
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
                    padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
                    child: Row(children: [
                      Icon(
                          hybrid
                              ? Icons.cloud_done_outlined
                              : Icons.offline_bolt_outlined,
                          size: 18,
                          color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(
                              hybrid
                                  ? 'Trên máy + Groq'
                                  : state.isOnline
                                      ? 'Chỉ trên máy'
                                      : 'Ngoại tuyến • Trên máy',
                              style: theme.textTheme.labelLarge)),
                      TextButton(
                        onPressed: state.busy
                            ? null
                            : () => _configure(state.groqEnabled),
                        child: Text(
                            state.groqEnabled ? 'Cài đặt Groq' : 'Bật Groq'),
                      ),
                    ]),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: state.messages.isEmpty
                        ? _Suggestions(onSelected: _send, hybrid: hybrid)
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
                          hintText: hybrid
                              ? 'Hỏi về chuyến đi hoặc sơ cứu'
                              : 'Mô tả triệu chứng và bối cảnh',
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

class _GroqDialog extends StatefulWidget {
  const _GroqDialog({required this.enabled});
  final bool enabled;
  @override
  State<_GroqDialog> createState() => _GroqDialogState();
}

class _GroqDialogState extends State<_GroqDialog> {
  final _key = TextEditingController();

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: const Text('Groq Cloud'),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                  'Khi có mạng, mỗi câu hỏi mới sẽ được gửi đến Groq để xử lý song song với model trên máy. Không gửi lịch sử trò chuyện. Tránh nhập thông tin nhận dạng cá nhân.'),
              const SizedBox(height: 16),
              TextField(
                controller: _key,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                enableIMEPersonalizedLearning: false,
                decoration: InputDecoration(
                  labelText: 'Groq API key',
                  hintText: Env.groqApiKey.isEmpty
                      ? 'gsk_…'
                      : 'Dùng khóa bản phát triển',
                  helperText: 'Khóa nhập tại đây chỉ dùng trong phiên chat.',
                  helperMaxLines: 2,
                ),
              ),
            ]),
        actions: [
          if (widget.enabled)
            TextButton(
                onPressed: () => Navigator.pop(context, ''),
                child: const Text('Tắt Groq')),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy')),
          ValueListenableBuilder(
            valueListenable: _key,
            builder: (context, value, _) {
              final key = value.text.trim().isEmpty
                  ? Env.groqApiKey
                  : value.text.trim();
              return FilledButton(
                onPressed: key.isEmpty || key.contains(RegExp(r'\s'))
                    ? null
                    : () => Navigator.pop(context, key),
                child: Text(widget.enabled ? 'Đổi khóa' : 'Bật cho phiên này'),
              );
            },
          ),
        ],
      );
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.onSelected, required this.hybrid});
  final ValueChanged<String> onSelected;
  final bool hybrid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prompts = [
      'Bị rắn cắn, có hai dấu răng nanh, sưng lan nhanh',
      'Chóng mặt, buồn nôn khi đi dưới nắng',
      'Trẹo mắt cá chân, không đi được',
      if (hybrid) 'Cần mang gì cho chuyến đi rừng một ngày?',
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
        Text(hybrid
            ? 'Máy tìm hướng dẫn sơ cứu. Groq trả lời riêng cho từng câu hỏi.'
            : 'Tra cứu 36 hướng dẫn sơ cứu trên máy. Bật Groq để hỏi thêm về hành trình.'),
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
      _Answer(reply: message.local, query: message.query),
      if (message.cloud case final cloud?)
        _Answer(reply: cloud, query: message.query),
      const SizedBox(height: 16),
    ]);
  }
}

class _Answer extends StatelessWidget {
  const _Answer({required this.reply, required this.query});
  final AiReply reply;
  final String query;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final local = reply.source == MessageSource.localModel;
    final guide = reply.guide;
    final text = switch (reply.status) {
      ReplyStatus.loading => local ? 'Đang tra cẩm nang…' : 'Đang chờ Groq…',
      ReplyStatus.ready => reply.text,
      ReplyStatus.noMatch =>
        'Chưa đủ dữ liệu để gợi ý sơ cứu. Bạn có thể chọn triệu chứng thủ công.',
      ReplyStatus.offline =>
        'Không có kết nối đến Groq. Câu hỏi sẽ không tự gửi lại.',
      ReplyStatus.timedOut => 'Quá thời gian chờ. Hãy thử lại sau.',
      ReplyStatus.invalidKey =>
        'Groq từ chối truy cập. Kiểm tra khóa và quyền dùng model trong Cài đặt Groq.',
      ReplyStatus.rateLimited => 'Đã đạt giới hạn Groq. Vui lòng thử lại sau.',
      ReplyStatus.unavailable => local
          ? 'Không thể phân tích. Bạn vẫn có thể xem cẩm nang.'
          : 'Groq chưa trả lời được. Hãy thử lại sau.',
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
                Icon(local ? Icons.menu_book_outlined : Icons.cloud_outlined,
                    size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(local ? 'Cẩm nang trên máy' : 'Groq • Tham khảo',
                      style: theme.textTheme.labelLarge)),
              if (local &&
                  !reply.pending &&
                  reply.status != ReplyStatus.stopped)
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => FirstAidPage(
                        initialQuery: reply.status == ReplyStatus.ready ||
                                reply.status == ReplyStatus.noMatch
                            ? query
                            : null),
                  )),
                  child: Text(guide != null
                      ? 'Kiểm tra triệu chứng'
                      : reply.status == ReplyStatus.noMatch
                          ? 'Chọn thủ công'
                          : 'Cẩm nang'),
                ),
            ]),
            const SizedBox(height: 6),
            if (guide != null) ...[
              Text('Gợi ý cần xác nhận • Chưa phải chẩn đoán',
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 6),
              GuideCardWidget(guide: guide),
            ] else
              SelectableText(text,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
          ],
        ));
  }
}
