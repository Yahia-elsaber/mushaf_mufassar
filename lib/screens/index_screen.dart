import 'package:flutter/material.dart';

import '../data.dart';
import '../theme.dart';
import 'reader_screen.dart';
import 'settings_sheet.dart';

class IndexScreen extends StatefulWidget {
  const IndexScreen({super.key});

  @override
  State<IndexScreen> createState() => _IndexScreenState();
}

class _IndexScreenState extends State<IndexScreen> {
  final TextEditingController _q = TextEditingController();
  String _query = '';
  int _tab = 0; // 0 surahs, 1 juz, 2 bookmarks

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _open(int s, [int a = 1]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ReaderScreen(surah: s, ayah: a)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: Prefs.revision,
      builder: (context, _, __) {
        final rows = _rows(c);
        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _header(c),
                      const SizedBox(height: 10),
                      _continueCard(c),
                      const SizedBox(height: 14),
                      _search(c),
                      const SizedBox(height: 12),
                      if (_query.trim().isEmpty) _tabs(c),
                      const SizedBox(height: 6),
                    ]),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 32),
                  sliver: rows.isEmpty
                      ? SliverToBoxAdapter(child: _empty(c))
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) => rows[i],
                            childCount: rows.length,
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header(MC c) {
    return Row(
      children: [
        const Star(size: 28, stroke: 1.4),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'الفهرس',
            style: TextStyle(fontFamily: kTitle, fontSize: 26, color: c.ink),
          ),
        ),
        _iconBtn(c, Icons.tune, 'الإعدادات', () => showSettingsSheet(context)),
      ],
    );
  }

  Widget _continueCard(MC c) {
    final int s = Prefs.lastSurah ?? 0;
    final int a = Prefs.lastAyah ?? 0;
    final bool has = s >= 1 && s <= 114 && a >= 1;
    final surah = Quran.surahs[(has ? s : 1) - 1];
    final int ayahNo = has ? (a > surah.ayat.length ? surah.ayat.length : a) : 1;
    final ayah = surah.ayat[ayahNo - 1];
    final progress = Prefs.khatmaProgress;
    return Material(
      color: c.onbg,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _open(surah.n, ayahNo),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: CustomPaint(
                  painter: RingPainter(
                    value: progress,
                    track: c.onfg.withAlpha(46),
                    fill: c.onbg == MC.light.onbg ? const Color(0xFFC9A75A) : c.onfg,
                  ),
                  child: Center(
                    child: Text(
                      '${ar((progress * 100).floor())}٪',
                      style: TextStyle(
                        fontFamily: kNum,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: c.onfg,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      has ? 'متابعة القراءة' : 'بسم الله نبدأ',
                      style: TextStyle(fontSize: 12, color: c.onfg.withAlpha(217)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'سورة ${surah.name}',
                      style: TextStyle(fontFamily: kTitle, fontSize: 20, color: c.onfg),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      has
                          ? 'الآية ${ar(ayahNo)} · الجزء ${ar(ayah.juz)} · الصفحة ${ar(ayah.page)}'
                          : 'اضغط مطولًا على أي آية لتقرأ تفسيرها',
                      style: TextStyle(fontSize: 12, color: c.onfg.withAlpha(217)),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: c.onfg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _search(MC c) {
    return TextField(
      controller: _q,
      onChanged: (v) => setState(() => _query = v),
      textInputAction: TextInputAction.search,
      style: TextStyle(fontSize: 16, color: c.ink),
      decoration: InputDecoration(
        hintText: 'ابحث عن سورة، رقم، أو كلمات من آية',
        hintStyle: TextStyle(color: c.muted, fontSize: 15),
        filled: true,
        fillColor: c.surface,
        prefixIcon: Icon(Icons.search, color: c.muted),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                tooltip: 'مسح',
                icon: Icon(Icons.close, color: c.muted),
                onPressed: () => setState(() {
                  _q.clear();
                  _query = '';
                }),
              ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.gold, width: 1.5),
        ),
      ),
    );
  }

  Widget _tabs(MC c) {
    return Segmented(
      labels: const ['السور', 'الأجزاء', 'المحفوظات'],
      index: _tab,
      onChanged: (i) => setState(() => _tab = i),
    );
  }

  List<Widget> _rows(MC c) {
    final q = _query.trim();
    if (q.isNotEmpty) return _searchRows(c, q);
    if (_tab == 1) {
      return List<Widget>.generate(Quran.juz.length, (i) {
        final s = Quran.juz[i][0];
        final a = Quran.juz[i][1];
        final surah = Quran.surahs[s - 1];
        return _row(
          c,
          badge: ar(i + 1),
          title: 'الجزء ${ar(i + 1)}',
          sub: 'يبدأ من ${surah.name} · الآية ${ar(a)}',
          trailing: 'ص ${ar(surah.ayat[a - 1].page)}',
          onTap: () => _open(s, a),
        );
      });
    }
    if (_tab == 2) {
      return Prefs.bookmarks.map((k) {
        final parts = k.split(':');
        final s = int.tryParse(parts.first) ?? 1;
        final a = int.tryParse(parts.length > 1 ? parts[1] : '1') ?? 1;
        final surah = Quran.surahs[s - 1];
        return _ayahRow(c, surah, a);
      }).toList();
    }
    return Quran.surahs.map((s) => _surahRow(c, s)).toList();
  }

  List<Widget> _searchRows(MC c, String q) {
    final out = <Widget>[];
    final digits = q.replaceAllMapped(
      RegExp('[٠-٩]'),
      (m) => '٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!).toString(),
    );
    final number = int.tryParse(digits);
    final nq = normalizeArabic(q);
    for (final s in Quran.surahs) {
      if (normalizeArabic(s.name).contains(nq) || (number != null && s.n == number)) {
        out.add(_surahRow(c, s));
      }
    }
    if (nq.length >= 3) {
      final norm = Quran.normalized;
      var hits = 0;
      for (var i = 0; i < norm.length && hits < 40; i++) {
        for (var j = 0; j < norm[i].length && hits < 40; j++) {
          if (norm[i][j].contains(nq)) {
            out.add(_ayahRow(c, Quran.surahs[i], j + 1));
            hits++;
          }
        }
      }
    }
    return out;
  }

  Widget _surahRow(MC c, Surah s) {
    return _row(
      c,
      badge: ar(s.n),
      title: s.name,
      sub: '${s.rev} · ${ar(s.ayat.length)} ${ayatWord(s.ayat.length)}',
      trailing: 'ص ${ar(s.ayat.first.page)}',
      onTap: () => _open(s.n),
    );
  }

  Widget _ayahRow(MC c, Surah s, int a) {
    final ayah = s.ayat[(a - 1).clamp(0, s.ayat.length - 1).toInt()];
    return InkWell(
      onTap: () => _open(s.n, a),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OctBadge(ar(a)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${s.name} · الآية ${ar(a)}',
                      style: TextStyle(fontSize: 12, color: c.muted)),
                  Text(
                    ayah.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: kQuran, fontSize: 20, height: 1.9, color: c.ink),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    MC c, {
    required String badge,
    required String title,
    required String sub,
    required String trailing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
        child: Row(
          children: [
            OctBadge(badge),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: TextStyle(fontFamily: kTitle, fontSize: 18, color: c.ink)),
                  Text(sub, style: TextStyle(fontSize: 12, color: c.muted)),
                ],
              ),
            ),
            Text(trailing, style: TextStyle(fontSize: 12, color: c.muted)),
          ],
        ),
      ),
    );
  }

  Widget _empty(MC c) {
    final text = _query.trim().isNotEmpty
        ? 'لا توجد نتائج. اكتب الكلمة كما وردت في الآية، مثل «كرسيه».'
        : 'لا توجد آيات محفوظة بعد.\nافتح تفسير أي آية واضغط على علامة الحفظ.';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: c.muted, height: 1.8)),
    );
  }
}

Widget _iconBtn(MC c, IconData icon, String tip, VoidCallback onTap) {
  return Tooltip(
    message: tip,
    child: Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(width: 44, height: 44, child: Icon(icon, color: c.ink, size: 20)),
      ),
    ),
  );
}

Widget iconBtn(BuildContext context, IconData icon, String tip, VoidCallback onTap) =>
    _iconBtn(MC.of(context), icon, tip, onTap);

/// Pill-shaped segmented control in the Mamluk palette.
class Segmented extends StatelessWidget {
  final List<String> labels;
  final List<String>? subLabels;
  final int index;
  final ValueChanged<int> onChanged;

  const Segmented({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.subLabels,
  });

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    final tall = subLabels != null;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.track,
        borderRadius: BorderRadius.circular(tall ? 16 : 999),
      ),
      child: Row(
        children: List<Widget>.generate(labels.length, (i) {
          final on = i == index;
          return Expanded(
            child: Semantics(
              selected: on,
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: tall ? 46 : 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: on ? c.onbg : Colors.transparent,
                    borderRadius: BorderRadius.circular(tall ? 13 : 999),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                          color: on ? c.onfg : c.ink,
                          height: 1.3,
                        ),
                      ),
                      if (tall)
                        Text(
                          subLabels![i],
                          style: TextStyle(
                            fontSize: 11,
                            color: (on ? c.onfg : c.ink).withAlpha(204),
                            height: 1.2,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
