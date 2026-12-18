import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// App language. Greek is the default.
final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  static const greek = Locale('el');
  static const english = Locale('en');

  @override
  Locale build() => greek;

  void setLocale(Locale locale) => state = locale;
}
