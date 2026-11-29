import 'package:bill_samjho/models/bill.dart';
import 'package:bill_samjho/utils/format.dart';
import 'package:bill_samjho/utils/reminder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Bill.fromJson AI ke messy jawab ko bhi theek parse karta hai', () {
    final bill = Bill.fromJson({
      'isBill': true,
      'company': 'K-Electric',
      'billType': 'electricity',
      'billMonth': '2026-11',
      'units': '320', // string mein number
      'amountDue': 'Rs 12,450', // "Rs" aur comma ke saath
      'amountAfterDueDate': 13100,
      'dueDate': '2026-12-15',
      'charges': [
        {'name': 'Energy Charges', 'amount': 9800, 'explanation': 'Units ka kharcha'},
        {'name': 'FPA', 'amount': null, 'explanation': ''},
      ],
      'history': [
        {'month': '2026-09', 'units': 410},
        {'month': '2026-10', 'units': null}, // bekaar row hat jani chahiye
        {'month': '2026-11', 'units': 320},
      ],
      'summary': 'Is mahine bill kam aaya.',
      'reasons': ['Units kam huay', ''],
      'tips': null,
      'warnings': [],
    }, language: 'roman');

    expect(bill.isBill, isTrue);
    expect(bill.units, 320);
    expect(bill.amountDue, 12450);
    expect(bill.charges.length, 2);
    expect(bill.charges[1].amount, isNull);
    expect(bill.history.length, 2);
    expect(bill.reasons, ['Units kam huay']);
    expect(bill.tips, isEmpty);
    expect(bill.billType, 'electricity');
  });

  test('Ghalat billType "other" ban jata hai', () {
    final bill = Bill.fromJson({'isBill': true, 'billType': 'phone'});
    expect(bill.billType, 'other');
    expect(bill.company, 'Bill');
  });

  test('toJson -> fromJson round trip', () {
    final original = Bill.fromJson({
      'isBill': true,
      'company': 'SSGC',
      'billType': 'gas',
      'amountDue': 2300,
      'tips': ['Geyser ka timer lagao'],
    }, language: 'urdu');
    final copy = Bill.fromJson(original.toJson());
    expect(copy.company, 'SSGC');
    expect(copy.amountDue, 2300);
    expect(copy.tips, ['Geyser ka timer lagao']);
    expect(copy.language, 'urdu');
  });

  test('formatRs commas lagata hai', () {
    expect(formatRs(1234567), 'Rs 1,234,567');
    expect(formatRs(950), 'Rs 950');
    expect(formatRs(null), '—');
  });

  test('formatMonth / formatDate', () {
    expect(formatMonth('2026-11'), 'Nov 2026');
    expect(formatDate('2026-12-15'), '15 Dec 2026');
    expect(formatMonth('garbage'), 'garbage');
  });

  group('reminderPlan', () {
    Bill billDue(String date) =>
        Bill.fromJson({'isBill': true, 'company': 'K-Electric', 'dueDate': date});

    test('last date se ek din pehle subah 10 baje', () {
      final plan = reminderPlan(billDue('2026-12-15'),
          now: DateTime(2026, 12, 1, 9))!;
      expect(plan.start, DateTime(2026, 12, 14, 10));
      expect(plan.end, DateTime(2026, 12, 14, 10, 30));
      expect(plan.title, contains('K-Electric'));
    });

    test('ek din pehle wala waqt guzar gaya ho to agle ghante', () {
      final plan = reminderPlan(billDue('2026-12-15'),
          now: DateTime(2026, 12, 15, 9, 10))!;
      expect(plan.start, DateTime(2026, 12, 15, 10));
    });

    test('last date guzar gayi ho to koi reminder nahi', () {
      expect(
          reminderPlan(billDue('2026-12-15'), now: DateTime(2026, 12, 16, 8)),
          isNull);
    });

    test('due date na ho to koi reminder nahi', () {
      expect(reminderPlan(Bill.fromJson({'isBill': true})), isNull);
    });
  });
}
