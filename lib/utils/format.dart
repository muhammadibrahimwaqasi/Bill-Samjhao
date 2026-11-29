import 'package:flutter/material.dart';

import '../models/bill.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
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

/// "2026-11" -> "Nov 2026" (short: "Nov")
String formatMonth(String? ym, {bool short = false}) {
  if (ym == null) return '';
  final parts = ym.split('-');
  if (parts.length < 2) return ym;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  if (year == null || month == null || month < 1 || month > 12) return ym;
  final name = _months[month - 1];
  if (!short) return '$name $year';
  return '$name\n${year.toString().substring(2)}';
}

/// Last date mein kitne din baqi hain (aaj = 0). Date na ho to null.
int? daysLeft(String? ymd) {
  final d = parseDate(ymd);
  if (d == null) return null;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return DateTime(d.year, d.month, d.day).difference(today).inDays;
}

String dueText(String? ymd) {
  final days = daysLeft(ymd);
  if (days == null) return '';
  if (days < 0) return 'Last date guzar chuki hai!';
  if (days == 0) return 'Aaj last date hai!';
  if (days == 1) return 'Kal last date hai';
  return '$days din baqi';
}

IconData billIcon(String type) => switch (type) {
      'electricity' => Icons.bolt,
      'gas' => Icons.local_fire_department,
      'water' => Icons.water_drop,
      'internet' => Icons.wifi,
      _ => Icons.receipt_long,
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
    'text': '${bill.company} bill - kal last date (${formatRs(bill.amountDue)})',
    'dates': '${ymd(day)}/${ymd(day.add(const Duration(days: 1)))}',
    'details': 'Bill Samjho reminder: ${bill.company} ka bill '
        '${formatDate(bill.dueDate)} tak jama karwana hai. '
        'Baad mein: ${formatRs(bill.amountAfterDueDate)}',
  });
}

/// WhatsApp pe ghar walon ko bill ki summary bhejne ke liye.
Uri whatsappShareUri(Bill bill) {
  final text = StringBuffer()
    ..writeln('*${bill.company} bill* ${formatMonth(bill.billMonth)}')
    ..writeln('Amount: ${formatRs(bill.amountDue)}')
    ..writeln('Last date: ${formatDate(bill.dueDate)}')
    ..writeln()
    ..writeln(bill.summary)
    ..writeln()
    ..write('— Bill Samjho app');
  return Uri.https('wa.me', '/', {'text': text.toString()});
}
