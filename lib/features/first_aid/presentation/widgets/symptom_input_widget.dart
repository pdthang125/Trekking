import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/first_aid_bloc.dart';

/// Symptom text input
class SymptomInputWidget extends StatefulWidget {
  const SymptomInputWidget({super.key, this.initialText});
  final String? initialText;

  @override
  State<SymptomInputWidget> createState() => _SymptomInputWidgetState();
}

class _SymptomInputWidgetState extends State<SymptomInputWidget> {
  late final _controller = TextEditingController(text: widget.initialText);

  void _onSubmit({bool manual = false}) {
    final text = manual ? '' : _controller.text.trim();
    FocusScope.of(context).unfocus();
    if (context.read<FirstAidBloc>().state is FirstAidLoading) return;
    context.read<FirstAidBloc>().add(
          PredictFromSymptomsEvent(symptomText: text),
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mô tả triệu chứng',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Ví dụ: bị rắn cắn vào chân, sưng đỏ...',
                    suffixIcon: IconButton(
                      tooltip: 'Chọn triệu chứng thủ công',
                      icon: const Icon(Icons.checklist),
                      onPressed: () {
                        _onSubmit(manual: true);
                      },
                    ),
                  ),
                  onSubmitted: (_) => _onSubmit(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => _onSubmit(),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                ),
                child: const Icon(Icons.search_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
