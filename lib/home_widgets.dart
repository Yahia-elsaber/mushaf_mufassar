import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';

import 'data.dart';
import 'theme.dart';

/// Short, self-contained ayat for the "آية اليوم" widget, as (surah, ayah).
/// Only the reference lives here; the text always comes from the verified data file.
const List<List<int>> kDailyRefs = [
  [94, 5], [13, 28], [2, 152], [3, 139], [2, 153], [94, 6], [20, 25],
  [33, 41], [71, 10], [93, 5], [55, 13], [55, 60], [29, 69], [16, 128],
  [94, 7], [94, 8], [1, 5], [2, 45], [3, 8], [14, 7], [2, 201],
  [50, 16], [93, 3], [112, 1], [17, 80],
];

class HomeWidgets {
  static bool _busy = false;

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  /// Picks the ayah for a given day, skipping any too long for the widget.
  static List<int> refFor(DateTime day) {
    final start = DateTime(2025, 1, 1);
    final idx = DateTime(day.year, day.month, day.day).difference(start).inDays;
    for (var k = 0; k < kDailyRefs.length; k++) {
      final ref = kDailyRefs[(idx + k) % kDailyRefs.length];
      final s = ref[0];
      final a = ref[1];
      if (s < 1 || s > Quran.surahs.length) continue;
      final surah = Quran.surahs[s - 1];
      if (a < 1 || a > surah.ayat.length) continue;
      if (surah.ayat[a - 1].text.length <= 125) return ref;
    }
    return const [94, 5];
  }

  /// Renders the widget images (7 days of "آية اليوم" + the khatma card) and
  /// asks Android to redraw the widgets. Safe to call often.
  static Future<void> refresh() async {
    if (_busy || Quran.surahs.isEmpty) return;
    _busy = true;
    try {
      List<List<String>>? muyassar;
      try {
        muyassar = await Tafsir.flat('muyassar');
      } catch (_) {}

      final today = DateTime.now();
      for (var i = 0; i < 7; i++) {
        final day = today.add(Duration(days: i));
        final ref = refFor(day);
        final s = ref[0];
        final a = ref[1];
        final surah = Quran.surahs[s - 1];
        final meaning = muyassar == null ? '' : muyassar[s - 1][a - 1];
        final key = 'ayah_${_ymd(day)}';
        final dynamic path = await HomeWidget.renderFlutterWidget(
          AyahWidgetCard(surah: surah, ayah: a, meaning: meaning),
          key: key,
          logicalSize: const Size(340, 170),
          pixelRatio: 2.5,
        );
        await HomeWidget.saveWidgetData<String>('ayahuri_${_ymd(day)}', 'mushaf://open?s=$s&a=$a');
        if (i == 0 && path is String) {
          await HomeWidget.saveWidgetData<String>('ayah_latest', path);
          await HomeWidget.saveWidgetData<String>('ayahuri_latest', 'mushaf://open?s=$s&a=$a');
        }
      }

      final ls = Prefs.lastSurah ?? 1;
      final la = Prefs.lastAyah ?? 1;
      final safeS = (ls < 1 || ls > 114) ? 1 : ls;
      final surah = Quran.surahs[safeS - 1];
      final safeA = (la < 1 || la > surah.ayat.length) ? 1 : la;
      await HomeWidget.renderFlutterWidget(
        ProgressWidgetCard(
          progress: Prefs.khatmaProgress,
          pagesRead: Prefs.pagesRead,
          surahName: surah.name,
          ayah: safeA,
        ),
        key: 'progress_img',
        logicalSize: const Size(170, 170),
        pixelRatio: 2.5,
      );
      await HomeWidget.saveWidgetData<String>('progressuri', 'mushaf://open?s=$safeS&a=$safeA');

      await HomeWidget.updateWidget(androidName: 'AyahWidgetProvider');
      await HomeWidget.updateWidget(androidName: 'ProgressWidgetProvider');
    } catch (e) {
      debugPrint('Home widget refresh failed: $e');
    } finally {
      _busy = false;
    }
  }
}

class AyahWidgetCard extends StatelessWidget {
  final Surah surah;
  final int ayah;
  final String meaning;

  const AyahWidgetCard({super.key, required this.surah, required this.ayah, required this.meaning});

  @override
  Widget build(BuildContext context) {
    const c = MC.light;
    final text = surah.ayat[ayah - 1].text;
    final double fs = text.length < 45 ? 27.0 : (text.length < 80 ? 23.0 : 20.0);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        width: 340,
        height: 170,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: c.line),
        ),
        child: Stack(
          children: [
            Positioned(
              left: -34,
              bottom: -34,
              child: Opacity(
                opacity: 0.3,
                child: SizedBox(
                  width: 120,
                  height: 120,
                  child: CustomPaint(painter: StarPainter(color: c.gold, stroke: 0.8)),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CustomPaint(painter: StarPainter(color: c.gold, stroke: 1.2)),
                    ),
                    const SizedBox(width: 6),
                    Text('آية اليوم',
                        style: TextStyle(fontFamily: kUi, fontWeight: FontWeight.w600, fontSize: 12, color: c.ink)),
                    const Spacer(),
                    Text('${surah.name} · ${ar(ayah)}',
                        style: TextStyle(fontFamily: kUi, fontSize: 11, color: c.muted)),
                  ],
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: kQuran, fontSize: fs, height: 1.75, color: c.ink),
                    ),
                  ),
                ),
                if (meaning.isNotEmpty)
                  Text(
                    meaning,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: kUi, fontSize: 11.5, color: c.muted),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ProgressWidgetCard extends StatelessWidget {
  final double progress;
  final int pagesRead;
  final String surahName;
  final int ayah;

  const ProgressWidgetCard({
    super.key,
    required this.progress,
    required this.pagesRead,
    required this.surahName,
    required this.ayah,
  });

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1B2A4A);
    const gold = Color(0xFFC9A75A);
    const ivory = Color(0xFFF6F1E7);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        width: 170,
        height: 170,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(26)),
        child: Column(
          children: [
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text('نجمة الختمة',
                  style: TextStyle(fontFamily: kUi, fontWeight: FontWeight.w600, fontSize: 11.5, color: ivory)),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 82,
              height: 82,
              child: CustomPaint(
                painter: RingPainter(value: progress, track: const Color(0xFF33436B), fill: gold),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 46,
                      height: 46,
                      child: CustomPaint(painter: StarPainter(color: gold.withAlpha(140), stroke: 0.9)),
                    ),
                    Text(
                      '${ar((progress * 100).floor())}٪',
                      style: const TextStyle(fontFamily: kNum, fontWeight: FontWeight.w700, fontSize: 17, color: ivory),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            Text(
              'أكمل من $surahName ${ar(ayah)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: kUi, fontSize: 11.5, color: Color(0xFFD9C796)),
            ),
          ],
        ),
      ),
    );
  }
}
