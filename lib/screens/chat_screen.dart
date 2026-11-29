import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';

import '../models/bill.dart';
import '../services/ai_service.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Bill ke baare mein AI se sawal-jawab.
class ChatScreen extends StatefulWidget {
  final Bill bill;
  const ChatScreen({super.key, required this.bill});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _Msg {
  final bool fromUser;
  final String text;
  const _Msg(this.fromUser, this.text);
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatSession _chat = AiService.instance.startBillChat(widget.bill);
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _messages = [];
  bool _thinking = false;

  static const _suggestions = [
    'Why is this bill so high?',
    'Explain every charge simply',
    'How can I pay less next month?',
    'What happens if I pay late?',
  ];

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final q = text.trim();
    if (q.isEmpty || _thinking) return;
    _input.clear();
    setState(() {
      _messages.add(_Msg(true, q));
      _thinking = true;
    });
    _scrollDown();
    try {
      final answer = await AiService.instance.ask(_chat, q);
      if (!mounted) return;
      setState(() => _messages.add(_Msg(false, answer)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _messages.add(_Msg(false, AiService.friendlyError(e))));
    } finally {
      if (mounted) setState(() => _thinking = false);
      _scrollDown();
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.bill;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ask about this bill',
                style: AppText.font(
                    size: 18, weight: FontWeight.w700, color: AppColors.ink)),
            Text(
              '${b.company}, ${formatMonth(b.billMonth)}, ${formatRs(b.amountDue)}',
              style: AppText.font(size: 13, color: AppColors.muted),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Constrained(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    const _Bubble(
                      fromUser: false,
                      language: 'english',
                      text: 'I have read your bill. Ask me anything about it, '
                          'or pick a question below.',
                    ),
                    if (_messages.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final s in _suggestions)
                              ActionChip(
                                label: Text(s),
                                labelStyle: AppText.font(
                                    size: 14,
                                    weight: FontWeight.w600,
                                    color: AppColors.ink),
                                backgroundColor: AppColors.surface,
                                side: const BorderSide(color: AppColors.line),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(99)),
                                onPressed: () => _send(s),
                              ),
                          ],
                        ),
                      ),
                    for (final m in _messages)
                      _Bubble(
                        fromUser: m.fromUser,
                        text: m.text,
                        language: m.fromUser ? 'english' : b.language,
                      ),
                    if (_thinking)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 10),
                            Text('Thinking…',
                                style: AppText.font(
                                    size: 14, color: AppColors.muted)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              _InputBar(
                controller: _input,
                enabled: !_thinking,
                onSend: _send,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final void Function(String) onSend;

  const _InputBar({
    required this.controller,
    required this.enabled,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: onSend,
              style: AppText.font(size: 15, color: AppColors.ink),
              decoration: InputDecoration(
                hintText: 'Type your question',
                hintStyle: AppText.font(size: 15, color: AppColors.muted),
                filled: true,
                fillColor: AppColors.paper,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            style: IconButton.styleFrom(
              backgroundColor: AppColors.ink,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
            ),
            tooltip: 'Send',
            onPressed: enabled ? () => onSend(controller.text) : null,
            icon: const Icon(Icons.arrow_upward_rounded),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final bool fromUser;
  final String text;
  final String language;

  const _Bubble({
    required this.fromUser,
    required this.text,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(20);
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        decoration: BoxDecoration(
          color: fromUser ? AppColors.ink : AppColors.surface,
          border: fromUser ? null : Border.all(color: AppColors.line),
          borderRadius: BorderRadius.only(
            topLeft: r,
            topRight: r,
            bottomLeft: fromUser ? r : const Radius.circular(6),
            bottomRight: fromUser ? const Radius.circular(6) : r,
          ),
        ),
        child: AiText(
          text,
          language: language,
          color: fromUser ? Colors.white : AppColors.ink,
        ),
      ),
    );
  }
}
