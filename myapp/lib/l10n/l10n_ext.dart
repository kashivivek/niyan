import 'package:flutter/widgets.dart';
import 'package:myapp/l10n/generated/app_localizations.dart';
import 'package:myapp/utils/rent_schedule.dart';

extension L10nContext on BuildContext {
  /// Null only when no localization delegate is installed (e.g. some tests).
  AppLocalizations? get l10n => AppLocalizations.of(this);
}

/// Localized frequency name. Not used for stored record titles, which stay English.
String rentFrequencyLabel(BuildContext context, RentFrequency f) {
  final l = context.l10n;
  return switch (f) {
        RentFrequency.weekly => l?.weekly,
        RentFrequency.fortnightly => l?.fortnightly,
        RentFrequency.monthly => l?.monthly,
        RentFrequency.quarterly => l?.quarterly,
        RentFrequency.yearly => l?.yearly,
      } ??
      f.label;
}
