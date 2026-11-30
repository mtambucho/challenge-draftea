import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/gen/app_localizations.dart';

export 'package:pokedex/l10n/gen/app_localizations.dart';

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Localization delegates of the app.
///
/// `AppLocalizations.localizationsDelegates` is not used: the code generated
/// by `gen-l10n` registers the Material delegate from `flutter_localizations`,
/// which the widgets of `material_ui` do not look up.
const appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];
