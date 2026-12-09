import 'dart:collection';

import 'package:flutter/foundation.dart';

/// One language's strings as GetX sees them.
///
/// GetX's `'key'.tr` asks the current language's map whether it contains the key and then reads
/// it. This map answers yes for every key: a key this language lacks resolves to the English
/// string, and a key English lacks too resolves to a readable form of the key ('no_trip_found' ->
/// 'No trip found'), so the UI never shows a raw snake_case key. Each missing key is logged once
/// in debug builds.
class TranslationTable extends MapBase<String, String> {
  final String languageCode;
  final Map<String, String> _strings;
  /// The English table, or null for English itself.
  final TranslationTable? fallback;

  TranslationTable(this.languageCode, Map<String, String> strings, {this.fallback}) : _strings = Map.of(strings);

  static final Set<String> _loggedMissing = <String>{};

  /// Whether this language itself (not the fallback) has [key].
  bool hasOwn(String key) => _strings.containsKey(key);

  @override
  String? operator [](Object? key) {
    if (key is! String) return null;
    final String? own = _strings[key];
    if (own != null) return own;

    _logMissing(key);
    final TranslationTable? english = fallback;
    if (english != null && english.hasOwn(key)) return english[key];
    return humanize(key);
  }

  @override
  bool containsKey(Object? key) => key is String;

  @override
  void operator []=(String key, String value) => _strings[key] = value;

  @override
  void clear() => _strings.clear();

  @override
  Iterable<String> get keys => _strings.keys;

  @override
  String? remove(Object? key) => _strings.remove(key);

  void _logMissing(String key) {
    if (kDebugMode && key.trim().isNotEmpty && _loggedMissing.add('$languageCode:$key')) {
      debugPrint('[i18n] missing "$key" in $languageCode${fallback != null && fallback!.hasOwn(key) ? ', using English' : ''}');
    }
  }

  /// 'no_trip_found' -> 'No trip found'. Text that is not a key (has spaces, no underscores) is
  /// returned unchanged.
  static String humanize(String key) {
    if (!key.contains('_') || key.contains(' ')) return key;
    final String words = key.replaceAll('_', ' ').trim();
    if (words.isEmpty) return key;
    return words[0].toUpperCase() + words.substring(1);
  }
}
