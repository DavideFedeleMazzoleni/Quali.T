import 'messages.dart';

/// Traduzioni IT/EN/DE. Italiano predefinito (RNF8); il cambio lingua è immediato.
class I18n {
  static const supported = <LangInfo>[
    LangInfo('it', 'Italiano', 'IT'),
    LangInfo('en', 'English', 'EN'),
    LangInfo('de', 'Deutsch', 'DE'),
  ];

  static String locale = 'it';

  static String t(String key, [Map<String, Object?>? params]) {
    var message = kMessages[locale]?[key] ?? kMessages['it']![key] ?? key;
    if (params != null) {
      message = message.replaceAllMapped(
          RegExp(r'\{(\w+)\}'), (m) => '${params[m.group(1)] ?? ''}');
    }
    return message;
  }
}

class LangInfo {
  const LangInfo(this.code, this.label, this.short);
  final String code;
  final String label;
  final String short;
}

String t(String key, [Map<String, Object?>? params]) => I18n.t(key, params);

// ---------- formattazione senza dipendenze esterne ----------

const _weekdaysLong = {
  'it': [
    'lunedì',
    'martedì',
    'mercoledì',
    'giovedì',
    'venerdì',
    'sabato',
    'domenica'
  ],
  'en': [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ],
  'de': [
    'Montag',
    'Dienstag',
    'Mittwoch',
    'Donnerstag',
    'Freitag',
    'Samstag',
    'Sonntag'
  ],
};
const _weekdaysShort = {
  'it': ['lun', 'mar', 'mer', 'gio', 'ven', 'sab', 'dom'],
  'en': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  'de': ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'],
};
const _monthsLong = {
  'it': [
    'gennaio',
    'febbraio',
    'marzo',
    'aprile',
    'maggio',
    'giugno',
    'luglio',
    'agosto',
    'settembre',
    'ottobre',
    'novembre',
    'dicembre'
  ],
  'en': [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ],
  'de': [
    'Januar',
    'Februar',
    'März',
    'April',
    'Mai',
    'Juni',
    'Juli',
    'August',
    'September',
    'Oktober',
    'November',
    'Dezember'
  ],
};
const _monthsShort = {
  'it': [
    'gen',
    'feb',
    'mar',
    'apr',
    'mag',
    'giu',
    'lug',
    'ago',
    'set',
    'ott',
    'nov',
    'dic'
  ],
  'en': [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ],
  'de': [
    'Jan',
    'Feb',
    'Mär',
    'Apr',
    'Mai',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Okt',
    'Nov',
    'Dez'
  ],
};

String weekdayName(int index, {bool long = false}) =>
    (long ? _weekdaysLong : _weekdaysShort)[I18n.locale]![index];

int weekdayIndex(DateTime d) => d.weekday - 1; // lunedì = 0

String money(num value) {
  final negative = value < 0;
  final fixed = value.abs().toStringAsFixed(2);
  final parts = fixed.split('.');
  final decimalSep = I18n.locale == 'en' ? '.' : ',';
  final groupSep = I18n.locale == 'en' ? ',' : '.';
  final digits = parts[0];
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(groupSep);
    buffer.write(digits[i]);
  }
  final body = '$buffer$decimalSep${parts[1]}';
  final sign = negative ? '-' : '';
  return I18n.locale == 'en' ? '$sign€$body' : '$sign$body €';
}

String fmtTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// "sab 19 dic"
String fmtDay(DateTime d) =>
    '${weekdayName(weekdayIndex(d))} ${d.day} ${_monthsShort[I18n.locale]![d.month - 1]}';

/// "sabato 19 dicembre"
String fmtDayLong(DateTime d) =>
    '${weekdayName(weekdayIndex(d), long: true)} ${d.day} ${_monthsLong[I18n.locale]![d.month - 1]}';

/// "19 dicembre"
String fmtDayMonth(DateTime d) =>
    '${d.day} ${_monthsLong[I18n.locale]![d.month - 1]}';

/// "19 dic"
String fmtDayMonthShort(DateTime d) =>
    '${d.day} ${_monthsShort[I18n.locale]![d.month - 1]}';

/// "sab 19"
String fmtDayNum(DateTime d) => '${weekdayName(weekdayIndex(d))} ${d.day}';

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
