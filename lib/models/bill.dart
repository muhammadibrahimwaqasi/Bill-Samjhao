/// Ek bill ka poora data: jo AI ne photo se nikala + AI ki explanation.
class Bill {
  final String? id; // Firestore document id (save hone ke baad)
  final bool isBill;
  final String company;
  final String billType; // electricity | gas | water | internet | other
  final String? billMonth; // YYYY-MM
  final double? units;
  final String unitLabel;
  final double? amountDue;
  final double? amountAfterDueDate;
  final String? dueDate; // YYYY-MM-DD
  final List<ChargeItem> charges;
  final List<HistoryPoint> history;
  final String summary;
  final List<String> reasons;
  final List<String> tips;
  final List<String> warnings;
  final String language; // roman | urdu | english
  final DateTime? createdAt;

  const Bill({
    this.id,
    required this.isBill,
    required this.company,
    required this.billType,
    this.billMonth,
    this.units,
    this.unitLabel = 'units',
    this.amountDue,
    this.amountAfterDueDate,
    this.dueDate,
    this.charges = const [],
    this.history = const [],
    this.summary = '',
    this.reasons = const [],
    this.tips = const [],
    this.warnings = const [],
    this.language = 'roman',
    this.createdAt,
  });

  factory Bill.fromJson(
    Map<String, dynamic> json, {
    String? id,
    String? language,
    DateTime? createdAt,
  }) {
    final type = _str(json['billType']) ?? 'other';
    return Bill(
      id: id,
      isBill: json['isBill'] == true || json['isBill'] == 'true',
      company: _str(json['company']) ?? 'Bill',
      billType: _billTypes.contains(type) ? type : 'other',
      billMonth: _str(json['billMonth']),
      units: _num(json['units']),
      unitLabel: _str(json['unitLabel']) ?? 'units',
      amountDue: _num(json['amountDue']),
      amountAfterDueDate: _num(json['amountAfterDueDate']),
      dueDate: _str(json['dueDate']),
      charges: _list(json['charges'])
          .whereType<Map>()
          .map((m) => ChargeItem.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      history: _list(json['history'])
          .whereType<Map>()
          .map((m) => HistoryPoint.fromJson(Map<String, dynamic>.from(m)))
          .where((h) => h.units != null)
          .toList(),
      summary: _str(json['summary']) ?? '',
      reasons: _strings(json['reasons']),
      tips: _strings(json['tips']),
      warnings: _strings(json['warnings']),
      language: language ?? _str(json['language']) ?? 'roman',
      createdAt: createdAt,
    );
  }

  /// Firestore mein save karne ke liye (id aur createdAt repository lagati hai).
  Map<String, dynamic> toJson() => {
        'isBill': isBill,
        'company': company,
        'billType': billType,
        'billMonth': billMonth,
        'units': units,
        'unitLabel': unitLabel,
        'amountDue': amountDue,
        'amountAfterDueDate': amountAfterDueDate,
        'dueDate': dueDate,
        'charges': charges.map((c) => c.toJson()).toList(),
        'history': history.map((h) => h.toJson()).toList(),
        'summary': summary,
        'reasons': reasons,
        'tips': tips,
        'warnings': warnings,
        'language': language,
      };

  Bill copyWith({String? id}) => Bill(
        id: id ?? this.id,
        isBill: isBill,
        company: company,
        billType: billType,
        billMonth: billMonth,
        units: units,
        unitLabel: unitLabel,
        amountDue: amountDue,
        amountAfterDueDate: amountAfterDueDate,
        dueDate: dueDate,
        charges: charges,
        history: history,
        summary: summary,
        reasons: reasons,
        tips: tips,
        warnings: warnings,
        language: language,
        createdAt: createdAt,
      );
}

class ChargeItem {
  final String name;
  final double? amount;
  final String explanation;

  const ChargeItem({required this.name, this.amount, this.explanation = ''});

  factory ChargeItem.fromJson(Map<String, dynamic> json) => ChargeItem(
        name: _str(json['name']) ?? '-',
        amount: _num(json['amount']),
        explanation: _str(json['explanation']) ?? '',
      );

  Map<String, dynamic> toJson() =>
      {'name': name, 'amount': amount, 'explanation': explanation};
}

class HistoryPoint {
  final String month; // YYYY-MM
  final double? units;
  final double? amount;

  const HistoryPoint({required this.month, this.units, this.amount});

  factory HistoryPoint.fromJson(Map<String, dynamic> json) => HistoryPoint(
        month: _str(json['month']) ?? '',
        units: _num(json['units']),
        amount: _num(json['amount']),
      );

  Map<String, dynamic> toJson() =>
      {'month': month, 'units': units, 'amount': amount};
}

// ---------- chhote helpers: AI kabhi number ko "1,250" string bhi bhej deta hai ----------

const _billTypes = ['electricity', 'gas', 'water', 'internet', 'other'];

String? _str(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return (s.isEmpty || s.toLowerCase() == 'null') ? null : s;
}

double? _num(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) {
    return double.tryParse(v.replaceAll(RegExp(r'[^0-9.\-]'), ''));
  }
  return null;
}

List<dynamic> _list(dynamic v) => v is List ? v : const [];

List<String> _strings(dynamic v) =>
    _list(v).map(_str).whereType<String>().toList();
