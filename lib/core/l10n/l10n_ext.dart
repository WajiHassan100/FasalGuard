import 'package:flutter/widgets.dart';

import 'generated/app_localizations.dart';

/// Convenience getter for localized strings on [BuildContext].
extension BuildContextL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
