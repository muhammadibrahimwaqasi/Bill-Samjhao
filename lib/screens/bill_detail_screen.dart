import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/bill.dart';
import '../services/bill_repository.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/reminder.dart';
import '../widgets/bar_trend_chart.dart';
import '../widgets/due_meter.dart';
import 'chat_screen.dart';

/// AI ka result: amount, last date, "kyun itna aaya", charges, tips, chart.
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
      _toast('Bill saved');
    } catch (e) {
      if (mounted) _toast('Could not save the bill: $e');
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
        title: const Text('Delete this bill?'),
        content: const Text('It will be removed from your bill history.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  minimumSize: const Size(0, 44)),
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
      if (mounted) _toast('Could not delete the bill: $e');
    }
  }

  Future<void> _open(Uri? uri) async {
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) _toast('Could not open the link');
  }

  Future<void> _remind() async {
    try {
      final ok = await addBillReminder(_bill);
      if (!ok && mounted) _toast('Could not open a calendar app');
    } catch (_) {
      if (mounted) _toast('Could not open a calendar app');
    }
  }

  void _openChat() => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => ChatScreen(bill: _bill)));

  @override
  Widget build(BuildContext context) {
    final b = _bill;
    final canRemind = reminderPlan(b) != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(b.company),
        actions: [
          if (_saved && b.id != null)
            IconButton(
              tooltip: 'Delete bill',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: Constrained(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              _Hero(bill: b),
              const SizedBox(height: 12),

              // ---------- Actions ----------
              Panel(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    _Action(
                      icon: _saved
                          ? Icons.check_circle_rounded
                          : Icons.bookmark_add_rounded,
                      label: _saved ? 'Saved' : 'Save',
                      busy: _saving,
                      onTap: (_saved || _saving) ? null : _save,
                    ),
                    _Action(
                      icon: Icons.forum_rounded,
                      label: 'Ask AI',
                      highlight: true,
                      onTap: _openChat,
                    ),
                    _Action(
                      icon: Icons.alarm_add_rounded,
                      label: 'Remind me',
                      onTap: canRemind ? _remind : null,
                    ),
                    _Action(
                      icon: Icons.ios_share_rounded,
                      label: 'Share',
                      onTap: () => _open(whatsappShareUri(b)),
                    ),
                  ],
                ),
              ),

              // ---------- Warnings ----------
              if (b.warnings.isNotEmpty) ...[
                const SizedBox(height: 14),
                Panel(
                  color: AppColors.dangerSoft,
                  borderColor: const Color(0xFFF5C2C2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded,
                              color: AppColors.danger),
                          const SizedBox(width: 8),
                          Text('Needs attention',
                              style: AppText.font(
                                  size: 16,
                                  weight: FontWeight.w700,
                                  color: AppColors.danger)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final w in b.warnings)
                        _Point(text: w, language: b.language),
                    ],
                  ),
                ),
              ],

              // ---------- Summary ----------
              if (b.summary.isNotEmpty)
                Section(
                  title: 'In short',
                  icon: Icons.auto_awesome_rounded,
                  child: AiText(b.summary, language: b.language, size: 17),
                ),

              // ---------- Why ----------
              if (b.reasons.isNotEmpty)
                Section(
                  title: 'Why this amount',
                  icon: Icons.help_outline_rounded,
                  child: Column(
                    children: [
                      for (final r in b.reasons)
                        _Point(text: r, language: b.language),
                    ],
                  ),
                ),

              // ---------- Usage history ----------
              if (b.history.length >= 2)
                Section(
                  title: 'Usage history',
                  icon: Icons.bar_chart_rounded,
                  child: BarTrendChart(
                    labels: b.history.map((h) => h.month).toList(),
                    values: b.history.map((h) => h.units ?? 0).toList(),
                    valueText: (v) => '${formatNum(v)} ${b.unitLabel}',
                  ),
                ),

              // ---------- Charges ----------
              if (b.charges.isNotEmpty)
                Section(
                  title: 'Charges on this bill',
                  icon: Icons.receipt_long_rounded,
                  child: Column(
                    children: [
                      for (final c in b.charges) ...[
                        _ChargeRow(charge: c, language: b.language),
                        const Divider(),
                      ],
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text('Amount due',
                                  style: AppText.font(
                                      size: 16,
                                      weight: FontWeight.w700,
                                      color: AppColors.ink)),
                            ),
                            Text(formatRs(b.amountDue),
                                style: AppText.font(
                                    size: 16,
                                    weight: FontWeight.w800,
                                    color: AppColors.ink)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              // ---------- Tips ----------
              if (b.tips.isNotEmpty)
                Section(
                  title: 'Ways to save',
                  icon: Icons.lightbulb_outline_rounded,
                  child: Column(
                    children: [
                      for (final t in b.tips)
                        _Point(
                          text: t,
                          language: b.language,
                          icon: Icons.eco_rounded,
                        ),
                    ],
                  ),
                ),

              const SizedBox(height: 18),
              Text(
                'AI can make mistakes. Check the amount and due date on the '
                'paper bill before you pay.',
                textAlign: TextAlign.center,
                style: AppText.font(size: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _Hero extends StatelessWidget {
  final Bill bill;
  const _Hero({required this.bill});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(billIcon(bill.billType), color: AppColors.volt, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${billTypeLabel(bill.billType)}, '
                  '${formatMonth(bill.billMonth, long: true)}',
                  style: AppText.font(
                      size: 15,
                      weight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.85)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Amount due',
              style: AppText.font(
                  size: 14, color: Colors.white.withValues(alpha: 0.7))),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRs(bill.amountDue),
              style: AppText.font(
                size: 50,
                weight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -1.8,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 18),
          DueMeter(dueDate: bill.dueDate),
          if (bill.units != null || bill.amountAfterDueDate != null) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                if (bill.units != null)
                  Expanded(
                    child: _HeroStat(
                      value: formatNum(bill.units),
                      label: bill.unitLabel,
                    ),
                  ),
                if (bill.units != null && bill.amountAfterDueDate != null)
                  const SizedBox(width: 10),
                if (bill.amountAfterDueDate != null)
                  Expanded(
                    child: _HeroStat(
                      value: formatRs(bill.amountAfterDueDate),
                      label: 'after due date',
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String value;
  final String label;
  const _HeroStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.font(
                    size: 18, weight: FontWeight.w700, color: Colors.white)),
            Text(label,
                style: AppText.font(
                    size: 13, color: Colors.white.withValues(alpha: 0.7))),
          ],
        ),
      );
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool highlight;
  final bool busy;

  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlight = false,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final bg = highlight ? AppColors.volt : AppColors.paper;
    final fg = enabled || busy ? AppColors.ink : AppColors.muted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: busy
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(icon, color: fg),
              ),
              const SizedBox(height: 6),
              Text(label,
                  style: AppText.font(
                      size: 13, weight: FontWeight.w600, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ek bullet point (reasons, tips, warnings). Urdu ho to right-to-left.
class _Point extends StatelessWidget {
  final String text;
  final String language;
  final IconData? icon;

  const _Point({required this.text, required this.language, this.icon});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: textDirFor(language),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: icon != null
                  ? Icon(icon, size: 18, color: AppColors.inkSoft)
                  : Container(
                      width: 4,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppColors.volt,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(child: AiText(text, language: language)),
          ],
        ),
      ),
    );
  }
}

class _ChargeRow extends StatelessWidget {
  final ChargeItem charge;
  final String language;
  const _ChargeRow({required this.charge, required this.language});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(charge.name,
                    style: AppText.font(
                        size: 15,
                        weight: FontWeight.w600,
                        color: AppColors.ink)),
                if (charge.explanation.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  SizedBox(
                    width: double.infinity,
                    child: AiText(charge.explanation,
                        language: language, size: 13, color: AppColors.muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 14),
          Text(formatRs(charge.amount),
              style: AppText.font(
                  size: 15, weight: FontWeight.w600, color: AppColors.ink)),
        ],
      ),
    );
  }
}
