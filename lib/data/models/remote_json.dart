/// Safe reads for hand-written Remote Config JSON: a missing or wrong value
/// gives the fallback instead of an error.
extension RemoteJson on Map<String, dynamic> {
  bool flag(String key, bool fallback) => flagOrNull(key) ?? fallback;

  bool? flagOrNull(String key) => this[key] is bool ? this[key] as bool : null;

  int whole(String key, int fallback, {int min = 0, required int max}) =>
      wholeOrNull(key)?.clamp(min, max) ?? fallback;

  int? wholeOrNull(String key) =>
      this[key] is num ? (this[key] as num).toInt() : null;

  String? textOrNull(String key) {
    final value = this[key];
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  Map<String, dynamic> child(String key) =>
      this[key] is Map ? Map<String, dynamic>.from(this[key] as Map) : const {};

  /// Non-empty strings of a list, or [fallback] when there are none.
  List<String> texts(String key, [List<String> fallback = const []]) {
    final value = this[key];
    if (value is! List) return fallback;
    final found = [
      for (final item in value.whereType<String>())
        if (item.trim().isNotEmpty) item.trim(),
    ];
    return found.isEmpty ? fallback : found;
  }
}
