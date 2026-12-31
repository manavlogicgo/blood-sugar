import 'dart:convert';
import 'dart:io';

const paywallKey = 'organic_paywall_config_v1_0_1';
const offerKey = 'organic_offer_dialog_config_v1_0_1';

/// The value of [key] in the Remote Config file that is published.
Map<String, dynamic> published(String key) {
  final template = jsonDecode(
    File('remote_config/remote_config_template.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  // Some are in no group, such as `test_ads`.
  for (final group in [
    template,
    ...(template['parameterGroups'] as Map).values,
  ]) {
    final parameter = ((group as Map)['parameters'] as Map?)?[key] as Map?;
    if (parameter == null) continue;
    return jsonDecode((parameter['defaultValue'] as Map)['value'] as String)
        as Map<String, dynamic>;
  }
  throw StateError('no $key');
}

/// Paywall and offer as published. Without them there is nothing to sell.
final publishedPaywall = {
  for (final key in const [paywallKey, offerKey])
    key: jsonEncode(published(key)),
};
