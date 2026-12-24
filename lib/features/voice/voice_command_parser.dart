enum VoiceCommandKind { transaction, wallet, savings, unknown }

class VoiceTransactionDraft {
  const VoiceTransactionDraft({
    required this.type,
    required this.title,
    required this.note,
    required this.amount,
    required this.date,
    this.walletHint,
    this.toWalletHint,
    this.categoryHint,
  });

  final String type;
  final String title;
  final String note;
  final int amount;
  final DateTime date;
  final String? walletHint;
  final String? toWalletHint;
  final String? categoryHint;
}

class VoiceWalletDraft {
  const VoiceWalletDraft({
    required this.name,
    required this.initialBalance,
    required this.iconKey,
    required this.color,
  });

  final String name;
  final int initialBalance;
  final String iconKey;
  final int color;
}

class VoiceSavingsDraft {
  const VoiceSavingsDraft({
    required this.name,
    required this.purpose,
    required this.targetAmount,
  });

  final String name;
  final String purpose;
  final int targetAmount;
}

class VoiceParseResult {
  const VoiceParseResult._({
    required this.kind,
    required this.transcript,
    this.transaction,
    this.wallet,
    this.savings,
    this.message,
  });

  const VoiceParseResult.transaction(
    String transcript,
    VoiceTransactionDraft draft,
  ) : this._(
        kind: VoiceCommandKind.transaction,
        transcript: transcript,
        transaction: draft,
      );

  const VoiceParseResult.wallet(String transcript, VoiceWalletDraft draft)
    : this._(
        kind: VoiceCommandKind.wallet,
        transcript: transcript,
        wallet: draft,
      );

  const VoiceParseResult.savings(String transcript, VoiceSavingsDraft draft)
    : this._(
        kind: VoiceCommandKind.savings,
        transcript: transcript,
        savings: draft,
      );

  const VoiceParseResult.unknown(String transcript, String message)
    : this._(
        kind: VoiceCommandKind.unknown,
        transcript: transcript,
        message: message,
      );

  final VoiceCommandKind kind;
  final String transcript;
  final VoiceTransactionDraft? transaction;
  final VoiceWalletDraft? wallet;
  final VoiceSavingsDraft? savings;
  final String? message;
}

class _Span {
  const _Span(this.start, this.end);
  final int start;
  final int end;
}

class _AmountMatch {
  const _AmountMatch(this.value, this.span);
  final int value;
  final _Span span;
}

class _TimeParse {
  const _TimeParse(this.date, this.spans);
  final DateTime date;
  final List<_Span> spans;
}

class _WalletParse {
  const _WalletParse(this.walletHint, this.toWalletHint, this.spans);
  final String? walletHint;
  final String? toWalletHint;
  final List<_Span> spans;
}

class _NoteParse {
  const _NoteParse(this.note, this.span);
  final String note;
  final _Span span;
}

class VoiceCommandParser {
  VoiceCommandParser._();

  static final _walletCreate = RegExp(
    r'\b(?:tambah|tambahin|buat|bikin|bikinin)\s+(?:dompet|rekening|wallet)\b|\b(?:dompet|rekening|wallet)\s+baru\b',
  );
  static final _savingsCreate = RegExp(
    r'\b(?:tambah|tambahin|buat|bikin|bikinin)\s+(?:celengan|tabungan)\b|\bcelengan\s+baru\b|\b(?:menabung|nabung)\b.*\btarget\b',
  );

  static VoiceParseResult parse(
    String rawInput, {
    DateTime? now,
    List<String> walletNames = const [],
    List<String> categoryNames = const [],
  }) {
    final transcript = rawInput.trim();
    if (transcript.isEmpty) {
      return const VoiceParseResult.unknown(
        '',
        'Ucapkan atau ketik perintah terlebih dahulu.',
      );
    }
    final normalized = _normalize(transcript);
    final current = now ?? DateTime.now();

    if (_walletCreate.hasMatch(normalized)) {
      return _parseWallet(normalized, transcript);
    }
    if (_savingsCreate.hasMatch(normalized)) {
      return _parseSavings(normalized, transcript);
    }
    return _parseTransaction(
      normalized,
      transcript,
      current,
      walletNames,
      categoryNames,
    );
  }

  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s:.,]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static String _mask(String text, List<_Span> spans) {
    if (spans.isEmpty) return text;
    final chars = text.split('');
    for (final span in spans) {
      final start = span.start.clamp(0, chars.length);
      final end = span.end.clamp(0, chars.length);
      for (var i = start; i < end; i++) {
        chars[i] = ' ';
      }
    }
    return chars.join();
  }

  static VoiceParseResult _parseTransaction(
    String normalized,
    String transcript,
    DateTime now,
    List<String> walletNames,
    List<String> categoryNames,
  ) {
    final type = _inferType(normalized);
    final time = _extractDateAndTime(normalized, now);
    final spans = <_Span>[...time.spans];
    var masked = _mask(normalized, spans);

    final amountMatch = _extractAmount(masked);
    if (amountMatch == null || amountMatch.value <= 0) {
      return VoiceParseResult.unknown(
        transcript,
        'Nominal belum ditemukan. Contoh: "beli ayam 10rb jam 12 siang di dekat rumah".',
      );
    }
    spans.add(amountMatch.span);
    masked = _mask(normalized, spans);

    final wallet = _extractWallet(masked, type, walletNames);
    spans.addAll(wallet.spans);
    masked = _mask(normalized, spans);

    final note = _extractNote(masked);
    if (note != null) {
      spans.add(note.span);
      masked = _mask(normalized, spans);
    }

    final categoryHint = _inferCategory(normalized, type, categoryNames);
    final title = _extractTitle(masked, type, categoryHint);

    return VoiceParseResult.transaction(
      transcript,
      VoiceTransactionDraft(
        type: type,
        title: title,
        note: note?.note ?? '',
        amount: amountMatch.value,
        date: time.date,
        walletHint: wallet.walletHint,
        toWalletHint: wallet.toWalletHint,
        categoryHint: categoryHint,
      ),
    );
  }

  static VoiceParseResult _parseWallet(String normalized, String transcript) {
    final amountMatch = _extractAmount(normalized);
    final amount = amountMatch?.value ?? 0;
    final masked = _mask(normalized, [
      if (amountMatch != null) amountMatch.span,
    ]).trim();

    final nameMatch = RegExp(
      r'\b(?:dompet|rekening|wallet)\s+(?:baru\s+)?(.+?)(?=\s+(?:saldo|isi|dengan|awal|sebesar|senilai|rp|berisi)\b|$)',
    ).firstMatch(masked);
    var name = nameMatch?.group(1) ?? '';
    name = _cleanEntityName(name);
    if (name.isEmpty || name.toLowerCase() == 'baru') name = 'Dompet Baru';
    name = _beautifyName(name);

    final hint = '$name $normalized';
    late final String iconKey;
    late final int color;
    if (RegExp(r'\b(cash|tunai|uang tunai)\b').hasMatch(hint)) {
      iconKey = 'cash';
      color = 0xFF2E7D32;
    } else if (RegExp(
      r'\b(bank|bca|bri|bni|mandiri|bsi|cimb|permata|danamon|jago|seabank)\b',
    ).hasMatch(hint)) {
      iconKey = 'bank';
      color = 0xFF1565C0;
    } else if (RegExp(
      r'\b(gopay|ovo|dana|shopeepay|linkaja|e wallet|ewallet|dompet digital)\b',
    ).hasMatch(hint)) {
      iconKey = 'wallet';
      color = 0xFF00897B;
    } else {
      iconKey = 'wallet';
      color = 0xFF1565C0;
    }

    return VoiceParseResult.wallet(
      transcript,
      VoiceWalletDraft(
        name: name,
        initialBalance: amount,
        iconKey: iconKey,
        color: color,
      ),
    );
  }

  static VoiceParseResult _parseSavings(String normalized, String transcript) {
    final amountMatch = _extractAmount(normalized);
    if (amountMatch == null || amountMatch.value <= 0) {
      return VoiceParseResult.unknown(
        transcript,
        'Nominal target celengan belum disebutkan. Contoh: "buat celengan liburan target 5 juta".',
      );
    }
    final masked = _mask(normalized, [amountMatch.span]);
    final trimmed = masked.trim();

    final nameMatch = RegExp(
      r'\b(?:celengan|tabungan)\s+(?:baru\s+)?(?:untuk\s+)?(.+?)(?=\s+(?:target|dengan|sebesar|senilai|nominal|untuk|buat|rp)\b|$)',
    ).firstMatch(trimmed);
    var name = _cleanEntityName(nameMatch?.group(1) ?? '');
    if (name.isEmpty || name.toLowerCase() == 'baru') name = 'Celengan Baru';
    name = _beautifyName(name);

    var purpose = '';
    final keywordIndex = trimmed.indexOf(RegExp(r'\b(?:celengan|tabungan)\b'));
    if (keywordIndex >= 0) {
      final afterKeyword = trimmed.substring(keywordIndex);
      final purposeMatch = RegExp(
        r'\buntuk\s+(.+?)(?=\s+(?:target|dengan|sebesar|senilai|nominal)\b|$)',
      ).firstMatch(afterKeyword);
      if (purposeMatch != null) {
        purpose = _cleanEntityName(purposeMatch.group(1) ?? '');
        if (purpose.toLowerCase() == name.toLowerCase()) purpose = '';
        if (purpose.isNotEmpty) purpose = _sentenceCase(purpose);
      }
    }

    return VoiceParseResult.savings(
      transcript,
      VoiceSavingsDraft(
        name: name,
        purpose: purpose,
        targetAmount: amountMatch.value,
      ),
    );
  }

  static String _inferType(String text) {
    if (RegExp(r'\b(transfer|kirim|mengirim|pindah|pindahkan|mutasi)\b')
        .hasMatch(text)) {
      return 'transfer';
    }
    if (RegExp(
      r'\b(masuk|pemasukan|terima|menerima|dapat|dapet|diberi|dibayar|gaji|bonus|thr|hadiah|cashback|jual|menjual|penjualan|pendapatan|refund|komisi|upah|honor)\b',
    ).hasMatch(text)) {
      return 'income';
    }
    return 'expense';
  }

  static String? _inferCategory(
    String text,
    String type,
    List<String> categoryNames,
  ) {
    for (final name in [
      ...categoryNames,
    ]..sort((a, b) => b.length.compareTo(a.length))) {
      if (name.trim().isEmpty) continue;
      final pattern = RegExp(
        r'\b' + RegExp.escape(name.toLowerCase().trim()) + r'\b',
      );
      if (pattern.hasMatch(text)) return name;
    }

    if (type == 'income') {
      if (RegExp(r'\b(gaji|salary|upah|honor|komisi)\b').hasMatch(text)) {
        return 'Gaji';
      }
      if (RegExp(r'\b(bonus|thr|insentif)\b').hasMatch(text)) return 'Bonus';
      if (RegExp(r'\b(hadiah|gift|angpao|cashback|refund)\b').hasMatch(text)) {
        return 'Hadiah';
      }
      return 'Lainnya';
    }
    if (type == 'transfer') return null;

    if (RegExp(
      r'\b(makan|makanan|nasi|ayam|bakso|mie|mi|kopi|minum|minuman|jajan|snack|camilan|warung|resto|restoran|cafe|kafe|sarapan|lapar|buah|sayur|telur|roti|sate|soto|gado|pecel|pizza|burger|es krim)\b',
    ).hasMatch(text)) {
      return 'Makanan';
    }
    if (RegExp(
      r'\b(transport|transportasi|bensin|bbm|gojek|grab|ojek|ojol|taksi|taxi|parkir|bus|kereta|krl|mrt|lrt|tol|tiket|servis|tambal ban|oli)\b',
    ).hasMatch(text)) {
      return 'Transport';
    }
    if (RegExp(
      r'\b(belanja|baju|sepatu|sandal|celana|jaket|tokopedia|shopee|lazada|elektronik|gadget|hp|handphone)\b',
    ).hasMatch(text)) {
      return 'Belanja';
    }
    if (RegExp(
      r'\b(tagihan|listrik|pdam|wifi|internet|pulsa|kuota|langganan|sewa|kost|kos|iuran|bpjs|cicilan|utang|bayar air|bayar listrik)\b',
    ).hasMatch(text)) {
      return 'Tagihan';
    }
    if (RegExp(
      r'\b(hiburan|nonton|film|bioskop|game|konser|karaoke|netflix|spotify|liburan|wisata|rekreasi)\b',
    ).hasMatch(text)) {
      return 'Hiburan';
    }
    if (RegExp(
      r'\b(kesehatan|obat|dokter|rumah sakit|apotek|vitamin|klinik|terapi|cek up|cekup)\b',
    ).hasMatch(text)) {
      return 'Kesehatan';
    }
    if (RegExp(
      r'\b(pendidikan|buku|kuliah|sekolah|kursus|les|spp|ujian|seminar|pelatihan)\b',
    ).hasMatch(text)) {
      return 'Pendidikan';
    }
    return 'Lainnya';
  }

  static _TimeParse _extractDateAndTime(String text, DateTime now) {
    final spans = <_Span>[];
    var date = DateTime(now.year, now.month, now.day);
    int? hour;
    int? minute;

    final dayMonth = RegExp(
      r'\b(\d{1,2})\s+(januari|februari|maret|april|mei|juni|juli|agustus|september|oktober|november|desember)\b',
    ).firstMatch(text);
    if (dayMonth != null) {
      final day = int.tryParse(dayMonth.group(1)!) ?? 1;
      final month = _monthNumber(dayMonth.group(2)!);
      final parsed = DateTime(now.year, month, day);
      if (day >= 1 && day <= DateTime(now.year, month + 1, 0).day) {
        date = DateTime(now.year, month, day);
      } else {
        date = parsed;
      }
      spans.add(_Span(dayMonth.start, dayMonth.end));
    } else {
      final relative = RegExp(
        r'\b(kemarin lusa|kemarin|hari ini|tadi|besok|lusa)\b',
      ).firstMatch(text);
      if (relative != null) {
        final token = relative.group(1)!;
        if (token == 'kemarin') {
          date = date.subtract(const Duration(days: 1));
        } else if (token == 'kemarin lusa') {
          date = date.subtract(const Duration(days: 2));
        } else if (token == 'besok') {
          date = date.add(const Duration(days: 1));
        } else if (token == 'lusa') {
          date = date.add(const Duration(days: 2));
        }
        spans.add(_Span(relative.start, relative.end));
      }
    }

    final jamLewat = RegExp(
      r'\b(?:jam|pukul)\s*(\d{1,2})\s+lewat\s+(\d{1,2})(?:\s*(pagi|siang|sore|petang|malam))?\b',
    ).firstMatch(text);
    final jamBiasa = RegExp(
      r'\b(?:jam|pukul)\s*(\d{1,2})(?:[:.](\d{2}))?(?:\s*(pagi|siang|sore|petang|malam))?\b',
    ).firstMatch(text);
    if (jamLewat != null) {
      hour = int.tryParse(jamLewat.group(1)!) ?? 0;
      minute = int.tryParse(jamLewat.group(2)!) ?? 0;
      hour = _to24Hour(hour, jamLewat.group(3));
      spans.add(_Span(jamLewat.start, jamLewat.end));
    } else if (jamBiasa != null) {
      hour = int.tryParse(jamBiasa.group(1)!) ?? 0;
      minute = int.tryParse(jamBiasa.group(2) ?? '0') ?? 0;
      hour = _to24Hour(hour, jamBiasa.group(3));
      spans.add(_Span(jamBiasa.start, jamBiasa.end));
    } else {
      final period = RegExp(r'\btadi\s+(pagi|siang|sore|petang|malam)\b')
          .firstMatch(text);
      if (period != null) {
        hour = switch (period.group(1)) {
          'pagi' => 8,
          'siang' => 12,
          'sore' => 16,
          'petang' => 17,
          _ => 19,
        };
        minute = 0;
        spans.add(_Span(period.start, period.end));
      }
    }

    if (hour != null) {
      final safeHour = hour.clamp(0, 23);
      final safeMinute = (minute ?? 0).clamp(0, 59);
      date = DateTime(date.year, date.month, date.day, safeHour, safeMinute);
    } else {
      date = DateTime(date.year, date.month, date.day, now.hour, now.minute);
    }
    return _TimeParse(date, spans);
  }

  static int _to24Hour(int hour, String? period) {
    if (period == null) return hour;
    if (period == 'pagi') {
      return hour == 12 ? 0 : hour;
    }
    if (period == 'siang' || period == 'sore' || period == 'petang') {
      return hour >= 1 && hour <= 11 ? hour + 12 : hour;
    }
    if (period == 'malam') {
      if (hour == 12) return 0;
      return hour >= 1 && hour <= 11 ? hour + 12 : hour;
    }
    return hour;
  }

  static int _monthNumber(String name) {
    const months = {
      'januari': 1,
      'februari': 2,
      'maret': 3,
      'april': 4,
      'mei': 5,
      'juni': 6,
      'juli': 7,
      'agustus': 8,
      'september': 9,
      'oktober': 10,
      'november': 11,
      'desember': 12,
    };
    return months[name] ?? 1;
  }

  static _AmountMatch? _extractAmount(String text) {
    final suffix = RegExp(
      r'\b(\d+(?:[.,]\d+)?)\s*(juta|jt|ribu|rb|miliar|milyar|k|m)\b',
    ).firstMatch(text);
    if (suffix != null) {
      final number = double.tryParse(suffix.group(1)!.replaceAll(',', '.'));
      if (number != null) {
        final unit = suffix.group(2)!;
        final multiplier = switch (unit) {
          'juta' || 'jt' => 1000000,
          'ribu' || 'rb' || 'k' => 1000,
          'miliar' || 'milyar' => 1000000000,
          'm' => 1000000,
          _ => 1,
        };
        return _AmountMatch(
          (number * multiplier).round(),
          _Span(suffix.start, suffix.end),
        );
      }
    }

    final thousand = RegExp(r'\b\d{1,3}(?:[.,]\d{3})+\b').firstMatch(text);
    if (thousand != null) {
      final digits = thousand.group(0)!.replaceAll(RegExp(r'[.,]'), '');
      final value = int.tryParse(digits);
      if (value != null) {
        return _AmountMatch(value, _Span(thousand.start, thousand.end));
      }
    }

    final wordAmount = _extractWordAmount(text);
    if (wordAmount != null) return wordAmount;

    final plainMatches = RegExp(r'\b\d+\b').allMatches(text).toList();
    if (plainMatches.isNotEmpty) {
      RegExpMatch? chosen;
      for (final match in plainMatches.reversed) {
        final value = int.tryParse(match.group(0)!) ?? 0;
        if (value >= 100) {
          chosen = match;
          break;
        }
      }
      chosen ??= plainMatches.last;
      final value = int.tryParse(chosen.group(0)!) ?? 0;
      return _AmountMatch(value, _Span(chosen.start, chosen.end));
    }
    return null;
  }

  static _AmountMatch? _extractWordAmount(String text) {
    const numbers = <String, int>{
      'satu': 1,
      'dua': 2,
      'tiga': 3,
      'empat': 4,
      'lima': 5,
      'enam': 6,
      'tujuh': 7,
      'delapan': 8,
      'sembilan': 9,
      'sepuluh': 10,
      'sebelas': 11,
      'seratus': 100,
      'seribu': 1000,
      'sejuta': 1000000,
    };
    const units = {'puluh', 'ratus', 'ribu', 'juta', 'miliar', 'milyar'};
    final wordPattern = RegExp(
      r'\b(?:(?:satu|dua|tiga|empat|lima|enam|tujuh|delapan|sembilan|sepuluh|sebelas|seratus|seribu|sejuta|puluh|ratus|ribu|juta|miliar|milyar)\s*)+',
    );
    for (final match in wordPattern.allMatches(text)) {
      final raw = match.group(0)!.trim();
      if (!units.any((u) => raw.contains(u))) continue;

      var total = 0;
      var hundreds = 0;
      var current = 0;
      for (final token in raw.split(RegExp(r'\s+'))) {
        final value = numbers[token];
        if (value != null) {
          if (current >= 100 && value < 10) {
            hundreds += current;
            current = value;
          } else {
            current += value;
          }
        } else if (token == 'puluh') {
          current = (current == 0 ? 1 : current) * 10;
        } else if (token == 'ratus') {
          current = (current == 0 ? 1 : current) * 100;
        } else if (token == 'ribu') {
          total += (hundreds + current == 0 ? 1 : hundreds + current) * 1000;
          hundreds = 0;
          current = 0;
        } else if (token == 'juta') {
          total += (hundreds + current == 0 ? 1 : hundreds + current) * 1000000;
          hundreds = 0;
          current = 0;
        } else if (token == 'miliar' || token == 'milyar') {
          total +=
              (hundreds + current == 0 ? 1 : hundreds + current) * 1000000000;
          hundreds = 0;
          current = 0;
        }
      }
      total += hundreds + current;
      if (total > 0) {
        return _AmountMatch(total, _Span(match.start, match.end));
      }
    }
    return null;
  }

  static _WalletParse _extractWallet(
    String masked,
    String type,
    List<String> walletNames,
  ) {
    final spans = <_Span>[];
    final knownMatches = <({String name, int start, int end})>[];
    final sortedNames = [...walletNames]
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final name in sortedNames) {
      final trimmed = name.trim();
      if (trimmed.isEmpty) continue;
      final matches = RegExp(
        r'\b' + RegExp.escape(trimmed.toLowerCase()) + r'\b',
      ).allMatches(masked);
      for (final match in matches) {
        knownMatches.add((name: trimmed, start: match.start, end: match.end));
      }
    }
    knownMatches.sort((a, b) => a.start.compareTo(b.start));
    for (final match in knownMatches) {
      spans.add(_Span(match.start, match.end));
    }

    if (type == 'transfer') {
      String? fromHint;
      String? toHint;
      final dari = RegExp(
        r'\bdari\s+(?:dompet\s+|rekening\s+)?([a-z0-9]+(?:\s+(?!ke\b|dari\b|untuk\b|buat\b|dengan\b|di\b)[a-z0-9]+)?)',
      ).firstMatch(masked);
      final ke = RegExp(
        r'\bke\s+(?:dompet\s+|rekening\s+)?([a-z0-9]+(?:\s+(?!dari\b|untuk\b|buat\b|dengan\b|di\b)[a-z0-9]+)?)',
      ).firstMatch(masked);
      if (dari != null) {
        fromHint = _cleanEntityName(dari.group(1)!);
        spans.add(_Span(dari.start, dari.end));
      }
      if (ke != null) {
        toHint = _cleanEntityName(ke.group(1)!);
        spans.add(_Span(ke.start, ke.end));
      }
      if ((fromHint == null || toHint == null) && knownMatches.isNotEmpty) {
        if (knownMatches.length >= 2) {
          fromHint ??= knownMatches.first.name;
          toHint ??= knownMatches[1].name;
        } else {
          fromHint ??= knownMatches.first.name;
        }
      }
      fromHint = _canonicalWalletName(fromHint, knownMatches);
      toHint = _canonicalWalletName(toHint, knownMatches);
      return _WalletParse(
        fromHint?.isNotEmpty == true ? fromHint : null,
        toHint?.isNotEmpty == true ? toHint : null,
        spans,
      );
    }

    String? walletHint;
    if (knownMatches.isNotEmpty) {
      walletHint = knownMatches.first.name;
    } else {
      final phrase = RegExp(
        r'\b(?:pakai|pake|via|dengan|menggunakan|lewat)\s+(?:dompet\s+|rekening\s+)?([a-z0-9]+)',
      ).firstMatch(masked);
      if (phrase != null) {
        walletHint = _cleanEntityName(phrase.group(1)!);
        spans.add(_Span(phrase.start, phrase.end));
      } else {
        final dompet = RegExp(r'\b(?:dompet|rekening)\s+([a-z0-9]+)')
            .firstMatch(masked);
        if (dompet != null) {
          walletHint = _cleanEntityName(dompet.group(1)!);
          spans.add(_Span(dompet.start, dompet.end));
        }
      }
    }
    walletHint = _canonicalWalletName(walletHint, knownMatches);
    return _WalletParse(
      walletHint?.isNotEmpty == true ? walletHint : null,
      null,
      spans,
    );
  }

  static String? _canonicalWalletName(
    String? hint,
    List<({String name, int start, int end})> knownMatches,
  ) {
    if (hint == null) return null;
    final lower = hint.trim().toLowerCase();
    if (lower.isEmpty) return hint;
    for (final match in knownMatches) {
      if (match.name.toLowerCase() == lower) return match.name;
    }
    return hint;
  }

  static _NoteParse? _extractNote(String masked) {
    const stopWords = {
      'dan',
      'yang',
      'untuk',
      'buat',
      'tapi',
      'karena',
      'soalnya',
      'dengan',
      'pakai',
      'pake',
      'via',
      'sama',
      'terus',
      'lalu',
      'saja',
      'aja',
    };

    String trimNote(String raw) {
      final tokens = raw.trim().split(RegExp(r'\s+'));
      final kept = <String>[];
      for (final token in tokens) {
        if (stopWords.contains(token.toLowerCase())) break;
        kept.add(token);
      }
      return kept.join(' ');
    }

    final dekat = RegExp(
      r'\b(?:di\s+)?(?:dekat|deket)\s+([a-z0-9]+(?:\s+[a-z0-9]+){0,4})',
    ).firstMatch(masked);
    if (dekat != null) {
      final raw = dekat.group(1)!;
      final trimmed = trimNote(raw);
      if (trimmed.isNotEmpty) {
        final groupStart = dekat.start + dekat.group(0)!.length - raw.length;
        final end = groupStart + trimmed.length;
        final normalized = trimmed.replaceAll(RegExp(r'\bdeket\b'), 'dekat');
        return _NoteParse(
          'Dekat ${normalized.toLowerCase()}',
          _Span(dekat.start, end),
        );
      }
    }

    final di = RegExp(r'\bdi\s+([a-z0-9]+(?:\s+[a-z0-9]+){0,3})')
        .firstMatch(masked);
    if (di != null) {
      final raw = di.group(1)!;
      final trimmed = trimNote(raw);
      if (trimmed.isNotEmpty) {
        final groupStart = di.start + di.group(0)!.length - raw.length;
        final end = groupStart + trimmed.length;
        return _NoteParse('Di ${trimmed.toLowerCase()}', _Span(di.start, end));
      }
    }
    return null;
  }

  static String _extractTitle(
    String masked,
    String type,
    String? categoryHint,
  ) {
    const fillers = {
      'saya',
      'aku',
      'gue',
      'gw',
      'kami',
      'kita',
      'tolong',
      'mohon',
      'catat',
      'catatkan',
      'transaksi',
      'sebesar',
      'senilai',
      'nominal',
      'harga',
      'total',
      'saja',
      'aja',
      'dong',
      'deh',
      'ya',
      'sih',
      'kok',
      'yang',
      'dan',
      'di',
      'ke',
      'dari',
      'untuk',
      'buat',
      'dengan',
      'pakai',
      'pake',
      'via',
      'menggunakan',
      'lewat',
      'dompet',
      'rekening',
      'kategori',
      'uang',
      'duit',
      'rp',
      'rupiah',
      'tanggal',
      'tgl',
      'jam',
      'pukul',
    };
    const leadingVerbs = {
      'beli',
      'membeli',
      'beliin',
      'belikan',
      'bayar',
      'membayar',
      'terima',
      'menerima',
      'dapat',
      'dapet',
      'kirim',
      'mengirim',
      'transfer',
      'pindah',
      'pindahkan',
      'jual',
      'menjual',
      'tambah',
      'tambahin',
      'catat',
      'catatkan',
    };

    final tokens = masked
        .split(RegExp(r'\s+'))
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty && !fillers.contains(e))
        .toList();
    while (tokens.length > 1 && leadingVerbs.contains(tokens.first)) {
      tokens.removeAt(0);
    }

    if (tokens.isEmpty) {
      if (type == 'transfer') return 'Transfer';
      if (type == 'income') return categoryHint ?? 'Pemasukan';
      return categoryHint ?? 'Pengeluaran';
    }
    return _sentenceCase(tokens.join(' '));
  }

  static String _cleanEntityName(String raw) {
    const stopWords = {
      'baru',
      'dengan',
      'saldo',
      'isi',
      'awal',
      'rp',
      'sebesar',
      'senilai',
      'yang',
      'bernama',
      'nama',
      'dompet',
      'rekening',
      'wallet',
      'untuk',
      'buat',
      'target',
      'selama',
      'sampai',
      'tanggal',
      'deadline',
      'tenggat',
    };
    final tokens = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    final kept = <String>[];
    for (final token in tokens) {
      if (stopWords.contains(token.toLowerCase())) {
        if (kept.isNotEmpty) break;
        continue;
      }
      kept.add(token);
    }
    return kept.take(4).join(' ');
  }

  static String _beautifyName(String raw) {
    const special = {
      'gopay': 'GoPay',
      'ovo': 'OVO',
      'dana': 'DANA',
      'shopeepay': 'ShopeePay',
      'linkaja': 'LinkAja',
      'bca': 'BCA',
      'bri': 'BRI',
      'bni': 'BNI',
      'bsi': 'BSI',
      'mandiri': 'Mandiri',
      'cimb': 'CIMB',
    };
    return raw
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .map((word) {
          final lower = word.toLowerCase();
          if (special.containsKey(lower)) return special[lower]!;
          return word[0].toUpperCase() + word.substring(1);
        })
        .join(' ');
  }

  static String _sentenceCase(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed[0].toUpperCase() + trimmed.substring(1).toLowerCase();
  }
}
