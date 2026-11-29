import 'package:flutter/material.dart';

import '../models/bill.dart';
import '../services/bill_repository.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/bar_trend_chart.dart';
import '../widgets/due_meter.dart';
import 'bill_detail_screen.dart';
import 'scan_screen.dart';

/// Pehli screen: sab se naya bill (hero), bijli ka kharcha (chart), baqi bills.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<void> _signIn = BillRepository.instance.ensureSignedIn();
  Stream<List<Bill>>? _bills; // login ke baad ek hi dafa banta hai

  void _openScan() => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const ScanScreen()));

  void _openBill(Bill bill) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => BillDetailScreen(bill: bill, saved: true),
      ));

  Widget _page({required Widget body, bool showScan = true}) => Scaffold(
        body: SafeArea(child: Constrained(child: body)),
        floatingActionButton: showScan
            ? FloatingActionButton.extended(
                onPressed: _openScan,
                backgroundColor: AppColors.volt,
                foregroundColor: AppColors.ink,
                elevation: 2,
                icon: const Icon(Icons.document_scanner_rounded),
                label: Text('Scan a bill',
                    style: AppText.font(size: 16, weight: FontWeight.w700)),
              )
            : null,
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _signIn,
      builder: (context, auth) {
        if (auth.connectionState != ConnectionState.done) {
          return _page(
              showScan: false,
              body: const Center(child: CircularProgressIndicator()));
        }
        if (auth.hasError) {
          return _page(
            showScan: false,
            body: _ErrorState(
              title: 'Could not sign in',
              body: 'Check your internet connection. In Firebase console, '
                  'Authentication → Sign-in method → Anonymous must be on.',
              details: '${auth.error}',
              onRetry: () => setState(() {
                _signIn = BillRepository.instance.ensureSignedIn();
              }),
            ),
          );
        }

        _bills ??= BillRepository.instance.watchBills();
        return StreamBuilder<List<Bill>>(
          stream: _bills,
          builder: (context, snap) {
            if (snap.hasError) {
              return _page(
                body: _ErrorState(
                  title: 'Could not load your bills',
                  body: 'If this says "permission-denied", publish the rules '
                      'from firestore.rules in Firebase console.',
                  details: '${snap.error}',
                ),
              );
            }
            if (!snap.hasData) {
              return _page(
                  body: const Center(child: CircularProgressIndicator()));
            }
            final bills = snap.data!;
            return _page(
              body: bills.isEmpty
                  ? _EmptyState(onScan: _openScan)
                  : _BillsView(bills: bills, onOpen: _openBill),
              showScan: bills.isNotEmpty,
            );
          },
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 18),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset('assets/brand/app_icon.png',
                  width: 52, height: 52),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bill Samjho',
                      style: AppText.font(
                          size: 28,
                          weight: FontWeight.w800,
                          color: AppColors.ink,
                          letterSpacing: -0.8,
                          height: 1.1)),
                  Text('Your utility bills, in plain words.',
                      style: AppText.font(size: 14, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _BillsView extends StatelessWidget {
  final List<Bill> bills;
  final void Function(Bill) onOpen;

  const _BillsView({required this.bills, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final latest = bills.first; // createdAt ke hisaab se sab se naya

    // Chart: sirf bijli ke bills, purane se naye, aakhri 6 mahine.
    final electric = bills
        .where((b) =>
            b.billType == 'electricity' &&
            b.billMonth != null &&
            b.amountDue != null)
        .toList()
      ..sort((a, b) => a.billMonth!.compareTo(b.billMonth!));
    final lastSix =
        electric.length > 6 ? electric.sublist(electric.length - 6) : electric;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
      children: [
        const _Header(),
        _LatestBillHero(bill: latest, onTap: () => onOpen(latest)),
        if (lastSix.length >= 2) ...[
          const SizedBox(height: 14),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Electricity spending',
                    style: AppText.font(
                        size: 17,
                        weight: FontWeight.w700,
                        color: AppColors.ink)),
                Text('Amount due, last ${lastSix.length} bills',
                    style: AppText.font(size: 13, color: AppColors.muted)),
                const SizedBox(height: 16),
                BarTrendChart(
                  labels: lastSix.map((b) => b.billMonth!).toList(),
                  values: lastSix.map((b) => b.amountDue!).toList(),
                  valueText: formatRs,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text('All bills',
              style: AppText.font(
                  size: 17, weight: FontWeight.w700, color: AppColors.ink)),
        ),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < bills.length; i++) ...[
                if (i > 0) const Divider(indent: 72),
                _BillRow(bill: bills[i], onTap: () => onOpen(bills[i])),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Sab se naya bill — app ka "hero".
class _LatestBillHero extends StatelessWidget {
  final Bill bill;
  final VoidCallback onTap;
  const _LatestBillHero({required this.bill, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.ink,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.volt,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(billIcon(bill.billType),
                        size: 22, color: AppColors.ink),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${bill.company}, ${formatMonth(bill.billMonth, long: true)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.font(
                          size: 15,
                          weight: FontWeight.w600,
                          color: Colors.white),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: Colors.white.withValues(alpha: 0.6)),
                ],
              ),
              const SizedBox(height: 22),
              Text('Latest bill',
                  style: AppText.font(
                      size: 14, color: Colors.white.withValues(alpha: 0.7))),
              Text(
                formatRs(bill.amountDue),
                style: AppText.font(
                  size: 46,
                  weight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -1.5,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 18),
              DueMeter(dueDate: bill.dueDate),
            ],
          ),
        ),
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  final Bill bill;
  final VoidCallback onTap;
  const _BillRow({required this.bill, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final days = daysLeft(bill.dueDate);
    final overdue = days != null && days < 0;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(billIcon(bill.billType), color: AppColors.inkSoft),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(bill.company,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.font(
                          size: 16,
                          weight: FontWeight.w600,
                          color: AppColors.ink)),
                  Text(formatMonth(bill.billMonth, long: true),
                      style: AppText.font(size: 13, color: AppColors.muted)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(formatRs(bill.amountDue),
                    style: AppText.font(
                        size: 16,
                        weight: FontWeight.w700,
                        color: AppColors.ink)),
                Text(
                  dueText(bill.dueDate),
                  style: AppText.font(
                    size: 12,
                    weight: overdue ? FontWeight.w600 : FontWeight.w400,
                    color: overdue ? AppColors.danger : AppColors.muted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onScan;
  const _EmptyState({required this.onScan});

  @override
  Widget build(BuildContext context) {
    const steps = [
      ('Take a photo of your bill',
          'K-Electric, SSGC, water or internet. Keep the whole bill in frame.'),
      ('AI reads every line',
          'Amount, due date, units, taxes and the usage history table.'),
      ('Get it explained',
          'Why it costs this much, what each charge means, and how to save.'),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        const _Header(),
        Container(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.bolt_rounded, color: AppColors.volt, size: 34),
              const SizedBox(height: 12),
              Text('Why is this bill so high?',
                  style: AppText.font(
                      size: 28,
                      weight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.15,
                      letterSpacing: -0.6)),
              const SizedBox(height: 10),
              Text(
                'Scan your bill and get a straight answer, in English, '
                'Roman Urdu or Urdu.',
                style: AppText.font(
                    size: 15,
                    color: Colors.white.withValues(alpha: 0.8),
                    height: 1.45),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.volt,
                    foregroundColor: AppColors.ink,
                  ),
                  onPressed: onScan,
                  icon: const Icon(Icons.document_scanner_rounded),
                  label: const Text('Scan your first bill'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          child: Column(
            children: [
              for (var i = 0; i < steps.length; i++)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.paper,
                          shape: BoxShape.circle,
                        ),
                        child: Text('${i + 1}',
                            style: AppText.font(
                                size: 14,
                                weight: FontWeight.w700,
                                color: AppColors.ink)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(steps[i].$1,
                                style: AppText.font(
                                    size: 15,
                                    weight: FontWeight.w700,
                                    color: AppColors.ink)),
                            const SizedBox(height: 2),
                            Text(steps[i].$2,
                                style: AppText.font(
                                    size: 14,
                                    color: AppColors.muted,
                                    height: 1.4)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String title;
  final String body;
  final String details;
  final VoidCallback? onRetry;

  const _ErrorState({
    required this.title,
    required this.body,
    required this.details,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const _Header(),
          Panel(
            color: AppColors.dangerSoft,
            borderColor: const Color(0xFFF5C2C2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppText.font(
                        size: 18,
                        weight: FontWeight.w700,
                        color: AppColors.danger)),
                const SizedBox(height: 6),
                Text(body,
                    style: AppText.font(
                        size: 15, color: AppColors.ink, height: 1.4)),
                const SizedBox(height: 10),
                SelectableText(details,
                    style: AppText.font(size: 12, color: AppColors.muted)),
                if (onRetry != null) ...[
                  const SizedBox(height: 14),
                  FilledButton(
                      onPressed: onRetry, child: const Text('Try again')),
                ],
              ],
            ),
          ),
        ],
      );
}
