import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/bill.dart';

/// Gemini (Firebase AI Logic) se saari AI wali baat-cheet yahan hoti hai.
class AiService {
  AiService._();
  static final AiService instance = AiService._();

  /// Main model: tez, aur free tier pe 500 requests/din (3.8 Flash pe sirf 20).
  static const String modelName = 'gemini-3.5-flash-lite';

  /// Main model busy (503) ya us ki free limit khatam (429) ho to ye try hota hai.
  /// Har model ki free limit alag hoti hai.
  static const String fallbackModelName = 'gemini-3.8-flash';

  /// Lite model pe thinking setting nahi bhejte (wo waise hi kam sochta hai).
  static ThinkingConfig? _thinkingFor(String model) => model.contains('lite')
      ? null
      : ThinkingConfig.withThinkingLevel(ThinkingLevel.low);

  /// App Check ke saath. Har request ke liye naya (limited-use) token.
  FirebaseAI get _ai => FirebaseAI.googleAI(useLimitedUseAppCheckTokens: true);

  static const Map<String, String> languageNames = {
    'roman': 'Roman Urdu (Urdu written in English letters, e.g. '
        '"Is mahine aapka bill zyada aaya kyunke units barh gaye")',
    'urdu': 'Urdu in Urdu script (اردو)',
    'english': 'simple, easy English',
  };

  // ---------------- 1) Bill ki photo -> structured JSON ----------------

  /// AI ko batate hain ke jawab bilkul isi shape ka JSON ho (structured output).
  static final Schema _billSchema = Schema.object(
    properties: {
      'isBill': Schema.boolean(
          description: 'true only if the image is a utility bill'),
      'company': Schema.string(
          description: 'Company as printed, e.g. K-Electric, SSGC, KWSC, PTCL',
          nullable: true),
      'billType': Schema.enumString(
          enumValues: ['electricity', 'gas', 'water', 'internet', 'other']),
      'billMonth':
          Schema.string(description: 'Billing month, YYYY-MM', nullable: true),
      'units': Schema.number(
          description: 'Units consumed in this billing month', nullable: true),
      'unitLabel': Schema.string(
          description: 'Name of the unit, e.g. units, kWh, hm3, MMBTU',
          nullable: true),
      'amountDue': Schema.number(
          description: 'Amount payable within due date, PKR', nullable: true),
      'amountAfterDueDate': Schema.number(
          description: 'Amount payable after due date, PKR', nullable: true),
      'dueDate': Schema.string(description: 'YYYY-MM-DD', nullable: true),
      'charges': Schema.array(
        description: 'Each charge line printed on the bill',
        items: Schema.object(properties: {
          'name': Schema.string(description: 'Charge name as printed'),
          'amount': Schema.number(description: 'PKR', nullable: true),
          'explanation': Schema.string(
              description: 'One short line: what this charge means'),
        }),
      ),
      'history': Schema.array(
        description: 'Month-wise history table printed on the bill, '
            'oldest first. Empty if the bill has no history table.',
        items: Schema.object(properties: {
          'month': Schema.string(description: 'YYYY-MM'),
          'units': Schema.number(),
          'amount': Schema.number(nullable: true),
        }),
      ),
      'summary': Schema.string(
          description: '2-3 short sentences: the bill in plain words'),
      'reasons': Schema.array(
          description: 'Why the bill is this amount / changed',
          items: Schema.string()),
      'tips': Schema.array(
          description: '3 to 5 practical money-saving tips',
          items: Schema.string()),
      'warnings': Schema.array(
          description: 'Urgent things: arrears, late surcharge, notices',
          items: Schema.string()),
    },
    propertyOrdering: [
      'isBill', 'company', 'billType', 'billMonth', 'units', 'unitLabel',
      'amountDue', 'amountAfterDueDate', 'dueDate', 'charges', 'history',
      'summary', 'reasons', 'tips', 'warnings',
    ],
  );

  String _analyzePrompt(String language) {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return '''
You are "Bill Samjho", a helper that explains Pakistani utility bills
(K-Electric, SSGC, KWSC, PTCL and others) to ordinary families in Karachi.
Today's date is $today.

Read the attached bill photo carefully and fill the JSON.

Rules:
- Copy numbers exactly as printed. NEVER invent a value. If something is not
  visible or unclear, use null (or an empty list).
- Amounts are PKR, plain numbers without commas or "Rs".
- Dates as YYYY-MM-DD, months as YYYY-MM.
- history: copy the month-wise consumption table if the bill has one.
- reasons: explain why the bill is this amount. Compare with previous months
  from the history if available. Mention slab, FPA (fuel price adjustment),
  taxes, arrears or late surcharge ONLY if they appear on the bill.
- tips: 3-5 practical, specific saving tips for a Karachi household based on
  this consumption. If you estimate a saving, clearly say it is an estimate.
- warnings: urgent things only (arrears, disconnection notice, due date very
  close or passed, late payment surcharge). Empty list if none.
- If the photo is NOT a utility bill, set isBill=false and leave the rest
  null or empty.
- Write summary, reasons, tips, warnings and every charge explanation in
  ${languageNames[language] ?? languageNames['roman']}.
  Short, simple sentences - like explaining to your mother.
''';
  }

  Future<Bill> analyzeBill(
    Uint8List imageBytes, {
    required String mimeType,
    required String language,
  }) async {
    final prompt = [
      Content.multi([
        TextPart(_analyzePrompt(language)),
        InlineDataPart(mimeType, imageBytes),
      ]),
    ];

    final response = await _withRetry((model) => _ai
        .generativeModel(
          model: model,
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
            responseSchema: _billSchema,
            // Bill parhna "nikaalne" ka kaam hai, lamba sochne ki zaroorat nahi.
            // Kam thinking = jaldi jawab = timeout (503) ka khatra kam.
            thinkingConfig: _thinkingFor(model),
          ),
        )
        .generateContent(prompt));

    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw const AiFailure('The AI sent an empty reply. Please try again.');
    }
    Object? decoded;
    try {
      decoded = jsonDecode(_stripCodeFence(text));
    } on FormatException {
      decoded = null;
    }
    if (decoded is! Map) {
      throw const AiFailure('Could not read the AI reply. Please try again.');
    }
    return Bill.fromJson(Map<String, dynamic>.from(decoded),
        language: language);
  }

  // ---------------- 2) Bill ke baare mein chat ----------------

  /// Bill ka data system instruction mein de dete hain, phir user jo marzi poochay.
  ChatSession startBillChat(Bill bill) {
    final lang = languageNames[bill.language] ?? languageNames['roman'];
    final model = _ai.generativeModel(
      model: modelName,
      generationConfig: GenerationConfig(thinkingConfig: _thinkingFor(modelName)),
      systemInstruction: Content.system('''
You are "Bill Samjho", a friendly assistant for families in Karachi.
The user is asking about this utility bill (JSON):
${jsonEncode(bill.toJson())}

- Answer in $lang, in at most 5 short sentences or bullet points.
- Use only numbers from the bill data. If you estimate something, say so.
- Give practical saving advice when it helps.
- If the question is not about bills, utilities or saving money, politely
  bring the conversation back to the bill.
'''),
    );
    return model.startChat();
  }

  Future<String> ask(ChatSession chat, String question) async {
    GenerateContentResponse response;
    try {
      response = await chat.sendMessage(Content.text(question));
    } catch (e) {
      if (!_isBusy(e)) rethrow;
      // Server busy: 2 second ruk kar ek dafa aur.
      await Future<void>.delayed(const Duration(seconds: 2));
      response = await chat.sendMessage(Content.text(question));
    }
    final text = response.text?.trim();
    if (text == null || text.isEmpty) {
      throw const AiFailure('The AI sent an empty reply. Ask again.');
    }
    return text;
  }

  // ---------------- helpers ----------------

  /// 503 / overloaded / timeout jaisi "thori der baad try karo" wali errors.
  static bool _isBusy(Object e) {
    final m = e.toString().toLowerCase();
    return m.contains('503') ||
        m.contains('unavailable') ||
        m.contains('deadline') ||
        m.contains('overloaded');
  }

  /// Free limit khatam (429 / quota).
  static bool _isQuota(Object e) {
    if (e is QuotaExceeded) return true;
    final m = e.toString().toLowerCase();
    return m.contains('429') ||
        m.contains('quota') ||
        m.contains('resource_exhausted');
  }

  /// Server busy ya limit khatam ho to khud doosre model pe koshish.
  Future<T> _withRetry<T>(Future<T> Function(String model) run) async {
    const attempts = [modelName, fallbackModelName];
    for (var i = 0; i < attempts.length; i++) {
      try {
        return await run(attempts[i]);
      } catch (e) {
        final last = i == attempts.length - 1;
        final busy = _isBusy(e);
        if (last || !(busy || _isQuota(e))) rethrow;
        if (busy) await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
    throw const AiFailure('The AI server is busy. Please try again.');
  }

  static String _stripCodeFence(String s) {
    var t = s.trim();
    if (t.startsWith('```')) {
      t = t.replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '');
      t = t.replaceFirst(RegExp(r'\s*```$'), '');
    }
    return t;
  }

  /// Error ko user ke samajhne wale message mein badalta hai.
  static String friendlyError(Object e) {
    if (e is AiFailure) return e.message;
    final msg = e.toString();
    if (_isBusy(e)) {
      return 'The AI server is busy right now. Wait a few seconds and tap '
          '"Explain my bill" again.';
    }
    if (msg.contains('App Check')) {
      return 'App Check blocked this request. Register your debug token in '
          'Firebase console (App Check → Apps → Manage debug tokens) and '
          'restart the app.';
    }
    if (_isQuota(e)) {
      if (msg.contains('PerDay') || msg.contains('per day')) {
        return "Today's free AI limit is used up. It resets daily around "
            '1 PM Pakistan time.';
      }
      return 'Too many requests in one minute. Wait a minute and try again.';
    }
    if (e is ServiceApiNotEnabled) {
      return 'Turn on AI Logic (Gemini Developer API) in Firebase console.';
    }
    if (e is InvalidApiKey) {
      return 'The Firebase API key is invalid. Run "flutterfire configure" again.';
    }
    if (e is FirebaseAIException) return 'AI error: ${e.message}';
    if (msg.contains('SocketException') ||
        msg.contains('Failed host lookup') ||
        msg.contains('XMLHttpRequest')) {
      return 'No internet connection. Check your network and try again.';
    }
    return 'Something went wrong: $msg';
  }
}

class AiFailure implements Exception {
  final String message;
  const AiFailure(this.message);
  @override
  String toString() => message;
}
