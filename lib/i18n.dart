import 'package:flutter/widgets.dart';

import 'l10n/app_localizations.dart';

export 'l10n/app_localizations.dart';

/// The app's texts in the chosen language: `context.t.tabFavorites`.
///
/// Edit lib/l10n/app_*.arb (English is the template); the Dart code is
/// generated from them.
extension Translations on BuildContext {
  AppLocalizations get t => AppLocalizations.of(this);
}
