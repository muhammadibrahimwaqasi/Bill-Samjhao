import 'package:flutter/material.dart';

import '../models/bill.dart';
import '../services/bill_repository.dart';
import '../utils/format.dart';
import '../widgets/bar_trend_chart.dart';
import 'bill_detail_screen.dart';
import 'scan_screen.dart';

/// Pehli screen: saved bills ki list + bijli ke kharche ka chart.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<void> _signIn = BillRepository.instance.ensureSignedIn();
  Stream<List<Bill>>? _bills; // login ke baad ek hi dafa banta hai

  void _openScan() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ScanScreen()));
  }

  void _openBill(Bill bill) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => BillDetailScreen(bill: bill, saved: true),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bill Samjho',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openScan,
        icon: const Icon(Icons.document_scanner_outlined),
        label: const Text('Bill Scan Karo'),
      ),
      body: FutureBuilder<void>(
        future: _signIn,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _Message(
              icon: Icons.wifi_off,
              title: 'Login nahi ho saka',
              body: 'Internet check karo. Firebase console mein '
                  'Authentication > Anonymous bhi ON hona chahiye.\n\n'
                  '${snap.error}',
              action: FilledButton(
                onPressed: () => setState(() {
                  _signIn = BillRepository.instance.ensureSignedIn();
                }),
                child: const Text('Dobara try karo'),
              ),
            );
          }
          _bills ??= BillRepository.instance.watchBills();
          return StreamBuilder<List<Bill>>(
            stream: _bills,
            builder: (context, snap) {
              if (snap.hasError) {
                return _Message(
                  icon: Icons.error_outline,
                  title: 'Bills load nahi huay',
                  body: '${snap.error}',
                );
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final bills = snap.data!;
              if (bills.isEmpty) {
                return const _Message(
                  icon: Icons.receipt_long,
                  title: 'Abhi koi bill save nahi',
                  body: 'Neeche "Bill Scan Karo" dabao, apne bijli ya gas '
                      'ke bill ki photo lo, aur AI usay aasan zabaan '
                      'mein samjha dega.',
                );
              }
              return _BillList(bills: bills, onTap: _openBill);
            },
          );
        },
      ),
    );
  }
}

class _BillList extends StatelessWidget {
  final List<Bill> bills;
  final void Function(Bill) onTap;

  const _BillList({required this.bills, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // Chart: sirf bijli ke bills, purane se naye, aakhri 6 mahine.
    final electric = bills
        .where((b) =>
            b.billType == 'electricity' &&
            b.billMonth != null &&
            b.amountDue != null)
        .toList()
      ..sort((a, b) => a.billMonth!.compareTo(b.billMonth!));
    final lastSix = electric.length > 6
        ? electric.sublist(electric.length - 6)
        : electric;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        if (lastSix.length >= 2)
          Card(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bijli ka kharcha',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  BarTrendChart(
                    labels: lastSix.map((b) => b.billMonth!).toList(),
                    values: lastSix.map((b) => b.amountDue!).toList(),
                    valueText: formatRs,
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 4),
        for (final bill in bills)
          Card(
            child: ListTile(
              leading: CircleAvatar(child: Icon(billIcon(bill.billType))),
              title: Text(
                '${bill.company}  •  ${formatMonth(bill.billMonth)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${formatRs(bill.amountDue)}  •  Last date: '
                '${formatDate(bill.dueDate)}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onTap(bill),
            ),
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(title,
                style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(body, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
