import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// Quran text
// ---------------------------------------------------------------------------

class Ayah {
  final String text;
  final int page;
  final int juz;
  final bool sajda;

  const Ayah(this.text, this.page, this.juz, this.sajda);
}

class Surah {
  final int n;
  final String name;
  final String rev;
  final String? basm;
  final List<Ayah> ayat;

  const Surah(this.n, this.name, this.rev, this.basm, this.ayat);
}

List<Surah> parseQuran(String raw) {
  final list = jsonDecode(raw) as List<dynamic>;
  final out = <Surah>[];
  for (final e in list) {
    final m = e as Map<String, dynamic>;
    final ayat = <Ayah>[];
    for (final x in m['ayat'] as List<dynamic>) {
      final l = x as List<dynamic>;
      ayat.add(Ayah(l[0] as String, l[1] as int, l[2] as int, (l[3] as int) == 1));
    }
    out.add(Surah(
      m['n'] as int,
      m['name'] as String,
      m['rev'] as String,
      m['basm'] as String?,
      ayat,
    ));
  }
  return out;
}

class Quran {
  static List<Surah> surahs = const [];
  static List<List<int>> juz = const [];
  static List<List<String>>? _norm;

  static Future<void> load() async {
    final raw = await rootBundle.loadString('assets/data/quran.json');
    surahs = await compute(parseQuran, raw);
    final jraw = await rootBundle.loadString('assets/data/juz.json');
    juz = (jsonDecode(jraw) as List<dynamic>)
        .map((e) => (e as List<dynamic>).map((x) => x as int).toList())
        .toList();
  }

  static List<List<String>> get normalized {
    return _norm ??= surahs
        .map((s) => s.ayat.map((a) => normalizeArabic(a.text)).toList())
        .toList();
  }
}

final RegExp _marks = RegExp(
    '[\u064B-\u065F\u0670\u06D6-\u06ED\u08D3-\u08FF\u0640\u200A\u200F\u2060]');

/// Strips diacritics and folds letter variants so plain typing finds Uthmani text.
String normalizeArabic(String s) {
  var t = s.replaceAll(_marks, '');
  t = t
      .replaceAll('ٱ', 'ا')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ی', 'ي')
      .replaceAll('ى', 'ي')
      .replaceAll('ئ', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ة', 'ه');
  return t;
}

// ---------------------------------------------------------------------------
// Tafsir
// ---------------------------------------------------------------------------

class TafsirInfo {
  final String id;
  final String name;
  final String level;
  final String full;

  const TafsirInfo(this.id, this.name, this.level, this.full);
}

const List<TafsirInfo> kTafsirs = [
  TafsirInfo('jalalayn', 'الجلالين', 'مختصر', 'تفسير الجلالين'),
  TafsirInfo('muyassar', 'الميسّر', 'مبسّط', 'التفسير الميسّر'),
  TafsirInfo('ik', 'ابن كثير', 'مفصّل', 'تفسير ابن كثير'),
];

class TafsirResult {
  final String text;
  final int from;
  final int to;

  const TafsirResult(this.text, [this.from = 0, this.to = 0]);

  bool get grouped => from > 0 && to > from;
}

List<List<String>> _parseFlat(String raw) {
  return (jsonDecode(raw) as List<dynamic>)
      .map((s) => (s as List<dynamic>).map((t) => t as String).toList())
      .toList();
}

Map<int, List<List<Object>>> _parseIk(String raw) {
  final m = jsonDecode(raw) as Map<String, dynamic>;
  final out = <int, List<List<Object>>>{};
  m.forEach((k, v) {
    out[int.parse(k)] = (v as List<dynamic>).map((g) {
      final l = g as List<dynamic>;
      return <Object>[l[0] as int, l[1] as int, l[2] as String];
    }).toList();
  });
  return out;
}

class Tafsir {
  static final Map<String, List<List<String>>> _flat = {};
  static final Map<int, List<List<Object>>> _ik = {};
  static List<List<int>>? _ikIndex;

  static Future<List<List<String>>> flat(String id) async {
    final cached = _flat[id];
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/data/$id.json');
    final parsed = await compute(_parseFlat, raw);
    _flat[id] = parsed;
    return parsed;
  }

  static Future<void> _loadIk(int surah) async {
    if (_ik.containsKey(surah)) return;
    if (_ikIndex == null) {
      final raw = await rootBundle.loadString('assets/data/ik_index.json');
      _ikIndex = (jsonDecode(raw) as List<dynamic>)
          .map((e) => (e as List<dynamic>).map((x) => x as int).toList())
          .toList();
    }
    final idx = _ikIndex!;
    for (var k = 0; k < idx.length; k++) {
      if (surah >= idx[k][0] && surah <= idx[k][1]) {
        final raw = await rootBundle.loadString('assets/data/ik_$k.json');
        final parsed = await compute(_parseIk, raw);
        _ik.addAll(parsed);
        return;
      }
    }
  }

  static Future<TafsirResult> get(int ti, int surah, int ayah) async {
    final id = kTafsirs[ti].id;
    if (id == 'ik') {
      await _loadIk(surah);
      final groups = _ik[surah] ?? const [];
      for (final g in groups) {
        final from = g[0] as int;
        final to = g[1] as int;
        if (from <= ayah && ayah <= to) {
          return TafsirResult(g[2] as String, from, to);
        }
      }
      return const TafsirResult('');
    }
    final all = await flat(id);
    final list = all[surah - 1];
    return TafsirResult(ayah - 1 < list.length ? list[ayah - 1] : '');
  }
}

List<String> paragraphs(String t) => t
    .split(RegExp(r'\n+'))
    .map((p) => p.trim())
    .where((p) => p.isNotEmpty)
    .toList();

// ---------------------------------------------------------------------------
// Preferences, bookmarks, reading progress
// ---------------------------------------------------------------------------

class AppSettings {
  final int theme; // 0 system, 1 light, 2 dark
  final double fontSize;
  final int defTafsir;

  const AppSettings(this.theme, this.fontSize, this.defTafsir);

  AppSettings copyWith({int? theme, double? fontSize, int? defTafsir}) =>
      AppSettings(theme ?? this.theme, fontSize ?? this.fontSize,
          defTafsir ?? this.defTafsir);
}

class Prefs {
  static late SharedPreferences _p;
  static final ValueNotifier<AppSettings> settings =
      ValueNotifier<AppSettings>(const AppSettings(0, 26.0, 1));

  /// Bumped whenever bookmarks or reading progress change.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  /// Tafsir tab chosen during this session (falls back to the default).
  static int? sessionTab;

  static const int totalPages = 604;

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    settings.value = AppSettings(
      _p.getInt('theme') ?? 0,
      _p.getDouble('font') ?? 26.0,
      _p.getInt('def') ?? 1,
    );
  }

  static void setSettings(AppSettings s) {
    settings.value = s;
    _p.setInt('theme', s.theme);
    _p.setDouble('font', s.fontSize);
    _p.setInt('def', s.defTafsir);
  }

  // Bookmarks -------------------------------------------------------------
  static List<String> get bookmarks => _p.getStringList('bms') ?? <String>[];

  static bool isBookmarked(int s, int a) => bookmarks.contains('$s:$a');

  static bool toggleBookmark(int s, int a) {
    final list = bookmarks;
    final k = '$s:$a';
    final added = !list.contains(k);
    if (added) {
      list.insert(0, k);
    } else {
      list.remove(k);
    }
    _p.setStringList('bms', list);
    revision.value++;
    return added;
  }

  // Last read -------------------------------------------------------------
  static int? get lastSurah => _p.getInt('ls');
  static int? get lastAyah => _p.getInt('la');

  static void saveLast(int s, int a, int page) {
    if (lastSurah == s && lastAyah == a) return;
    _p.setInt('ls', s);
    _p.setInt('la', a);
    _markPage(page);
    revision.value++;
  }

  // Khatma: which of the 604 pages were read in the current khatma.
  static String get _pages =>
      _p.getString('kpages') ?? List.filled(totalPages, '0').join();

  static void _markPage(int page) {
    if (page < 1 || page > totalPages) return;
    final s = _pages;
    if (s[page - 1] == '1') return;
    _p.setString('kpages', s.replaceRange(page - 1, page, '1'));
  }

  static int get pagesRead => '1'.allMatches(_pages).length;

  static double get khatmaProgress => pagesRead / totalPages;

  static void resetKhatma() {
    _p.remove('kpages');
    revision.value++;
  }
}
