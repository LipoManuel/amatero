import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';

extension ContextExt on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  TextTheme get text => Theme.of(this).textTheme;

  String get _locale => Localizations.localeOf(this).toLanguageTag();

  /// 19:30
  String formatTime(DateTime d) => DateFormat.Hm(_locale).format(d);

  /// Κυρ 23 Νοε
  String formatShortDate(DateTime d) =>
      DateFormat('EEE d MMM', _locale).format(d);

  /// Κυριακή 23 Νοεμβρίου
  String formatLongDate(DateTime d) =>
      _capitalize(DateFormat('EEEE d MMMM', _locale).format(d));

  /// 23/11/2026
  String formatNumericDate(DateTime d) =>
      DateFormat('d/M/y', _locale).format(d);

  /// Σεπ 2019
  String formatMonthYear(DateTime d) =>
      _capitalize(DateFormat('LLL y', _locale).format(d));

  /// Δευ
  String formatWeekdayShort(DateTime d) =>
      _capitalize(DateFormat('EEE', _locale).format(d));

  void showSnack(String message) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Lower-case and strip Greek accents, for forgiving search.
String normalizeForSearch(String input) {
  const accents = {
    'ά': 'α',
    'έ': 'ε',
    'ή': 'η',
    'ί': 'ι',
    'ϊ': 'ι',
    'ΐ': 'ι',
    'ό': 'ο',
    'ύ': 'υ',
    'ϋ': 'υ',
    'ΰ': 'υ',
    'ώ': 'ω',
    'ς': 'σ',
  };
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (final ch in lower.split('')) {
    buffer.write(accents[ch] ?? ch);
  }
  return buffer.toString();
}
