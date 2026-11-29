import 'package:flutter/material.dart';

import '../models/bill.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const _monthsLong = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// 12345.6 -> "Rs 12,346"
String formatRs(double? value) {
  if (value == null) return '—';
  final n = value.round();
  final digits = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  return 'Rs ${n < 0 ? '-' : ''}$buf';
}

/// 320.0 -> "320", 12.5 -> "12.5"
String formatNum(double? value) {
  if (value == null) return '—';
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);
}

DateTime? parseDate(String? ymd) =>
    ymd == null ? null : DateTime.tryParse(ymd);

/// "2026-12-15" -> "15 Dec 2026"
String formatDate(String? ymd) {
  final d = parseDate(ymd);
  if (d == null) return ymd ?? '—';
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

/// "2026-11" -> "Nov 2026" | long: "November 2026" | short: "Nov\n26" (chart)
String formatMonth(String? ym, {bool short = false, bool long = false}) {
  if (ym == null) return '';
  final parts = ym.split('-');
  if (parts.length < 2) return ym;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  if (year == null || month == null || month < 1 || month > 12) return ym;
  if (short) return '${_months[month - 1]}\n${year.toString().substring(2)}';
  if (long) return '${_monthsLong[month - 1]} $year';
  return '${_months[month - 1]} $year';
}

/// Last date mein kitne din baqi hain (aaj = 0, guzar gayi = negative).
int? daysLeft(String? ymd) {
  final d = parseDate(ymd);
  if (d == null) return null;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return DateTime(d.year, d.month, d.day).difference(today).inDays;
}

String dueText(String? ymd) {
  final days = daysLeft(ymd);
  if (days == null) return 'No due date found';
  if (days < 0) {
    return 'Overdue by ${-days} ${-days == 1 ? 'day' : 'days'}';
  }
  if (days == 0) return 'Due today';
  if (days == 1) return 'Due tomorrow';
  return '$days days left';
}

/// Due-date meter ke liye 0..1 — 30 din ka billing cycle maan kar.
double dueProgress(String? ymd) {
  final days = daysLeft(ymd);
  if (days == null) return 0;
  if (days <= 0) return 1;
  return (1 - days / 30).clamp(0.05, 1.0).toDouble();
}

String billTypeLabel(String type) => switch (type) {
      'electricity' => 'Electricity',
      'gas' => 'Gas',
      'water' => 'Water',
      'internet' => 'Internet',
      _ => 'Utility',
    };

IconData billIcon(String type) => switch (type) {
      'electricity' => Icons.bolt_rounded,
      'gas' => Icons.local_fire_department_rounded,
      'water' => Icons.water_drop_rounded,
      'internet' => Icons.wifi_rounded,
      _ => Icons.receipt_long_rounded,
    };

/// Urdu script ho to text right-to-left dikhana hai.
TextDirection textDirFor(String language) =>
    language == 'urdu' ? TextDirection.rtl : TextDirection.ltr;

/// Google Calendar mein reminder: last date se ek din pehle ka event.
Uri? calendarReminderUri(Bill bill) {
  final due = parseDate(bill.dueDate);
  if (due == null) return null;
  final day = due.subtract(const Duration(days: 1));
  String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}'
      '${d.month.toString().padLeft(2, '0')}'
      '${d.day.toString().padLeft(2, '0')}';
  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': 'Pay ${bill.company} bill (${formatRs(bill.amountDue)})',
    'dates': '${ymd(day)}/${ymd(day.add(const Duration(days: 1)))}',
    'details': 'Due date: ${formatDate(bill.dueDate)}. '
        'After due date: ${formatRs(bill.amountAfterDueDate)}. '
        '(Reminder from Bill Samjho)',
  });
}

/// WhatsApp pe ghar walon ko bill ki summary bhejne ke liye.
Uri whatsappShareUri(Bill bill) {
  final text = StringBuffer()
    ..writeln('*${bill.company} bill, ${formatMonth(bill.billMonth, long: true)}*')
    ..writeln('Amount: ${formatRs(bill.amountDue)}')
    ..writeln('Due date: ${formatDate(bill.dueDate)}')
    ..writeln()
    ..writeln(bill.summary)
    ..writeln()
    ..write('Sent from Bill Samjho');
  return Uri.https('wa.me', '/', {'text': text.toString()});
}
