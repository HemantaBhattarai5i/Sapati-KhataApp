/// Nepali digits, Devanagari number formatting and amount-in-words helpers.
///
/// The app deliberately keeps numbers in the local style: Devanagari digits
/// and the South Asian grouping used in Nepal (1,00,000 rather than 100,000).
/// When the interface is switched to English the same grouping is kept but
/// the digits and unit names become ASCII/English, so a bank or office can
/// read the numbers without transliteration.
library;

import 'app_language.dart';

const List<String> nepaliDigits = [
  '०',
  '१',
  '२',
  '३',
  '४',
  '५',
  '६',
  '७',
  '८',
  '९',
];

/// Replaces every ASCII digit in [value] with its Devanagari counterpart.
String toNepaliDigits(Object? value) {
  final text = value?.toString() ?? '';
  return text.replaceAllMapped(
    RegExp(r'[0-9]'),
    (match) => nepaliDigits[int.parse(match[0]!)],
  );
}

/// Digits for display: Devanagari in Nepali/Hindi, ASCII in English.
String localizeDigits(Object? value) =>
    isEnglish ? (value?.toString() ?? '') : toNepaliDigits(value);

/// Converts Devanagari digits back to ASCII, so pasted text can be parsed.
String toAsciiDigits(String value) {
  var result = value;
  for (var i = 0; i < nepaliDigits.length; i++) {
    result = result.replaceAll(nepaliDigits[i], '$i');
  }
  return result;
}

String _groupIndian(String digits) {
  if (digits.length <= 3) return digits;
  final lastThree = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '${groups.join(',')},$lastThree';
}

/// Formats a number with local digits and lakh/crore grouping.
///
/// `formatNumber(124000)` -> `१,२४,०००`
String formatNumber(
  num value, {
  int decimals = 0,
  bool? nepali,
  bool grouping = true,
}) {
  final useNepali = nepali ?? !isEnglish;
  final negative = value < 0;
  final fixed = value.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final integer = grouping ? _groupIndian(parts[0]) : parts[0];
  final decimal = parts.length > 1 ? '.${parts[1]}' : '';
  final text = '${negative ? '-' : ''}$integer$decimal';
  return useNepali ? toNepaliDigits(text) : text;
}

/// `formatMoney(124000)` -> `रु १,२४,०००.००` (or `Rs 124,000.00` in English).
String formatMoney(
  num value, {
  bool symbol = true,
  bool decimals = true,
  bool? nepali,
}) {
  final useNepali = nepali ?? !isEnglish;
  final text = formatNumber(
    value,
    decimals: decimals ? 2 : 0,
    nepali: useNepali,
  );
  if (!symbol) return text;
  return '${isEnglish ? 'Rs' : 'रु'} $text';
}

/// Short form for dashboard cards: `रु १.२५ लाख` / `Rs 1.25 lakh`.
String formatMoneyCompact(num value, {bool? nepali}) {
  final useNepali = nepali ?? !isEnglish;
  final abs = value.abs();
  String body;
  if (abs >= 10000000) {
    body =
        '${formatNumber(abs / 10000000, decimals: 2, nepali: useNepali)} '
        '${isEnglish ? 'crore' : 'करोड'}';
  } else if (abs >= 100000) {
    body =
        '${formatNumber(abs / 100000, decimals: 2, nepali: useNepali)} '
        '${isEnglish ? 'lakh' : 'लाख'}';
  } else if (abs >= 1000) {
    body =
        '${formatNumber(abs / 1000, decimals: 1, nepali: useNepali)} '
        '${isEnglish ? 'thousand' : 'हजार'}';
  } else {
    body = formatNumber(abs, decimals: 0, nepali: useNepali);
  }
  return '${value < 0 ? '-' : ''}${isEnglish ? 'Rs' : 'रु'} $body';
}

/// `formatPercent(24)` -> `२४%`
String formatPercent(num value, {bool? nepali}) {
  final text = formatNumber(
    value,
    decimals: value == value.roundToDouble() ? 0 : 2,
    nepali: nepali ?? !isEnglish,
  );
  return '$text%';
}

const List<String> _ones = [
  '',
  'एक',
  'दुई',
  'तीन',
  'चार',
  'पाँच',
  'छ',
  'सात',
  'आठ',
  'नौ',
  'दस',
  'एघार',
  'बाह्र',
  'तेह्र',
  'चौध',
  'पन्ध्र',
  'सोह्र',
  'सत्र',
  'अठार',
  'उन्नाइस',
  'बीस',
  'एक्काइस',
  'बाइस',
  'तेइस',
  'चौबीस',
  'पच्चीस',
  'छब्बीस',
  'सत्ताइस',
  'अठ्ठाइस',
  'उनन्तीस',
  'तीस',
  'एकतीस',
  'बत्तीस',
  'तेत्तीस',
  'चौँतीस',
  'पैँतीस',
  'छत्तीस',
  'सैँतीस',
  'अठतीस',
  'उनन्चालीस',
  'चालीस',
  'एकचालीस',
  'बयालीस',
  'त्रिचालीस',
  'चवालीस',
  'पैँतालीस',
  'छयालीस',
  'सतचालीस',
  'अठचालीस',
  'उनन्चास',
  'पचास',
  'एकाउन्न',
  'बाउन्न',
  'त्रिपन्न',
  'चौवन्न',
  'पचपन्न',
  'छपन्न',
  'सन्ताउन्न',
  'अन्ठाउन्न',
  'उनन्साठी',
  'साठी',
  'एकसट्ठी',
  'बयसट्ठी',
  'त्रिसट्ठी',
  'चौंसट्ठी',
  'पैंसट्ठी',
  'छयसट्ठी',
  'सतसट्ठी',
  'अठसट्ठी',
  'उनन्सत्तरी',
  'सत्तरी',
  'एकहत्तर',
  'बहत्तर',
  'त्रिहत्तर',
  'चौहत्तर',
  'पचहत्तर',
  'छयहत्तर',
  'सतहत्तर',
  'अठहत्तर',
  'उनासी',
  'असी',
  'एकासी',
  'बयासी',
  'त्रियासी',
  'चौरासी',
  'पचासी',
  'छयासी',
  'सतासी',
  'अठासी',
  'उनान्नब्बे',
  'नब्बे',
  'एकान्नब्बे',
  'बयान्नब्बे',
  'त्रियान्नब्बे',
  'चौरान्नब्बे',
  'पन्चान्नब्बे',
  'छयान्नब्बे',
  'सन्तान्नब्बे',
  'अन्ठान्नब्बे',
  'उनान्सय',
];

String _twoDigits(int n) => _ones[n];

String _threeDigits(int n) {
  if (n < 100) return _twoDigits(n);
  final hundred = n ~/ 100;
  final rest = n % 100;
  final head = '${_ones[hundred]} सय';
  return rest == 0 ? head : '$head ${_twoDigits(rest)}';
}

const List<String> _englishSmall = [
  'zero',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine',
  'ten',
  'eleven',
  'twelve',
  'thirteen',
  'fourteen',
  'fifteen',
  'sixteen',
  'seventeen',
  'eighteen',
  'nineteen',
];

const List<String> _englishTens = [
  '',
  '',
  'twenty',
  'thirty',
  'forty',
  'fifty',
  'sixty',
  'seventy',
  'eighty',
  'ninety',
];

String _englishUnder100(int n) {
  if (n < 20) return _englishSmall[n];
  final tens = _englishTens[n ~/ 10];
  final rest = n % 10;
  return rest == 0 ? tens : '$tens-$rest';
}

String _englishUnder1000(int n) {
  if (n < 100) return _englishUnder100(n);
  final hundred = n ~/ 100;
  final rest = n % 100;
  final head = '${_englishSmall[hundred]} hundred';
  return rest == 0 ? head : '$head ${_englishUnder100(rest)}';
}

String _capitalize(String value) =>
    value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

/// Writes an amount in Nepali words, as needed on a traditional tamasuk.
///
/// `amountInWords(124000)` ->
/// `एक लाख चौबीस हजार रुपैयाँ मात्र`
String amountInWords(num amount) {
  if (amount.isNaN || amount.isInfinite) return '';
  final negative = amount < 0;
  var rupees = amount.abs().floor();
  var paisa = ((amount.abs() - rupees) * 100).round();
  if (paisa >= 100) {
    rupees += 1;
    paisa = 0;
  }

  final parts = <String>[];
  final crore = rupees ~/ 10000000;
  final lakh = (rupees ~/ 100000) % 100;
  final thousand = (rupees ~/ 1000) % 100;
  final hundred = rupees % 1000;

  if (isEnglish) {
    if (crore > 0) parts.add('${_englishUnder1000(crore)} crore');
    if (lakh > 0) parts.add('${_englishUnder100(lakh)} lakh');
    if (thousand > 0) parts.add('${_englishUnder100(thousand)} thousand');
    if (hundred > 0) parts.add(_englishUnder1000(hundred));
    if (parts.isEmpty) parts.add('zero');
    var words = '${parts.join(' ')} rupees';
    if (paisa > 0) words = '$words and ${_englishUnder100(paisa)} paisa';
    words = '${_capitalize(words)} only';
    return negative ? 'Minus $words' : words;
  }

  if (crore > 0) {
    // Crores can themselves exceed 99; recurse for the leading group.
    parts.add('${_threeDigits(crore)} करोड');
  }
  if (lakh > 0) parts.add('${_twoDigits(lakh)} लाख');
  if (thousand > 0) parts.add('${_twoDigits(thousand)} हजार');
  if (hundred > 0) parts.add(_threeDigits(hundred));

  if (parts.isEmpty) parts.add('शून्य');
  var words = '${parts.join(' ')} रुपैयाँ';
  if (paisa > 0) words = '$words ${_twoDigits(paisa)} पैसा';
  words = '$words मात्र';
  return negative ? 'माइनस $words' : words;
}

/// A friendly label for the rate: 24% is Rs 2 per hundred per month.
String rateExplainer(double annualRate) {
  final perHundredMonthly = annualRate / 12;
  final yearly = annualRate * 1000; // per lakh
  final yearlyText = formatMoney(yearly, decimals: false);
  if (isEnglish) {
    return '$yearlyText a year on Rs 1 lakh '
        '(${formatNumber(perHundredMonthly, decimals: 2)} rupees per hundred '
        'per month)';
  }
  return '१ लाखमा वर्षको $yearlyText '
      '(${formatNumber(perHundredMonthly, decimals: 2)} रुपैयाँ प्रति सय मासिक)';
}
