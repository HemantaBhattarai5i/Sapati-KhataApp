import 'app_language.dart';
import 'bs_data.dart';
import 'nepali_text.dart';

/// A date in the Bikram Sambat (वि.सं.) calendar.
///
/// Dates are stored in the app as Gregorian [DateTime] values and converted
/// only for display and input. The conversion table covers BS 1990–2099,
/// which is far beyond the lifetime of any loan recorded here.
class BsDate implements Comparable<BsDate> {
  const BsDate(this.year, this.month, this.day);

  final int year;
  final int month; // 1 = Baishakh ... 12 = Chaitra
  final int day;

  static const int firstYear = 1990;
  static const int lastYear = 2099;

  static const List<String> monthNames = [
    'बैशाख',
    'जेठ',
    'असार',
    'साउन',
    'भदौ',
    'असोज',
    'कात्तिक',
    'मंसिर',
    'पुष',
    'माघ',
    'फागुन',
    'चैत',
  ];

  static const List<String> monthNamesEnglish = [
    'Baishakh',
    'Jestha',
    'Ashadh',
    'Shrawan',
    'Bhadra',
    'Ashwin',
    'Kartik',
    'Mangsir',
    'Poush',
    'Magh',
    'Falgun',
    'Chaitra',
  ];

  static const List<String> weekdayNames = [
    'आइतबार',
    'सोमबार',
    'मंगलबार',
    'बुधबार',
    'बिहीबार',
    'शुक्रबार',
    'शनिबार',
  ];

  static const List<String> weekdayNamesEnglish = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  /// BS 2081-01-01 (Nepali New Year 2081) was 13 April 2024.
  static final DateTime _anchorAd = DateTime.utc(2024, 4, 13);
  static final int _anchorAbsoluteDays = _absoluteDays(2081, 1, 1);

  static int _absoluteDays(int year, int month, int day) {
    final yearData = bsYearData[year];
    if (yearData == null) {
      throw ArgumentError('BS year $year is outside the supported calendar.');
    }
    var total = 0;
    for (var y = firstYear; y < year; y++) {
      total += bsYearData[y]![0];
    }
    for (var m = 1; m < month; m++) {
      total += yearData[m];
    }
    return total + day - 1;
  }

  static int daysInMonth(int year, int month) {
    final data = bsYearData[year];
    if (data == null || month < 1 || month > 12) return 30;
    return data[month];
  }

  static int daysInYear(int year) => bsYearData[year]?[0] ?? 365;

  static bool isSupportedAd(DateTime ad) {
    try {
      fromDateTime(ad);
      return true;
    } on ArgumentError {
      return false;
    }
  }

  static BsDate fromDateTime(DateTime ad) {
    final date = DateTime.utc(ad.year, ad.month, ad.day);
    var remaining = _anchorAbsoluteDays + date.difference(_anchorAd).inDays;
    if (remaining < 0) {
      throw ArgumentError('Date is earlier than the supported BS calendar.');
    }
    var year = firstYear;
    while (year <= lastYear) {
      final total = bsYearData[year]![0];
      if (remaining < total) break;
      remaining -= total;
      year++;
    }
    if (year > lastYear) {
      throw ArgumentError('Date is later than the supported BS calendar.');
    }
    var month = 1;
    while (month <= 12) {
      final days = bsYearData[year]![month];
      if (remaining < days) break;
      remaining -= days;
      month++;
    }
    return BsDate(year, month, remaining + 1);
  }

  static BsDate? tryFromDateTime(DateTime ad) {
    try {
      return fromDateTime(ad);
    } on ArgumentError {
      return null;
    }
  }

  static BsDate today() => fromDateTime(DateTime.now());

  DateTime toDateTime() {
    final days = _absoluteDays(year, month, day) - _anchorAbsoluteDays;
    final ad = _anchorAd.add(Duration(days: days));
    return DateTime(ad.year, ad.month, ad.day);
  }

  int get weekday => toDateTime().weekday % 7; // 0 = Sunday

  String get monthName => isEnglish ? monthNameEnglish : monthNames[month - 1];
  String get monthNameEnglish => monthNamesEnglish[month - 1];
  String get weekdayName =>
      isEnglish ? weekdayNamesEnglish[weekday] : weekdayNames[weekday];

  /// `२०८१ साउन १५` (or `2081 Shrawan 15` in English).
  String format({bool withWeekday = false, bool? nepali}) {
    final useNepali = nepali ?? !isEnglish;
    final text = useNepali
        ? '${localizeDigits(year)} $monthName ${localizeDigits(day)}'
        : '$year $monthNameEnglish $day';
    final dayName = useNepali ? weekdayNames[weekday] : weekdayNamesEnglish[weekday];
    return withWeekday ? '$text, $dayName' : text;
  }

  /// `२०८१-०४-१५` — useful for compact cards.
  String formatShort({bool? nepali}) {
    final text =
        '${year.toString().padLeft(4, '0')}-'
        '${month.toString().padLeft(2, '0')}-'
        '${day.toString().padLeft(2, '0')}';
    return (nepali ?? !isEnglish) ? localizeDigits(text) : text;
  }

  /// ASCII ISO-like form used in exports and debugging.
  String get iso =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  @override
  int compareTo(BsDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is BsDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => 'BsDate($iso)';
}

/// `२०८१ साउन १५, शुक्रबार` — the standard date label used across the app.
String formatBs(DateTime ad, {bool withWeekday = true}) {
  final bs = BsDate.tryFromDateTime(ad);
  if (bs == null) return formatAd(ad);
  return bs.format(withWeekday: withWeekday);
}

/// `2024-07-31` — ASCII Gregorian date for small secondary labels.
String formatAd(DateTime date) {
  final d = DateTime(date.year, date.month, date.day);
  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

int daysBetween(DateTime from, DateTime to) =>
    dateOnly(to).difference(dateOnly(from)).inDays;
