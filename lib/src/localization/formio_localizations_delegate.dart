import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'formio_localizations.dart';

/// [LocalizationsDelegate] providing [FormioLocalizations] for `en` and `ar`,
/// plus optional custom locale overrides.
class FormioLocalizationsDelegate
    extends LocalizationsDelegate<FormioLocalizations> {
  /// Creates a delegate with optional [overrides] keyed by language code.
  const FormioLocalizationsDelegate({
    this.overrides = const <String, FormioLocalizations>{},
  });

  /// Default const instance supporting `en` and `ar`.
  static const FormioLocalizationsDelegate delegate =
      FormioLocalizationsDelegate();

  /// Custom [FormioLocalizations] bundles keyed by lowercase ISO language code.
  final Map<String, FormioLocalizations> overrides;

  @override
  bool isSupported(Locale locale) {
    final code = locale.languageCode.toLowerCase();
    return code == 'en' || code == 'ar' || overrides.containsKey(code);
  }

  @override
  Future<FormioLocalizations> load(Locale locale) {
    final code = locale.languageCode.toLowerCase();
    final resolved = overrides[code] ?? FormioLocalizations.forLocale(locale);
    return SynchronousFuture<FormioLocalizations>(resolved);
  }

  @override
  bool shouldReload(covariant FormioLocalizationsDelegate old) =>
      !mapEquals(overrides, old.overrides);
}
