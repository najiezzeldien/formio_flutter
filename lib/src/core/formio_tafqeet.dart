import 'formio_currency_preset.dart';
import 'formio_decimal.dart';

/// Deterministic, exact-[FormioDecimal] bilingual (`ar` / `en`) monetary
/// amount-in-words converter ("Tafqeet" / التفقيط المالي).
///
/// Operates strictly on [BigInt] integer and minor-unit components so monetary
/// spelling never suffers from binary `double` rounding drift, supporting
/// 2-decimal currencies (`SAR`, `USD`, `EUR`) and 3-decimal currencies (`LYD`).
abstract final class FormioTafqeet {
  static final Map<
    String,
    ({
      String arSingular,
      String arDual,
      String arPlural,
      String arAccusative,
      String arMinorSingular,
      String arMinorDual,
      String arMinorPlural,
      String arMinorAccusative,
      bool arMajorFeminine,
      bool arMinorFeminine,
      String enSingular,
      String enPlural,
      String enMinorSingular,
      String enMinorPlural,
    })
  >
  _units =
      <
        String,
        ({
          String arSingular,
          String arDual,
          String arPlural,
          String arAccusative,
          String arMinorSingular,
          String arMinorDual,
          String arMinorPlural,
          String arMinorAccusative,
          bool arMajorFeminine,
          bool arMinorFeminine,
          String enSingular,
          String enPlural,
          String enMinorSingular,
          String enMinorPlural,
        })
      >{
        'SAR': (
          arSingular: 'ريال سعودي',
          arDual: 'ريالان سعوديان',
          arPlural: 'ريالات سعودية',
          arAccusative: 'ريالاً سعودياً',
          arMinorSingular: 'هللة',
          arMinorDual: 'هللتان',
          arMinorPlural: 'هللات',
          arMinorAccusative: 'هللة',
          arMajorFeminine: false,
          arMinorFeminine: true,
          enSingular: 'Saudi Riyal',
          enPlural: 'Saudi Riyals',
          enMinorSingular: 'Halala',
          enMinorPlural: 'Halalas',
        ),
        'LYD': (
          arSingular: 'دينار ليبي',
          arDual: 'ديناران ليبيان',
          arPlural: 'دنانير ليبية',
          arAccusative: 'ديناراً ليبياً',
          arMinorSingular: 'درهم',
          arMinorDual: 'درهمان',
          arMinorPlural: 'دراهم',
          arMinorAccusative: 'درهماً',
          arMajorFeminine: false,
          arMinorFeminine: false,
          enSingular: 'Libyan Dinar',
          enPlural: 'Libyan Dinars',
          enMinorSingular: 'Dirham',
          enMinorPlural: 'Dirhams',
        ),
        'USD': (
          arSingular: 'دولار أمريكي',
          arDual: 'دولاران أمريكيان',
          arPlural: 'دولارات أمريكية',
          arAccusative: 'دولاراً أمريكياً',
          arMinorSingular: 'سنت',
          arMinorDual: 'سنتان',
          arMinorPlural: 'سنتات',
          arMinorAccusative: 'سنتاً',
          arMajorFeminine: false,
          arMinorFeminine: false,
          enSingular: 'US Dollar',
          enPlural: 'US Dollars',
          enMinorSingular: 'Cent',
          enMinorPlural: 'Cents',
        ),
        'EUR': (
          arSingular: 'يورو',
          arDual: 'يوروهان',
          arPlural: 'يوروهات',
          arAccusative: 'يورو',
          arMinorSingular: 'سنت',
          arMinorDual: 'سنتان',
          arMinorPlural: 'سنتات',
          arMinorAccusative: 'سنتاً',
          arMajorFeminine: false,
          arMinorFeminine: false,
          enSingular: 'Euro',
          enPlural: 'Euros',
          enMinorSingular: 'Cent',
          enMinorPlural: 'Cents',
        ),
      };

  // 999,999,999,999 (up to hundreds of billions).
  static final BigInt _maxSupportedMajor = BigInt.parse('999999999999');

  /// Converts [amount] into localized Arabic (`ar`) or English (`en`) words
  /// using [currencyCode] (such as `'SAR'`, `'LYD'`, `'USD'`, `'EUR'`).
  ///
  /// Returns an empty string if [amount] cannot be parsed as a [FormioDecimal]
  /// or exceeds `999,999,999,999`.
  static String format(
    Object? amount, {
    String? currencyCode,
    String locale = 'ar',
    int? overrideDecimalDigits,
  }) {
    final decimal = FormioDecimal.tryParse(amount);
    if (decimal == null) return '';

    final preset = FormioCurrencyPreset.fromCode(
      currencyCode,
      overrideDecimalDigits: overrideDecimalDigits,
    );
    final quantized = decimal.round(
      decimalDigits: preset.decimalDigits,
      roundingMode: preset.roundingMode,
    );
    final isNegative = quantized.isNegative;
    final totalMinor = quantized
        .toMinorUnits(
          decimalDigits: preset.decimalDigits,
          roundingMode: preset.roundingMode,
        )
        .abs();

    final scaleFactor = BigInt.from(10).pow(preset.decimalDigits);
    final major = preset.decimalDigits > 0
        ? totalMinor ~/ scaleFactor
        : totalMinor;
    final minor = preset.decimalDigits > 0
        ? (totalMinor % scaleFactor).toInt()
        : 0;

    if (major > _maxSupportedMajor) {
      return preset.format(quantized);
    }

    final majorInt = major.toInt();
    final isArabic = locale.trim().toLowerCase().startsWith('ar');
    return isArabic
        ? _formatArabic(
            major: majorInt,
            minor: minor,
            code: preset.code,
            isNegative: isNegative,
          )
        : _formatEnglish(
            major: majorInt,
            minor: minor,
            code: preset.code,
            isNegative: isNegative,
          );
  }

  static String _formatArabic({
    required int major,
    required int minor,
    required String code,
    required bool isNegative,
  }) {
    final unit = _units[code];
    final majorSingular = unit?.arSingular ?? code;
    final majorDual = unit?.arDual ?? '$code اثنان';
    final majorPlural = unit?.arPlural ?? code;
    final majorAccusative = unit?.arAccusative ?? code;
    final majorFem = unit?.arMajorFeminine ?? false;

    final parts = <String>[];
    if (major > 0 || minor == 0) {
      parts.add(
        _arabicCountedPhrase(
          major,
          singular: majorSingular,
          dual: majorDual,
          plural: majorPlural,
          accusative: majorAccusative,
          feminine: majorFem,
        ),
      );
    }

    if (minor > 0) {
      final minorSingular = unit?.arMinorSingular ?? 'جزء';
      final minorDual = unit?.arMinorDual ?? 'جزءان';
      final minorPlural = unit?.arMinorPlural ?? 'أجزاء';
      final minorAccusative = unit?.arMinorAccusative ?? 'جزءاً';
      final minorFem = unit?.arMinorFeminine ?? false;
      parts.add(
        _arabicCountedPhrase(
          minor,
          singular: minorSingular,
          dual: minorDual,
          plural: minorPlural,
          accusative: minorAccusative,
          feminine: minorFem,
        ),
      );
    }

    final signPrefix = isNegative ? 'سالب ' : '';
    return 'فقط $signPrefix${parts.join(' و')} لا غير';
  }

  static String _arabicCountedPhrase(
    int n, {
    required String singular,
    required String dual,
    required String plural,
    required String accusative,
    required bool feminine,
  }) {
    if (n == 0) return 'صفر $singular';
    if (n == 1) return singular;
    if (n == 2) return dual;
    final words = _arabicIntegerToWords(n, feminine: feminine);
    final mod100 = n % 100;
    if (mod100 >= 3 && mod100 <= 10) {
      return '$words $plural';
    }
    if (mod100 >= 11 && mod100 <= 99) {
      return '$words $accusative';
    }
    return '$words $singular';
  }

  static const List<String> _arMascOnes = <String>[
    '',
    'واحد',
    'اثنان',
    'ثلاثة',
    'أربعة',
    'خمسة',
    'ستة',
    'سبعة',
    'ثمانية',
    'تسعة',
  ];

  static const List<String> _arFemOnes = <String>[
    '',
    'إحدى',
    'اثنتان',
    'ثلاث',
    'أربع',
    'خمس',
    'ست',
    'سبع',
    'ثمان',
    'تسع',
  ];

  static const List<String> _arTens = <String>[
    '',
    'عشرة',
    'عشرون',
    'ثلاثون',
    'أربعون',
    'خمسون',
    'ستون',
    'سبعون',
    'ثمانون',
    'تسعون',
  ];

  static const List<String> _arHundreds = <String>[
    '',
    'مائة',
    'مائتان',
    'ثلاثمائة',
    'أربعمائة',
    'خمسمائة',
    'ستمائة',
    'سبعمائة',
    'ثمانمائة',
    'تسعمائة',
  ];

  static String _arabicTriplet(int n, {required bool feminine}) {
    assert(n >= 0 && n <= 999);
    if (n == 0) return '';
    final h = n ~/ 100;
    final rem = n % 100;
    final segments = <String>[];
    if (h > 0) {
      segments.add(_arHundreds[h]);
    }
    if (rem > 0) {
      segments.add(_arabicUnderHundred(rem, feminine: feminine));
    }
    return segments.join(' و');
  }

  static String _arabicUnderHundred(int n, {required bool feminine}) {
    assert(n >= 1 && n <= 99);
    final ones = feminine ? _arFemOnes : _arMascOnes;
    if (n < 10) {
      return n == 1 && feminine ? 'واحدة' : ones[n];
    }
    if (n == 10) {
      return feminine ? 'عشر' : 'عشرة';
    }
    if (n == 11) {
      return feminine ? 'إحدى عشرة' : 'أحد عشر';
    }
    if (n == 12) {
      return feminine ? 'اثنتا عشرة' : 'اثنا عشر';
    }
    if (n < 20) {
      final unitWord = ones[n - 10];
      return feminine ? '$unitWord عشرة' : '$unitWord عشر';
    }
    final u = n % 10;
    final t = n ~/ 10;
    if (u == 0) return _arTens[t];
    return '${ones[u]} و${_arTens[t]}';
  }

  static String _arabicScaleGroup(
    int groupValue, {
    required String singular,
    required String dual,
    required String plural,
    required String accusative,
  }) {
    if (groupValue == 0) return '';
    if (groupValue == 1) return singular;
    if (groupValue == 2) return dual;
    final words = _arabicTriplet(groupValue, feminine: false);
    final mod100 = groupValue % 100;
    if (mod100 >= 3 && mod100 <= 10) {
      return '$words $plural';
    }
    if (mod100 >= 11) {
      return '$words $accusative';
    }
    return '$words $singular';
  }

  static String _arabicIntegerToWords(int n, {required bool feminine}) {
    if (n == 0) return 'صفر';
    final billions = n ~/ 1000000000;
    final millions = (n ~/ 1000000) % 1000;
    final thousands = (n ~/ 1000) % 1000;
    final remainder = n % 1000;

    final groups = <String>[
      if (billions > 0)
        _arabicScaleGroup(
          billions,
          singular: 'مليار',
          dual: 'ملياران',
          plural: 'مليارات',
          accusative: 'ملياراً',
        ),
      if (millions > 0)
        _arabicScaleGroup(
          millions,
          singular: 'مليون',
          dual: 'مليونان',
          plural: 'ملايين',
          accusative: 'مليوناً',
        ),
      if (thousands > 0)
        _arabicScaleGroup(
          thousands,
          singular: 'ألف',
          dual: 'ألفان',
          plural: 'آلاف',
          accusative: 'ألفاً',
        ),
      if (remainder > 0) _arabicTriplet(remainder, feminine: feminine),
    ];
    return groups.join(' و');
  }

  static String _formatEnglish({
    required int major,
    required int minor,
    required String code,
    required bool isNegative,
  }) {
    final unit = _units[code];
    final majorLabel = major == 1
        ? (unit?.enSingular ?? code)
        : (unit?.enPlural ?? code);
    final parts = <String>[];
    if (major > 0 || minor == 0) {
      parts.add('${_englishIntegerToWords(major)} $majorLabel');
    }
    if (minor > 0) {
      final minorLabel = minor == 1
          ? (unit?.enMinorSingular ?? 'Unit')
          : (unit?.enMinorPlural ?? 'Units');
      parts.add('${_englishIntegerToWords(minor)} $minorLabel');
    }
    final signPrefix = isNegative ? 'Negative ' : '';
    return '$signPrefix${parts.join(' and ')} Only';
  }

  static const List<String> _enUnderTwenty = <String>[
    'Zero',
    'One',
    'Two',
    'Three',
    'Four',
    'Five',
    'Six',
    'Seven',
    'Eight',
    'Nine',
    'Ten',
    'Eleven',
    'Twelve',
    'Thirteen',
    'Fourteen',
    'Fifteen',
    'Sixteen',
    'Seventeen',
    'Eighteen',
    'Nineteen',
  ];

  static const List<String> _enTens = <String>[
    '',
    '',
    'Twenty',
    'Thirty',
    'Forty',
    'Fifty',
    'Sixty',
    'Seventy',
    'Eighty',
    'Ninety',
  ];

  static String _englishTriplet(int n) {
    assert(n >= 1 && n <= 999);
    final parts = <String>[];
    final h = n ~/ 100;
    final rem = n % 100;
    if (h > 0) {
      parts.add('${_enUnderTwenty[h]} Hundred');
    }
    if (rem > 0) {
      if (rem < 20) {
        parts.add(_enUnderTwenty[rem]);
      } else {
        final t = rem ~/ 10;
        final u = rem % 10;
        parts.add(u == 0 ? _enTens[t] : '${_enTens[t]}-${_enUnderTwenty[u]}');
      }
    }
    return parts.join(' ');
  }

  static String _englishIntegerToWords(int n) {
    if (n == 0) return 'Zero';
    final billions = n ~/ 1000000000;
    final millions = (n ~/ 1000000) % 1000;
    final thousands = (n ~/ 1000) % 1000;
    final remainder = n % 1000;

    final groups = <String>[
      if (billions > 0) '${_englishTriplet(billions)} Billion',
      if (millions > 0) '${_englishTriplet(millions)} Million',
      if (thousands > 0) '${_englishTriplet(thousands)} Thousand',
      if (remainder > 0) _englishTriplet(remainder),
    ];
    return groups.join(' ');
  }
}
