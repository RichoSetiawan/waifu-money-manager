/// Receipt text → transaction draft candidates (TDD §10.4). Pure Dart.
///
/// Never assumes a fixed position for the total: candidates are scored by
/// keywords, position, and arithmetic consistency (cash − change, subtotal
/// + tax). Every field carries a confidence and the user confirms/edits
/// everything before anything is saved.
library;

class OcrLine {
  const OcrLine(this.text, {this.confidence, this.top = 0, this.left = 0});
  final String text;

  /// 0..1 when the engine provides it.
  final double? confidence;
  final double top;
  final double left;
}

class TotalCandidate {
  const TotalCandidate(this.amountMinor, this.score, this.label);
  final int amountMinor;
  final double score;
  final String label;
}

class ReceiptDate {
  const ReceiptDate(this.year, this.month, this.day, {this.hour, this.minute});
  final int year, month, day;
  final int? hour, minute;

  ReceiptDate swappedDayMonth() => ReceiptDate(year, day, month, hour: hour, minute: minute);

  @override
  bool operator ==(Object other) =>
      other is ReceiptDate &&
      other.year == year &&
      other.month == month &&
      other.day == day &&
      other.hour == hour &&
      other.minute == minute;

  @override
  int get hashCode => Object.hash(year, month, day, hour, minute);

  @override
  String toString() => 'ReceiptDate($year-$month-$day ${hour ?? '--'}:${minute ?? '--'})';
}

class ReceiptScan {
  const ReceiptScan({
    required this.merchant,
    required this.merchantConfidence,
    required this.totalMinor,
    required this.totalConfidence,
    required this.totalCandidates,
    required this.taxMinor,
    required this.date,
    required this.dateConfidence,
    required this.dateAmbiguous,
    required this.ocrConfidence,
    required this.suggestedCategoryId,
    required this.rawText,
  });

  final String? merchant;
  final double merchantConfidence;
  final int? totalMinor;
  final double totalConfidence;

  /// Best first; offered as alternatives in the review screen.
  final List<TotalCandidate> totalCandidates;
  final int? taxMinor;
  final ReceiptDate? date;
  final double dateConfidence;

  /// dd/mm vs mm/dd could not be decided (both ≤ 12).
  final bool dateAmbiguous;
  final double? ocrConfidence;
  final String? suggestedCategoryId;

  /// Shown to the user for checking only. Never stored or logged.
  final String rawText;

  bool get isEmpty => totalMinor == null && merchant == null && date == null;
}

class _Brand {
  const _Brand(this.name, this.categoryId, this.aliases);
  final String name;
  final String categoryId;
  final List<String> aliases;
}

abstract final class ReceiptParser {
  // ------------------------------------------------------------- dictionary

  static const _brands = <_Brand>[
    _Brand('Indomaret', 'sys.exp.groceries', ['INDOMARET', 'INDOMARCO']),
    _Brand('Alfamart', 'sys.exp.groceries', ['ALFAMART', 'SUMBER ALFARIA']),
    _Brand('Alfamidi', 'sys.exp.groceries', ['ALFAMIDI']),
    _Brand('Lawson', 'sys.exp.groceries', ['LAWSON']),
    _Brand('FamilyMart', 'sys.exp.groceries', ['FAMILYMART', 'FAMILY MART']),
    _Brand('Circle K', 'sys.exp.groceries', ['CIRCLE K']),
    _Brand('Superindo', 'sys.exp.groceries', ['SUPERINDO', 'SUPER INDO']),
    _Brand('Hypermart', 'sys.exp.groceries', ['HYPERMART']),
    _Brand('Lotte Mart', 'sys.exp.groceries', ['LOTTE MART', 'LOTTEMART']),
    _Brand('Transmart', 'sys.exp.groceries', ['TRANSMART']),
    _Brand('Ranch Market', 'sys.exp.groceries', ['RANCH MARKET']),
    _Brand('Starbucks', 'sys.exp.food', ['STARBUCKS']),
    _Brand('KFC', 'sys.exp.food', ['KFC']),
    _Brand("McDonald's", 'sys.exp.food', ['MCDONALD', "MCDONALD'S", 'MC DONALD']),
    _Brand('Burger King', 'sys.exp.food', ['BURGER KING']),
    _Brand('Pizza Hut', 'sys.exp.food', ['PIZZA HUT']),
    _Brand("Domino's", 'sys.exp.food', ['DOMINO']),
    _Brand('HokBen', 'sys.exp.food', ['HOKBEN', 'HOKA HOKA BENTO']),
    _Brand('Solaria', 'sys.exp.food', ['SOLARIA']),
    _Brand('J.CO', 'sys.exp.food', ['J.CO', 'JCO DONUTS']),
    _Brand('Chatime', 'sys.exp.food', ['CHATIME']),
    _Brand('Kopi Janji Jiwa', 'sys.exp.food', ['JANJI JIWA']),
    _Brand('Kopi Kenangan', 'sys.exp.food', ['KOPI KENANGAN']),
    _Brand('Fore Coffee', 'sys.exp.food', ['FORE COFFEE']),
    _Brand('Mixue', 'sys.exp.food', ['MIXUE']),
    _Brand('Mie Gacoan', 'sys.exp.food', ['GACOAN']),
    _Brand('Richeese Factory', 'sys.exp.food', ['RICHEESE']),
    _Brand('Pertamina', 'sys.exp.transport', ['PERTAMINA', 'SPBU']),
    _Brand('Shell', 'sys.exp.transport', ['SHELL']),
    _Brand('KAI', 'sys.exp.transport', ['KERETA API', 'KAI COMMUTER']),
    _Brand('Guardian', 'sys.exp.health', ['GUARDIAN']),
    _Brand('Watsons', 'sys.exp.health', ['WATSONS']),
    _Brand('Kimia Farma', 'sys.exp.health', ['KIMIA FARMA']),
    _Brand('Apotek K-24', 'sys.exp.health', ['APOTEK K-24', 'APOTEK K24']),
    _Brand('Gramedia', 'sys.exp.education', ['GRAMEDIA']),
    _Brand('Matahari', 'sys.exp.shopping', ['MATAHARI DEPT', 'MATAHARI DEPARTMENT']),
    _Brand('Uniqlo', 'sys.exp.shopping', ['UNIQLO']),
    _Brand('Miniso', 'sys.exp.shopping', ['MINISO']),
    _Brand('ACE', 'sys.exp.shopping', ['ACE HARDWARE', 'AZKO']),
    _Brand('IKEA', 'sys.exp.shopping', ['IKEA']),
    _Brand('PLN', 'sys.exp.bills', ['PLN', 'TOKEN LISTRIK']),
  ];

  // ------------------------------------------------------------------ rules

  static final _excludeTotal = RegExp(
    r'\b(SUB\s*-?\s*TOTAL|TOTAL\s+(ITEM|ITEMS|QTY|JML|DISKON|DISC|HEMAT|POIN|POINT)|JML\.?\s*ITEM|'
    r'KEMBALI(AN)?|CHANGE|DISKON|DISC(OUNT)?|POTONGAN|HEMAT|VOUCHER|PROMO|POIN|POINT|'
    r'PPN|PAJAK|TAX|PB1|SERVICE|SERVIS|DPP)\b',
  );
  static final _subtotal = RegExp(r'\bSUB\s*-?\s*TOTAL\b');
  static final _tax = RegExp(r'\b(PPN|PAJAK|TAX|PB1)\b');
  static final _service = RegExp(r'\b(SERVICE|SERVIS)\b');
  static final _change = RegExp(r'\b(KEMBALI(AN)?|CHANGE)\b');
  static final _payment = RegExp(
    r'\b(TUNAI|CASH|BAYAR|DEBIT|KREDIT|CREDIT|QRIS|OVO|GOPAY|DANA|SHOPEEPAY|EDC|NON\s*TUNAI)\b',
  );

  static const _totalKeywords = <(String, double)>[
    (r'GRAND\s*TOTAL', 10),
    (r'TOTAL\s*(BAYAR|BELANJA|TAGIHAN|PEMBAYARAN|PAYMENT|HARGA)', 9.5),
    (r'HARUS\s*DIBAYAR', 9.5),
    (r'NET\s*TOTAL|TOTAL\s*NET', 9),
    (r'AMOUNT\s*DUE', 9),
    (r'TOTAL', 8),
    (r'TAGIHAN', 7),
    (r'JUMLAH\s*BAYAR', 8),
    (r'NETTO', 7),
    (r'JUMLAH', 6),
    (r'AMOUNT', 5),
  ];
  static final _totalRegexes = [for (final k in _totalKeywords) (RegExp('\\b(${k.$1})\\b'), k.$2)];

  static final _meta = RegExp(
    r'\b(JL|JLN|JALAN|NO|TELP|TLP|TEL|PHONE|HP|WA|NPWP|KEL|KEC|KOTA|KAB|RT|RW|BLOK|RUKO|LT|GEDUNG|MALL|'
    r'STRUK|RECEIPT|INVOICE|KASIR|CASHIER|TANGGAL|TGL|DATE|BON|NOTA|FAKTUR|TERIMA\s*KASIH|THANK)\b',
  );

  static const _months = {
    'JAN': 1,
    'FEB': 2,
    'MAR': 3,
    'APR': 4,
    'MEI': 5,
    'MAY': 5,
    'JUN': 6,
    'JUL': 7,
    'AGU': 8,
    'AGT': 8,
    'AGS': 8,
    'AUG': 8,
    'SEP': 9,
    'OKT': 10,
    'OCT': 10,
    'NOV': 11,
    'DES': 12,
    'DEC': 12,
  };

  static final _dateDmy = RegExp(r'(?<!\d)(\d{1,2})\s?[/\-.]\s?(\d{1,2})\s?[/\-.]\s?(\d{4}|\d{2})(?!\d)');
  static final _dateYmd = RegExp(r'(?<!\d)(\d{4})[/\-.](\d{1,2})[/\-.](\d{1,2})(?!\d)');
  static final _dateText = RegExp(
    r'(?<!\d)(\d{1,2})[\s\-/.]*(JAN|FEB|MAR|APR|MEI|MAY|JUN|JUL|AGU|AGT|AGS|AUG|SEP|OKT|OCT|NOV|DES|DEC)[A-Z]*[\s\-/.,]*(\d{4}|\d{2})(?!\d)',
  );
  static final _time = RegExp(r'(?<!\d)([01]?\d|2[0-3])[:.]([0-5]\d)(?:[:.]([0-5]\d))?(?!\d)');

  static final _amountToken = RegExp(
    r'(?<![\d.,])(\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)(?![\d.,]*\d)(?!\s*%)',
  );

  // ---------------------------------------------------------------- public

  static ReceiptScan parse(List<OcrLine> input, {DateTime? nowUtc}) {
    final lines = [...input.where((l) => l.text.trim().isNotEmpty)]
      ..sort((a, b) {
        final t = a.top.compareTo(b.top);
        return t != 0 ? t : a.left.compareTo(b.left);
      });
    final upper = [for (final l in lines) _normalize(l.text)];
    final confs = [
      for (final l in lines)
        if (l.confidence != null) l.confidence!,
    ];
    final ocrConf = confs.isEmpty ? null : confs.reduce((a, b) => a + b) / confs.length;
    final ocrFactor = ocrConf == null ? 0.85 : (0.5 + 0.5 * ocrConf.clamp(0, 1));

    final total = _total(upper);
    final date = _date(upper, nowUtc ?? DateTime.now().toUtc());
    final merchant = _merchant(upper, [for (final l in lines) l.text.trim()]);

    return ReceiptScan(
      merchant: merchant?.$1,
      merchantConfidence: (merchant?.$2 ?? 0) * ocrFactor,
      totalMinor: total.candidates.isEmpty ? null : total.candidates.first.amountMinor,
      totalConfidence: total.confidence * ocrFactor,
      totalCandidates: total.candidates,
      taxMinor: total.tax,
      date: date?.$1,
      dateConfidence: (date?.$2 ?? 0) * ocrFactor,
      dateAmbiguous: date?.$3 ?? false,
      ocrConfidence: ocrConf,
      suggestedCategoryId: merchant?.$3,
      rawText: [for (final l in lines) l.text].join('\n'),
    );
  }

  /// Parses one money token in Indonesian or international notation to
  /// whole rupiah (IDR exponent 0; decimals are dropped). Returns null for
  /// anything that does not look like an amount.
  static int? parseAmount(String token) {
    final t = token.replaceAll(RegExp(r'[\sRrPp]'), '').replaceAll(RegExp(r'^[.,]+|[.,-]+$'), '');
    if (t.isEmpty) return null;
    String intPart;
    if (RegExp(r'^\d{1,3}([.,]\d{3})+$').hasMatch(t)) {
      intPart = t.replaceAll(RegExp('[.,]'), '');
    } else if (RegExp(r'^\d{1,3}([.,]\d{3})+[.,]\d{1,2}$').hasMatch(t)) {
      intPart = t.substring(0, t.lastIndexOf(RegExp('[.,]'))).replaceAll(RegExp('[.,]'), '');
    } else if (RegExp(r'^\d+[.,]\d{1,2}$').hasMatch(t)) {
      intPart = t.substring(0, t.lastIndexOf(RegExp('[.,]')));
    } else if (RegExp(r'^\d+$').hasMatch(t)) {
      intPart = t;
    } else {
      return null;
    }
    if (intPart.length > 10) return null; // barcodes, card numbers
    final v = int.parse(intPart);
    return v <= 0 ? null : v;
  }

  // --------------------------------------------------------------- helpers

  static String _normalize(String s) {
    var u = s.toUpperCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    // Common OCR confusions inside numbers: O→0, l/I→1, S→5 (only between digits).
    // Within a token that starts with a digit: "18.OOO" → "18.000".
    u = u.replaceAllMapped(RegExp(r'(?<![A-Z])\d[\d.,OQ]*[\dOQ]'), (m) => m.group(0)!.replaceAll(RegExp('[OQ]'), '0'));
    u = u.replaceAllMapped(RegExp(r'(?<=\d)[IL](?=\d)'), (_) => '1');
    return u;
  }

  /// Amounts on a line, ignoring dates, times, phone numbers and percents.
  static List<int> _amounts(String line) {
    var s = line
        .replaceAll(_dateYmd, ' ')
        .replaceAll(_dateDmy, ' ')
        .replaceAll(_dateText, ' ')
        .replaceAll(_time, ' ')
        .replaceAll(RegExp(r'\b(0|\+62)\d{8,}\b'), ' ')
        .replaceAll(RegExp(r'\b[XxＸ]\s?\d+\b'), ' ') // "x2" quantities
        .replaceAll(RegExp(r'\d+\s*%'), ' ');
    s = s.replaceAll(RegExp(r'RP\.?\s*'), ' ');
    return [for (final m in _amountToken.allMatches(s)) ?parseAmount(m.group(1)!)];
  }

  static ({List<TotalCandidate> candidates, double confidence, int? tax}) _total(List<String> lines) {
    final scores = <int, (double, String)>{};
    final n = lines.length;
    int? payment, change, subtotal;
    var tax = 0, service = 0;
    var hasTax = false;

    void add(int amount, double score, String label) {
      final cur = scores[amount];
      if (cur == null) {
        scores[amount] = (score, label);
      } else {
        // Seen again (e.g. TOTAL and NON TUNAI): small boost.
        scores[amount] = (cur.$1 >= score ? cur.$1 + 1 : score + 1, cur.$1 >= score ? cur.$2 : label);
      }
    }

    int? amountAt(int i) {
      final here = _amounts(lines[i]);
      if (here.isNotEmpty) return here.last; // right-hand column
      if (i + 1 < n && !_hasKeyword(lines[i + 1])) {
        final next = _amounts(lines[i + 1]);
        if (next.isNotEmpty) return next.last;
      }
      return null;
    }

    for (var i = 0; i < n; i++) {
      final l = lines[i];
      final posBonus = n > 3 && i / n >= 0.4 ? 1.0 : 0.0;
      if (_change.hasMatch(l)) {
        change = amountAt(i) ?? change;
        continue;
      }
      if (_subtotal.hasMatch(l)) {
        final v = amountAt(i);
        if (v != null) {
          subtotal = v;
          add(v, 4 + posBonus, 'Subtotal');
        }
        continue;
      }
      if (_tax.hasMatch(l) && !_totalRegexes.first.$1.hasMatch(l)) {
        final v = amountAt(i);
        if (v != null) {
          tax += v;
          hasTax = true;
        }
        continue;
      }
      if (_service.hasMatch(l)) {
        service += amountAt(i) ?? 0;
        continue;
      }
      if (_excludeTotal.hasMatch(l)) continue;
      var matched = false;
      for (final (re, w) in _totalRegexes) {
        if (!re.hasMatch(l)) continue;
        final v = amountAt(i);
        if (v != null) add(v, w + posBonus, re.firstMatch(l)!.group(0)!);
        matched = true;
        break;
      }
      if (!matched && _payment.hasMatch(l)) {
        final v = amountAt(i);
        if (v != null) {
          payment = v;
          add(v, 2 + posBonus, 'Pembayaran');
        }
      }
    }

    // Arithmetic consistency checks.
    if (payment != null && change != null && payment > change) {
      final expected = payment - change;
      final cur = scores[expected];
      scores[expected] = ((cur?.$1 ?? 0) + 6, cur?.$2 ?? 'Tunai − kembalian');
    }
    if (subtotal != null && (hasTax || service > 0)) {
      final expected = subtotal + tax + service;
      final cur = scores[expected];
      if (cur != null) scores[expected] = (cur.$1 + 3, cur.$2);
    }

    if (scores.isEmpty) {
      // No keywords at all: largest amount in the lower part, low confidence.
      var best = 0;
      for (var i = (n * 0.3).floor(); i < n; i++) {
        if (_excludeTotal.hasMatch(lines[i])) continue;
        for (final v in _amounts(lines[i])) {
          if (v > best) best = v;
        }
      }
      if (best == 0) return (candidates: const [], confidence: 0, tax: hasTax ? tax : null);
      return (candidates: [TotalCandidate(best, 1, 'Nominal terbesar')], confidence: 0.25, tax: hasTax ? tax : null);
    }

    final list = [for (final e in scores.entries) TotalCandidate(e.key, e.value.$1, e.value.$2)]
      ..sort((a, b) {
        final s = b.score.compareTo(a.score);
        return s != 0 ? s : b.amountMinor.compareTo(a.amountMinor);
      });
    final top = list.first.score;
    final second = list.length > 1 ? list[1].score : 0.0;
    final conf = ((top / 12).clamp(0, 1) * 0.7 + ((top - second).clamp(0, 6) / 6) * 0.3).clamp(0.1, 0.99).toDouble();
    return (candidates: list.take(5).toList(), confidence: conf, tax: hasTax ? tax : null);
  }

  static bool _hasKeyword(String l) =>
      _excludeTotal.hasMatch(l) || _payment.hasMatch(l) || _totalRegexes.any((r) => r.$1.hasMatch(l));

  /// (date, confidence, ambiguous)
  static (ReceiptDate, double, bool)? _date(List<String> lines, DateTime nowUtc) {
    for (final l in lines) {
      int? y, m, d;
      var ambiguous = false;
      var conf = 0.8;
      final ymd = _dateYmd.firstMatch(l);
      final text = _dateText.firstMatch(l);
      final dmy = _dateDmy.firstMatch(l);
      if (ymd != null) {
        y = int.parse(ymd.group(1)!);
        m = int.parse(ymd.group(2)!);
        d = int.parse(ymd.group(3)!);
        conf = 0.9;
      } else if (text != null) {
        d = int.parse(text.group(1)!);
        m = _months[text.group(2)!.substring(0, 3)];
        y = _year(text.group(3)!);
        conf = 0.9;
      } else if (dmy != null) {
        final a = int.parse(dmy.group(1)!);
        final b = int.parse(dmy.group(2)!);
        y = _year(dmy.group(3)!);
        if (a > 12 && b <= 12) {
          (d, m) = (a, b);
        } else if (b > 12 && a <= 12) {
          (d, m) = (b, a); // mm/dd (foreign format)
          conf = 0.7;
        } else {
          (d, m) = (a, b); // Indonesian default dd/mm
          ambiguous = a != b;
          if (ambiguous) conf = 0.55;
        }
      } else {
        continue;
      }
      if (m == null || m < 1 || m > 12 || d < 1 || d > 31 || y < 2000) continue;
      final asDate = DateTime.utc(y, m, d);
      if (asDate.month != m || asDate.day != d) continue; // e.g. 31/02
      if (asDate.isAfter(nowUtc.add(const Duration(days: 2)))) {
        // A future date is likely misread (or mm/dd): keep but distrust.
        conf *= 0.4;
      } else if (asDate.isBefore(nowUtc.subtract(const Duration(days: 365 * 3)))) {
        conf *= 0.5;
      }
      final t = _time.firstMatch(l.replaceAll(_dateDmy, ' ').replaceAll(_dateYmd, ' '));
      return (
        ReceiptDate(
          y,
          m,
          d,
          hour: t == null ? null : int.parse(t.group(1)!),
          minute: t == null ? null : int.parse(t.group(2)!),
        ),
        conf,
        ambiguous,
      );
    }
    return null;
  }

  static int _year(String s) => s.length == 2 ? 2000 + int.parse(s) : int.parse(s);

  /// (name, confidence, suggested category)
  static (String, double, String?)? _merchant(List<String> upper, List<String> original) {
    final scan = upper.length < 12 ? upper.length : 12;
    for (var i = 0; i < scan; i++) {
      for (final b in _brands) {
        for (final a in b.aliases) {
          if (RegExp('(?<![A-Z0-9])${RegExp.escape(a)}(?![A-Z0-9])').hasMatch(upper[i])) {
            return (b.name, 0.95, b.categoryId);
          }
        }
      }
    }
    final head = upper.length < 6 ? upper.length : 6;
    for (var i = 0; i < head; i++) {
      final u = upper[i];
      final letters = RegExp('[A-Z]').allMatches(u).length;
      final digits = RegExp(r'\d').allMatches(u).length;
      if (letters < 3 || digits > letters) continue;
      if (_meta.hasMatch(u) || u.contains('@') || u.contains('.COM') || u.contains('WWW')) continue;
      if (_dateDmy.hasMatch(u) || _dateYmd.hasMatch(u) || _hasKeyword(u)) continue;
      final cleaned = original[i]
          .replaceAll(RegExp(r'^[^A-Za-z0-9]+|[^A-Za-z0-9.)&\x27]+$'), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (cleaned.length < 3) continue;
      final name = cleaned.length > 60 ? cleaned.substring(0, 60) : cleaned;
      final allCaps = name == name.toUpperCase();
      return (allCaps ? _titleCase(name) : name, allCaps && name.length <= 30 ? 0.65 : 0.5, null);
    }
    return null;
  }

  static String _titleCase(String s) =>
      s.toLowerCase().split(' ').map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
}
