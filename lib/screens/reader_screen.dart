import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../data.dart';
import '../theme.dart';
import 'index_screen.dart' show iconBtn;
import 'settings_sheet.dart';
import 'tafsir_popover.dart';

class ReaderScreen extends StatefulWidget {
  final int surah;
  final int ayah;

  const ReaderScreen({super.key, required this.surah, this.ayah = 1});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final Surah _s;

  /// Ayah indexes (0-based) grouped by mushaf page.
  late final List<List<int>> _pages;
  late final List<LongPressGestureRecognizer> _lp;
  final ItemScrollController _scroll = ItemScrollController();
  final ItemPositionsListener _positions = ItemPositionsListener.create();

  int? _selected;
  int? _flash;
  int _curPageIdx = 0;
  Timer? _flashTimer;
  bool _hintShown = false;

  @override
  void initState() {
    super.initState();
    _s = Quran.surahs[widget.surah - 1];
    final pages = <List<int>>[];
    int? last;
    for (var i = 0; i < _s.ayat.length; i++) {
      final p = _s.ayat[i].page;
      if (p != last) {
        pages.add(<int>[]);
        last = p;
      }
      pages.last.add(i);
    }
    _pages = pages;
    _lp = List<LongPressGestureRecognizer>.generate(_s.ayat.length, (i) {
      return LongPressGestureRecognizer()
        ..onLongPressStart = (LongPressStartDetails d) => _open(i + 1, d.globalPosition);
    });
    final target = widget.ayah.clamp(1, _s.ayat.length).toInt();
    _curPageIdx = _pageIndexOf(target);
    if (target > 1) {
      _flash = target;
      _flashTimer = Timer(const Duration(milliseconds: 1800), () {
        if (mounted) setState(() => _flash = null);
      });
    }
    _positions.itemPositions.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeHint());
  }

  int _pageIndexOf(int ayah) {
    for (var k = 0; k < _pages.length; k++) {
      if (_pages[k].contains(ayah - 1)) return k;
    }
    return 0;
  }

  void _maybeHint() {
    if (_hintShown || !mounted) return;
    _hintShown = true;
    if (Prefs.bookmarks.isEmpty && Prefs.pagesRead < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('اضغط مطولًا على أي آية، أو على رقمها، لتقرأ تفسيرها'),
          duration: Duration(seconds: 4),
        ),
      );
    }
  }

  void _onScroll() {
    // Positions can be reported mid-layout; never touch state during that phase.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleScroll();
      });
    } else {
      _handleScroll();
    }
  }

  void _handleScroll() {
    final items = _positions.itemPositions.value;
    if (items.isEmpty) return;
    var best = 1 << 30;
    for (final it in items) {
      if (it.itemTrailingEdge > 0.15 && it.index < best) best = it.index;
    }
    if (best == 1 << 30) return;
    final idx = (best - 1).clamp(0, _pages.length - 1).toInt();
    if (idx != _curPageIdx) setState(() => _curPageIdx = idx);
    final first = _pages[idx].first;
    Prefs.saveLast(_s.n, first + 1, _s.ayat[first].page);
  }

  Future<void> _open(int ayah, Offset pos) async {
    HapticFeedback.selectionClick();
    setState(() => _selected = ayah);
    await showTafsirPopover(context, surah: _s.n, ayah: ayah, anchor: pos);
    if (mounted) setState(() => _selected = null);
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    _positions.itemPositions.removeListener(_onScroll);
    for (final r in _lp) {
      r.dispose();
    }
    super.dispose();
  }

  void _goSurah(int n) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ReaderScreen(surah: n)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    return ValueListenableBuilder<AppSettings>(
      valueListenable: Prefs.settings,
      builder: (context, st, _) {
        final first = _s.ayat[_pages[_curPageIdx].first];
        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                  child: Row(
                    children: [
                      iconBtn(context, Icons.arrow_back, 'رجوع', () => Navigator.of(context).maybePop()),
                      Expanded(
                        child: Column(
                          children: [
                            Text(_s.name, style: TextStyle(fontFamily: kTitle, fontSize: 17, color: c.ink)),
                            Text(
                              'الجزء ${ar(first.juz)} · الصفحة ${ar(first.page)}',
                              style: TextStyle(fontSize: 12, color: c.muted),
                            ),
                          ],
                        ),
                      ),
                      iconBtn(context, Icons.tune, 'الإعدادات', () => showSettingsSheet(context)),
                    ],
                  ),
                ),
                Divider(height: 1, color: c.line),
                Expanded(
                  child: ScrollablePositionedList.builder(
                    itemCount: _pages.length + 2,
                    initialScrollIndex: widget.ayah > 1 ? _pageIndexOf(widget.ayah) + 1 : 0,
                    itemScrollController: _scroll,
                    itemPositionsListener: _positions,
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
                    itemBuilder: (context, i) {
                      if (i == 0) return _header(c, st);
                      if (i == _pages.length + 1) return _footer(c);
                      return _page(c, st, i - 1);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header(MC c, AppSettings st) {
    return Column(
      children: [
        const SizedBox(height: 14),
        Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: c.gold),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: c.gold.withAlpha(89)),
              borderRadius: BorderRadius.circular(2),
            ),
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Star(size: 30, dot: c.ink),
                Text('سورة ${_s.name}', style: TextStyle(fontFamily: kTitle, fontSize: 25, color: c.ink)),
                Star(size: 30, dot: c.ink),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${_s.rev} · ${ar(_s.ayat.length)} ${ayatWord(_s.ayat.length)}',
          style: TextStyle(fontSize: 12, color: c.muted),
        ),
        if (_s.basm != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _s.basm!,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontFamily: kQuran, fontSize: st.fontSize, height: 2.1, color: c.ink),
            ),
          ),
      ],
    );
  }

  Widget _page(MC c, AppSettings st, int pi) {
    final fs = st.fontSize;
    final base = TextStyle(fontFamily: kQuran, fontSize: fs, height: 2.2, color: c.ink);
    final spans = <InlineSpan>[];
    for (final i in _pages[pi]) {
      final a = _s.ayat[i];
      final on = _selected == i + 1 || _flash == i + 1;
      final style = on ? base.copyWith(backgroundColor: c.hl) : base;
      spans.add(TextSpan(text: a.text, style: style, recognizer: _lp[i]));
      if (a.sajda) {
        spans.add(TextSpan(text: '\u00A0۩', style: style.copyWith(color: c.gold)));
      }
      spans.add(TextSpan(text: '\u00A0', style: style));
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: AyahMarker(
          n: i + 1,
          size: fs * 1.3,
          active: on,
          onTap: (pos) => _open(i + 1, pos),
        ),
      ));
      spans.add(TextSpan(text: ' ', style: base));
    }
    final page = _s.ayat[_pages[pi].first].page;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(children: spans),
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Expanded(child: Divider(color: c.gold.withAlpha(128), thickness: 1)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'الصفحة ${ar(page)}',
                  style: TextStyle(fontSize: 12, color: c.muted),
                ),
              ),
              Expanded(child: Divider(color: c.gold.withAlpha(128), thickness: 1)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _footer(MC c) {
    final n = _s.n;
    Widget nav(String label, int target) {
      final s = Quran.surahs[target - 1];
      return Expanded(
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: c.line),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _goSurah(target),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 12, color: c.muted)),
                  Text(s.name, style: TextStyle(fontFamily: kTitle, fontSize: 17, color: c.ink)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Row(
        children: [
          if (n < 114) nav('السورة التالية', n + 1),
          if (n < 114 && n > 1) const SizedBox(width: 10),
          if (n > 1) nav('السورة السابقة', n - 1),
        ],
      ),
    );
  }
}
