import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/bill.dart';
import 'format.dart';

/// Reminder ka waqt aur text.
class ReminderPlan {
  final DateTime start;
  final DateTime end;
  final String title;
  final String details;

  const ReminderPlan({
    required this.start,
    required this.end,
    required this.title,
    required this.details,
  });
}

/// Reminder kab lage:
/// - last date se ek din pehle subah 10 baje
/// - wo waqt guzar chuka ho (aur last date abhi baqi ho) to agle ghante
/// - last date guzar chuki ho to null (button band)
ReminderPlan? reminderPlan(Bill bill, {DateTime? now}) {
  final due = parseDate(bill.dueDate);
  if (due == null) return null;
  final n = now ?? DateTime.now();
  final lastMoment = DateTime(due.year, due.month, due.day, 23, 59);
  if (!lastMoment.isAfter(n)) return null;

  var start = DateTime(due.year, due.month, due.day - 1, 10);
  if (!start.isAfter(n)) {
    final soon = n.add(const Duration(minutes: 30));
    start = DateTime(soon.year, soon.month, soon.day, soon.hour + 1);
    if (start.isAfter(lastMoment)) return null;
  }

  return ReminderPlan(
    start: start,
    end: start.add(const Duration(minutes: 30)),
    title: 'Pay ${bill.company} bill (${formatRs(bill.amountDue)})',
    details: 'Due date: ${formatDate(bill.dueDate)}. '
        'After due date: ${formatRs(bill.amountAfterDueDate)}. '
        '(Reminder from Bill Samjho)',
  );
}

/// Phone ki apni calendar app mein reminder kholta hai.
///
/// Android: system ka "add event" intent. Jo bhi calendar app ho (Google,
/// Samsung, Xiaomi...) wo khulti hai; ek se zyada hon to Android poochta hai.
/// Web / iPhone / koi calendar app na ho: Google Calendar ka link.
Future<bool> addBillReminder(Bill bill) async {
  final plan = reminderPlan(bill);
  if (plan == null) return false;

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    final intent = AndroidIntent(
      action: 'android.intent.action.INSERT',
      data: 'content://com.android.calendar/events',
      arguments: <String, dynamic>{
        'title': plan.title,
        'description': plan.details,
        'beginTime': plan.start.millisecondsSinceEpoch,
        'endTime': plan.end.millisecondsSinceEpoch,
        'allDay': false,
      },
    );
    try {
      await intent.launch();
      return true;
    } catch (_) {
      // Phone mein koi calendar app nahi: neeche Google Calendar link.
    }
  }

  return launchUrl(googleCalendarUri(plan),
      mode: LaunchMode.externalApplication);
}

/// Google Calendar (web) ka "new event" link. Waqt UTC mein (aakhir mein Z).
Uri googleCalendarUri(ReminderPlan plan) {
  String utc(DateTime d) {
    final u = d.toUtc();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${u.year.toString().padLeft(4, '0')}${two(u.month)}${two(u.day)}'
        'T${two(u.hour)}${two(u.minute)}00Z';
  }

  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': plan.title,
    'dates': '${utc(plan.start)}/${utc(plan.end)}',
    'details': plan.details,
  });
}
