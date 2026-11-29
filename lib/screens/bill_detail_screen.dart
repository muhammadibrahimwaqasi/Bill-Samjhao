import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/bill.dart';
import '../services/bill_repository.dart';
import '../utils/format.dart';
import '../widgets/bar_trend_chart.dart';
import 'chat_screen.dart';

/// AI ka result: amount, last date, "kyun zyada aaya", charges, tips, chart.
class BillDetailScreen extends StatefulWidget {
  final Bill bill;
  final bool saved;

  const BillDetailScreen({super.key, required this.bill, required this.saved});

  @override
  State<BillDetailScreen> createState() => _BillDetailScreenState();
}

class _BillDetailScreenState extends State<BillDetailScreen> {
  late Bill _bill = widget.bill;
  late bool _saved = widget.saved;
  bool _saving = false;

  void _toast(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final saved = await BillRepository.instance.save(_bill);
      if (!mounted) return;
      setState(() {
        _bill = saved;
        _saved = true;
      });
      _toast('Bill save ho gaya');
    } catch (e) {
      if (mounted) _toast('Save nahi hua: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final id = _bill.id;
    if (id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bill delete karein?'),
        content: const Text('Ye bill history se hat jayega.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Nahi')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await BillRepository.instance.delete(id);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) _toast('Delete nahi hua: $e');
    }
  }

  Future<void> _open(Uri? uri) async {
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) _toast('Link nahi khul saka');
  }

  void _openChat() {
    Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ChatScreen(bill: _bill)));
  }

  @override
  Widget build(BuildContext context) {
    final b = _bill;
    final dir = textDirFor(b.language);

    return Scaffold(
      appBar: AppBar(
        title: Text(b.company),
        actions: [
          if (_saved && b.id != null)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _HeaderCard(bill: b),
          const SizedBox(height: 8),

          // ---------- Buttons ----------
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!_saved)
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_alt),
                  label: const Text('Save karo'),
                ),
              FilledButton.tonalIcon(
                onPressed: _openChat,
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('AI se poocho'),
              ),
              if (calendarReminderUri(b) != null)
                OutlinedButton.icon(
                  onPressed: () => _open(calendarReminderUri(b)),
                  icon: const Icon(Icons.alarm_add),
                  label: const Text('Reminder lagao'),
                ),
              OutlinedButton.icon(
                onPressed: () => _open(whatsappShareUri(b)),
                icon: const Icon(Icons.share),
                label: const Text('WhatsApp'),
              ),
            ],
          ),

          // ---------- Warnings ----------
          if (b.warnings.isNotEmpty)
            _Section(
              icon: Icons.warning_amber_rounded,
              title: 'Dhyan dein!',
              color: Theme.of(context).colorScheme.errorContainer,
              child: _Bullets(items: b.warnings, dir: dir),
            ),

          // ---------- Summary ----------
          if (b.summary.isNotEmpty)
            _Section(
              icon: Icons.auto_awesome,
              title: 'Seedhi baat',
              child: Text(b.summary,
                  textDirection: dir, style: const TextStyle(height: 1.4)),
            ),

          // ---------- Kyun ----------
          if (b.reasons.isNotEmpty)
            _Section(
              icon: Icons.help_outline,
              title: 'Bill itna kyun aaya?',
              child: _Bullets(items: b.reasons, dir: dir),
            ),

          // ---------- History chart ----------
          if (b.history.length >= 2)
            _Section(
              icon: Icons.bar_chart,
              title: 'Pichle mahinon ke ${b.unitLabel}',
              child: BarTrendChart(
                labels: b.history.map((h) => h.month).toList(),
                values: b.history.map((h) => h.units ?? 0).toList(),
                valueText: (v) => '${formatNum(v)} ${b.unitLabel}',
              ),
            ),

          // ---------- Charges ----------
          if (b.charges.isNotEmpty)
            _Section(
              icon: Icons.receipt_long,
              title: 'Bill mein kya kya laga',
              child: Column(
                children: [
                  for (final c in b.charges)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                if (c.explanation.isNotEmpty)
                                  Text(
                                    c.explanation,
                                    textDirection: dir,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(formatRs(c.amount)),
                        ],
                      ),
                    ),
                ],
              ),
            ),

          // ---------- Tips ----------
          if (b.tips.isNotEmpty)
            _Section(
              icon: Icons.lightbulb_outline,
              title: 'Bachat ke tips',
              child: _Bullets(items: b.tips, dir: dir),
            ),

          const SizedBox(height: 12),
          Text(
            'AI ghalti kar sakta hai. Asal amount aur date hamesha bill par '
            'check kar lein.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final Bill bill;
  const _HeaderCard({required this.bill});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final days = daysLeft(bill.dueDate);
    final urgent = days != null && days <= 2;

    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(billIcon(bill.billType), color: scheme.onPrimaryContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${bill.company}  ${formatMonth(bill.billMonth)}',
                    style: text.titleMedium
                        ?.copyWith(color: scheme.onPrimaryContainer),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              formatRs(bill.amountDue),
              style: text.displaySmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: scheme.onPrimaryContainer,
              ),
            ),
            Text('Last date tak jama karwana hai',
                style: TextStyle(color: scheme.onPrimaryContainer)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (bill.dueDate != null)
                  Chip(
                    avatar: Icon(Icons.event,
                        size: 18, color: urgent ? scheme.error : null),
                    label: Text(
                        '${formatDate(bill.dueDate)} • ${dueText(bill.dueDate)}'),
                  ),
                if (bill.units != null)
                  Chip(
                    avatar: const Icon(Icons.speed, size: 18),
                    label: Text('${formatNum(bill.units)} ${bill.unitLabel}'),
                  ),
                if (bill.amountAfterDueDate != null)
                  Chip(
                    avatar: const Icon(Icons.trending_up, size: 18),
                    label: Text(
                        'Baad mein: ${formatRs(bill.amountAfterDueDate)}'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;
  final Color? color;

  const _Section({
    required this.icon,
    required this.title,
    required this.child,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: color ?? scheme.surfaceContainerHighest,
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _Bullets extends StatelessWidget {
  final List<String> items;
  final TextDirection dir;

  const _Bullets({required this.items, required this.dir});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text('•  $item',
                textDirection: dir, style: const TextStyle(height: 1.4)),
          ),
      ],
    );
  }
}
