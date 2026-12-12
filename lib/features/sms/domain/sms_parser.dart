import 'package:intl/intl.dart';

import '../../../core/domain/enums.dart';

/// Configuration for one Indian bank / UPI app SMS format. Patterns are kept
/// data-driven so new banks can be added without touching parser logic.
class BankPattern {
  const BankPattern({
    required this.id,
    required this.senderHints,
    this.debitMarkers = const ['debited', 'debit', 'spent', 'paid', 'sent', 'transferred', 'withdrawn'],
    this.creditMarkers = const ['credited', 'credit', 'received', 'deposited', 'refund'],
    this.merchantPatterns = const [],
    this.confidenceBoost = 0.12,
  });

  final String id;
  final List<String> senderHints;
  final List<String> debitMarkers;
  final List<String> creditMarkers;
  final List<RegExp> merchantPatterns;
  final double confidenceBoost;

  bool matchesSender(String sender) {
    final lower = sender.toLowerCase();
    return senderHints.any(lower.contains);
  }
}

final List<BankPattern> kBankPatterns = [
  BankPattern(
    id: 'hdfc',
    senderHints: ['hdfc', 'hdfcbk'],
    merchantPatterns: [
      RegExp(r"\b(?:to|at)\s+([a-z][a-z0-9 .&'-]{1,35})", caseSensitive: false),
    ],
  ),
  BankPattern(
    id: 'sbi',
    senderHints: ['sbi', 'sbibnk', 'state bank'],
    merchantPatterns: [
      RegExp(r"\b(?:to|at)\s+([a-z][a-z0-9 .&'-]{1,35})", caseSensitive: false),
    ],
  ),
  BankPattern(
    id: 'icici',
    senderHints: ['icici', 'icicib'],
    merchantPatterns: [
      RegExp(r"\b(?:to|at)\s+([a-z][a-z0-9 .&'-]{1,35})", caseSensitive: false),
    ],
  ),
  BankPattern(
    id: 'axis',
    senderHints: ['axis', 'axisbk'],
    merchantPatterns: [
      RegExp(r"\b(?:to|at)\s+([a-z][a-z0-9 .&'-]{1,35})", caseSensitive: false),
    ],
  ),
  BankPattern(
    id: 'kotak',
    senderHints: ['kotak', 'kotakbk'],
    merchantPatterns: [
      RegExp(r"\b(?:to|at)\s+([a-z][a-z0-9 .&'-]{1,35})", caseSensitive: false),
    ],
  ),
  BankPattern(
    id: 'phonepe',
    senderHints: ['phonepe', 'phone pay'],
    debitMarkers: ['paid', 'sent', 'debited', 'payment'],
    creditMarkers: ['received', 'credited', 'refund'],
  ),
  BankPattern(
    id: 'paytm',
    senderHints: ['paytm', 'paytmbk'],
    debitMarkers: ['paid', 'spent', 'debited'],
    creditMarkers: ['received', 'credited', 'refund', 'cashback'],
  ),
  BankPattern(
    id: 'gpay',
    senderHints: ['google pay', 'gpay', 'googlepay'],
    debitMarkers: ['paid', 'sent', 'debited'],
    creditMarkers: ['received', 'credited'],
  ),
  BankPattern(
    id: 'npci',
    senderHints: ['npci', 'upi'],
    merchantPatterns: [
      RegExp(r"\b(?:to|at)\s+([a-z][a-z0-9 .&'-]{1,35})", caseSensitive: false),
    ],
  ),
];

class ParsedTransaction {
  const ParsedTransaction({
    required this.amountMinor,
    required this.type,
    required this.date,
    required this.bankKey,
    required this.paymentMethod,
    required this.confidence,
    this.merchantName,
    this.referenceId,
    this.dedupeKey,
  });

  final int amountMinor;
  final TransactionType type;
  final DateTime date;
  final String bankKey;
  final PaymentMethod paymentMethod;
  final double confidence;
  final String? merchantName;
  final String? referenceId;
  final String? dedupeKey;
}

class SmsParseResult {
  const SmsParseResult._(this.candidate, this.reason);

  factory SmsParseResult.transaction(ParsedTransaction candidate) =>
      SmsParseResult._(candidate, null);

  factory SmsParseResult.ignored(String reason) =>
      SmsParseResult._(null, reason);

  final ParsedTransaction? candidate;
  final String? reason;
  bool get isTransaction => candidate != null;
}

/// Modular SMS parser. Bank-specific patterns are tried first; a conservative
/// generic fallback handles messages that do not match any known sender.
class SmsParser {
  SmsParser({List<BankPattern>? patterns})
      : patterns = patterns ?? kBankPatterns;

  final List<BankPattern> patterns;

  static const _ignoredPhrases = [
    'otp',
    'one time password',
    'verification code',
    'security code',
    'promo',
    'offer',
    'discount',
    'unsubscribe',
    'you have won',
    'congratulations',
    'failed',
    'declined',
    'not processed',
    'could not be processed',
    'cancelled',
    'reversed',
    'reversal',
  ];

  static const _creditMarkers = [
    'credited',
    'credit',
    'received',
    'deposited',
    'refund',
  ];

  static const _debitMarkers = [
    'debited',
    'debit',
    'spent',
    'paid',
    'sent',
    'transferred',
    'withdrawn',
    'purchase',
  ];

  static const _balanceMarkers = [
    'balance',
    'available',
    'avl',
    'closing',
    'new bal',
  ];

  SmsParseResult parse({
    required String sender,
    required String body,
    required DateTime timestamp,
  }) {
    final original = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (original.isEmpty) return SmsParseResult.ignored('Empty message');

    final lower = original.toLowerCase();

    // Hard exclusions — OTPs, promotions, balance alerts and failures never
    // become transactions. Refunds are intentionally allowed (as credits).
    for (final phrase in _ignoredPhrases) {
      if (lower.contains(phrase)) {
        return SmsParseResult.ignored('Matched excluded phrase: $phrase');
      }
    }

    final bank = _matchBank(sender, original);
    final creditMarkers = bank?.creditMarkers ?? _creditMarkers;
    final debitMarkers = bank?.debitMarkers ?? _debitMarkers;

    final hasCredit = creditMarkers.any(lower.contains);
    final hasDebit = debitMarkers.any(lower.contains);
    if (!hasCredit && !hasDebit) {
      return SmsParseResult.ignored('No transaction direction detected');
    }

    final amountMatch = _extractAmount(original, hasCredit, hasDebit);
    if (amountMatch == null || amountMatch.minor <= 0) {
      return SmsParseResult.ignored('No usable transaction amount');
    }
    final amountMinor = amountMatch.minor;

    final isCredit = hasCredit && !hasDebit
        ? true
        : hasDebit && !hasCredit
            ? false
            : _isCreditForPosition(
                original,
                amountMatch.position,
                creditMarkers,
                debitMarkers,
              );

    final type = isCredit ? TransactionType.income : TransactionType.expense;
    final merchant = _extractMerchant(original, bank);
    final reference = _extractReference(original);
    final paymentMethod = _paymentMethod(lower, original);
    final date = _extractDate(original) ?? timestamp;

    var confidence = 0.55;
    if (bank != null) confidence += bank.confidenceBoost;
    if (reference != null) confidence += 0.12;
    if (merchant != null) confidence += 0.1;
    if (hasCredit && hasDebit) confidence -= 0.1;
    if (confidence > 0.99) confidence = 0.99;
    if (confidence < 0.1) confidence = 0.1;

    final dedupeKey = _dedupeKey(amountMinor, date, type, reference, merchant);
    return SmsParseResult.transaction(
      ParsedTransaction(
        amountMinor: amountMinor,
        type: type,
        date: date,
        bankKey: bank?.id ?? 'generic',
        paymentMethod: paymentMethod,
        confidence: confidence,
        merchantName: merchant,
        referenceId: reference,
        dedupeKey: dedupeKey,
      ),
    );
  }

  BankPattern? _matchBank(String sender, String body) {
    for (final pattern in patterns) {
      if (pattern.matchesSender(sender)) return pattern;
    }
    return null;
  }

  /// Finds amounts while explicitly skipping account-balance figures.
  _AmountMatch? _extractAmount(
    String original,
    bool hasCredit,
    bool hasDebit,
  ) {
    final lower = original.toLowerCase();
    final matches = <_AmountMatch>[];
    final currencyRegex = RegExp(
      r'(?:rs\.?|inr|₹)\s*([\d,]+(?:\.\d{1,2})?)',
      caseSensitive: false,
    );
    final labelledRegex = RegExp(
      r'\b(?:amount|amt|value)\s*[:\-]?\s*(?:rs\.?|inr|₹)?\s*([\d,]+(?:\.\d{1,2})?)',
      caseSensitive: false,
    );

    for (final regex in [currencyRegex, labelledRegex]) {
      for (final match in regex.allMatches(original)) {
        final raw = match.group(1);
        if (raw == null) continue;
        final cleaned = raw.replaceAll(',', '');
        final value = double.tryParse(cleaned);
        if (value == null || value <= 0 || value > 10000000) continue;

        final context = original.substring(
          0,
          match.start,
        ).substring((match.start - 35).clamp(0, match.start)).toLowerCase();
        final after = original.substring(
          match.end,
          (match.end + 25).clamp(match.end, original.length),
        ).toLowerCase();
        final nearBalance = _balanceMarkers.any(
          (marker) => context.contains(marker) || after.contains(marker),
        );
        // A reference number can be long; currency-prefixed values win.
        final hasCurrencyPrefix = RegExp(
          r'(rs\.?|inr|₹)',
          caseSensitive: false,
        ).hasMatch(match.group(0) ?? '');
        // Never treat an account balance as the transaction amount, even
        // when it is written with a currency symbol.
        if (nearBalance) continue;
        if (cleaned.length > 9 && !hasCurrencyPrefix) continue;

        matches.add(
          _AmountMatch(
            minor: (value * 100).round(),
            position: match.start,
            hasCurrencyPrefix: hasCurrencyPrefix,
          ),
        );
      }
    }
    if (matches.isEmpty) return null;

    matches.sort((a, b) => a.position.compareTo(b.position));

    // Prefer the amount closest to a direction word.
    final directionWords = hasCredit && hasDebit
        ? [..._creditMarkers, ..._debitMarkers]
        : hasCredit
            ? _creditMarkers
            : _debitMarkers;
    final directionPositions = <int>[];
    for (final word in directionWords) {
      final index = lower.indexOf(word);
      if (index >= 0) directionPositions.add(index);
    }
    if (directionPositions.isEmpty) return matches.first;

    matches.sort((a, b) {
      final da = directionPositions
          .map((p) => (p - a.position).abs())
          .reduce((x, y) => x < y ? x : y);
      final db = directionPositions
          .map((p) => (p - b.position).abs())
          .reduce((x, y) => x < y ? x : y);
      return da.compareTo(db);
    });
    return matches.first;
  }

  bool _isCreditForPosition(
    String original,
    int position,
    List<String> creditMarkers,
    List<String> debitMarkers,
  ) {
    final lower = original.toLowerCase();
    final before = lower.substring(0, position);
    final creditDistance = creditMarkers
        .map((word) => before.lastIndexOf(word))
        .where((position) => position >= 0)
        .fold<int>(-1, (max, value) => value > max ? value : max);
    final debitDistance = debitMarkers
        .map((word) => before.lastIndexOf(word))
        .where((position) => position >= 0)
        .fold<int>(-1, (max, value) => value > max ? value : max);
    return creditDistance > debitDistance;
  }

  String? _extractMerchant(String original, BankPattern? bank) {
    final patterns = <RegExp>[
      ...?bank?.merchantPatterns,
      RegExp(r"\b(?:merchant|beneficiary)\s+([a-z][a-z0-9 .&'-]{1,35})",
          caseSensitive: false),
      RegExp(r"\b(?:to|at|towards|from|by)\s+([a-z][a-z0-9 .&'-]{1,35})",
          caseSensitive: false),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(original);
      if (match == null) continue;
      final value = _cleanMerchant(match.group(1));
      if (value != null) return value;
    }

    final vpa = RegExp(r'([\w.\-]+)@[a-z]{2,}').firstMatch(original);
    if (vpa != null) {
      final local = vpa.group(1);
      if (local != null) {
        final cleaned = _cleanMerchant(local);
        if (cleaned != null) return cleaned;
      }
    }
    return null;
  }

  String? _cleanMerchant(String? raw) {
    if (raw == null) return null;
    var value = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    value = value.split(RegExp(
      r'\b(on|via|using|for|with|ref|reference|at|the)\b',
      caseSensitive: false,
    )).first.trim();
    value = value.replaceAll(RegExp(r'[.,\-:]+$'), '').trim();
    if (value.length < 2 || value.length > 36) return null;
    if (RegExp(r'^\d+$').hasMatch(value)) return null;
    final lower = value.toLowerCase();
    if (['the', 'account', 'your', 'a', 'an'].contains(lower)) return null;

    final words = value.split(' ').map((word) {
      if (word.isEmpty) return word;
      final upper = word[0].toUpperCase();
      return '$upper${word.substring(1).toLowerCase()}';
    }).toList();
    return words.join(' ');
  }

  String? _extractReference(String original) {
    final regexes = [
      RegExp(
        r'\b(?:upi\s*)?ref(?:erence)?\s*(?:no|id|number)?\s*[:\-]?\s*([a-z0-9]{8,20})\b',
        caseSensitive: false,
      ),
      RegExp(
        r'\btxn\s*id\s*[:\-]?\s*([a-z0-9]{8,20})\b',
        caseSensitive: false,
      ),
      RegExp(
        r'\btransaction\s*id\s*[:\-]?\s*([a-z0-9]{8,20})\b',
        caseSensitive: false,
      ),
    ];
    for (final regex in regexes) {
      final match = regex.firstMatch(original);
      if (match != null) return match.group(1)?.toUpperCase();
    }
    return null;
  }

  DateTime? _extractDate(String original) {
    for (final format in ['dd/MM/yyyy', 'dd-MM-yyyy', 'yyyy-MM-dd']) {
      final match = RegExp(
        r'\b(\d{2}[/\-]\d{2}[/\-]\d{4}|\d{4}-\d{2}-\d{2})\b',
      ).firstMatch(original);
      if (match == null) continue;
      try {
        return DateFormat(format).parse(match.group(1)!);
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  PaymentMethod _paymentMethod(String lower, String original) {
    if (lower.contains('upi') || original.contains('@')) return PaymentMethod.upi;
    if (lower.contains('card')) return PaymentMethod.card;
    if (lower.contains('neft') ||
        lower.contains('imps') ||
        lower.contains('rtgs')) {
      return PaymentMethod.bankTransfer;
    }
    return PaymentMethod.bankTransfer;
  }

  String _dedupeKey(
    int amountMinor,
    DateTime date,
    TransactionType type,
    String? reference,
    String? merchant,
  ) {
    if (reference != null && reference.isNotEmpty) return 'ref:$reference';
    final day = DateFormat('yyyyMMdd').format(date);
    final merchantKey = (merchant ?? '').toLowerCase().replaceAll(
          RegExp(r'[^a-z0-9]'),
          '',
        );
    return 'sms:$amountMinor:$day:${type.name}:$merchantKey';
  }
}

class _AmountMatch {
  const _AmountMatch({
    required this.minor,
    required this.position,
    required this.hasCurrencyPrefix,
  });

  final int minor;
  final int position;
  final bool hasCurrencyPrefix;
}
