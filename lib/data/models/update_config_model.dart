import 'remote_json.dart';

enum UpdateKind { none, soft, force }

/// Remote Config `update_config`, the same for every source. Versions BELOW
/// the given one are asked; that version itself is not. Missing or wrong
/// values ask nobody.
class UpdateConfig {
  UpdateConfig.fromJson(Map<String, dynamic> json)
      : forceUpdate = json.flag('force_update', false),
        forceVersion = json.textOrNull('force_version') ?? '',
        softUpdate = json.flag('soft_update', false),
        softVersion = json.textOrNull('soft_version') ?? '';

  final bool forceUpdate;
  final String forceVersion;
  final bool softUpdate;
  final String softVersion;

  /// What the app of version [installed] has to show. Force wins over soft.
  UpdateKind kindFor(String installed) {
    if (forceUpdate && isOlder(installed, forceVersion)) {
      return UpdateKind.force;
    }
    if (softUpdate && isOlder(installed, softVersion)) return UpdateKind.soft;
    return UpdateKind.none;
  }

  /// Compares number by number, so 1.0.9 is older than 1.0.10. False when one
  /// of them is not a version name.
  static bool isOlder(String version, String than) {
    final a = _parse(version);
    final b = _parse(than);
    if (a == null || b == null) return false;
    for (var i = 0; i < a.length || i < b.length; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x < y;
    }
    return false;
  }

  /// "1.0.2", also written as "v1.0.2" or "1.0.2+5".
  static List<int>? _parse(String version) => RegExp(
        r'^v?(\d{1,9}(?:\.\d{1,9})*)(?:[+-].*)?$',
        caseSensitive: false,
      ).firstMatch(version.trim())?[1]!.split('.').map(int.parse).toList();
}
