import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';

import '../models/bill.dart';
import '../services/ai_service.dart';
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
    'Ye bill itna zyada kyun hai?',
    'Har charge ka matlab samjhao',
    'Agle mahine bachat kaise karun?',
    'Late pay kiya to kitna lagega?',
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
    final scheme = Theme.of(context).colorScheme;
    final dir = textDirFor(widget.bill.language);

    return Scaffold(
      appBar: AppBar(title: Text('${widget.bill.company} - AI se poocho')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              children: [
                const _Bubble(
                  fromUser: false,
                  text: 'Assalam-o-Alaikum! Is bill ke baare mein kuch bhi '
                      'poocho. Neeche diye sawal bhi try kar sakte ho.',
                ),
                if (_messages.isEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final s in _suggestions)
                        ActionChip(label: Text(s), onPressed: () => _send(s)),
                    ],
                  ),
                for (final m in _messages)
                  _Bubble(
                    fromUser: m.fromUser,
                    text: m.text,
                    dir: m.fromUser ? TextDirection.ltr : dir,
                  ),
                if (_thinking)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Row(
                      children: [
                        SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                        SizedBox(width: 8),
                        Text('AI soch raha hai...'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _send,
                      decoration: InputDecoration(
                        hintText: 'Apna sawal likho...',
                        filled: true,
                        fillColor: scheme.surfaceContainerHighest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    onPressed: _thinking ? null : () => _send(_input.text),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final bool fromUser;
  final String text;
  final TextDirection dir;

  const _Bubble({
    required this.fromUser,
    required this.text,
    this.dir = TextDirection.ltr,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        decoration: BoxDecoration(
          color: fromUser ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          text,
          textDirection: dir,
          style: TextStyle(
            color: fromUser ? scheme.onPrimary : scheme.onSurface,
            height: 1.35,
          ),
        ),
      ),
    );
  }
}
