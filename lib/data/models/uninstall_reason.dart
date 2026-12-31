import 'package:flutter/material.dart';

import '../../constant/app_strings.dart';

/// Why the user uninstalls. [id] is used in Firestore and Analytics; [textKey]
/// is what the user reads.
enum UninstallReason {
  tooManyAds('too_many_ads', AppStrings.reasonAds, Icons.campaign_outlined),
  slow('slow_or_crashes', AppStrings.reasonSlow, Icons.speed_rounded),
  hardToUse('hard_to_use', AppStrings.reasonHard, Icons.help_outline_rounded),
  missingFeature(
    'missing_feature',
    AppStrings.reasonMissing,
    Icons.extension_outlined,
  ),
  tooExpensive(
    'too_expensive',
    AppStrings.reasonPrice,
    Icons.payments_outlined,
  ),
  otherApp('found_other_app', AppStrings.reasonOtherApp, Icons.apps_rounded),
  notNeeded('not_needed', AppStrings.reasonNotNeeded, Icons.event_busy_rounded),
  other('other', AppStrings.reasonOther, Icons.edit_note_rounded);

  const UninstallReason(this.id, this.textKey, this.icon);

  final String id;
  final String textKey;
  final IconData icon;
}
