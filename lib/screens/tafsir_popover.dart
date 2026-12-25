import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../theme.dart';
import 'index_screen.dart' show Segmented, iconBtn;

/// Shows the floating tafsir card anchored to [anchor] (a global position on the ayah).
Future<void> showTafsirPopover(
  BuildContext context, {
  required int surah,
  required int ayah,
  required Offset anchor,
}) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black.withAlpha(15),
      barrierLabel: 'إغلاق',
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (ctx, a1, a2) => _PopoverLayout(surah: surah, ayah: ayah, anchor: anchor),
      transitionsBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

class _PopoverLayout extends StatelessWidget {
  final int surah;
  final int ayah;
  final Offset anchor;

  const _PopoverLayout({required this.surah, required this.ayah, required this.anchor});

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final topSafe = mq.padding.top + 8;
    final bottomSafe = mq.padding.bottom + 8;
    final width = math.min(400.0, size.width - 24);
    final below = anchor.dy < size.height * 0.5;
    final left = (anchor.dx - width / 2).clamp(12.0, size.width - width - 12).toDouble();
    final tailX = (anchor.dx - left).clamp(28.0, width - 28).toDouble();
    final double maxH = below
        ? size.height - (anchor.dy + 22) - bottomSafe
        : anchor.dy - 22 - topSafe;

    final card = Material(
      color: c.surface,
      elevation: 0,
      borderRadius: BorderRadius.circular(28),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: math.max(220.0, maxH)),
        child: TafsirCard(surah: surah, ayah: ayah),
      ),
    );

    final tail = Transform.rotate(
      angle: math.pi / 4,
      child: Container(width: 18, height: 18, color: c.surface),
    );

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).maybePop(),
          ),
        ),
        Positioned(
          left: left,
          width: width,
          top: below ? anchor.dy + 22 : null,
          bottom: below ? null : size.height - anchor.dy + 22,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(41),
                  blurRadius: 40,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: tailX - 9,
                  top: below ? -8 : null,
                  bottom: below ? null : -8,
                  child: tail,
                ),
                card,
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class TafsirCard extends StatefulWidget {
  final int surah;
  final int ayah;

  const TafsirCard({super.key, required this.surah, required this.ayah});

  @override
  State<TafsirCard> createState() => _TafsirCardState();
}

class _TafsirCardState extends State<TafsirCard> {
  late int _ti;
  late Future<TafsirResult> _future;
  bool _copied = false;
  late bool _saved;

  @override
  void initState() {
    super.initState();
    _ti = Prefs.sessionTab ?? Prefs.settings.value.defTafsir;
    _future = Tafsir.get(_ti, widget.surah, widget.ayah);
    _saved = Prefs.isBookmarked(widget.surah, widget.ayah);
  }

  void _setTab(int i) {
    setState(() {
      _ti = i;
      Prefs.sessionTab = i;
      _future = Tafsir.get(_ti, widget.surah, widget.ayah);
    });
  }

  Future<void> _copy() async {
    final s = Quran.surahs[widget.surah - 1];
    final text = '${s.ayat[widget.ayah - 1].text} ﴿${ar(widget.ayah)}﴾ [${s.name}]';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() => _copied = true);
    Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _openFull() {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(MaterialPageRoute<void>(
      builder: (_) => FullTafsirScreen(surah: widget.surah, ayah: widget.ayah, tab: _ti),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Star(size: 20, stroke: 1.3),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'الآية ${ar(widget.ayah)}',
                  style: TextStyle(fontFamily: kTitle, fontSize: 16, color: c.ink),
                ),
              ),
              IconButton(
                tooltip: 'إغلاق',
                icon: Icon(Icons.close, color: c.muted, size: 20),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          Segmented(
            labels: kTafsirs.map((t) => t.name).toList(),
            subLabels: kTafsirs.map((t) => t.level).toList(),
            index: _ti,
            onChanged: _setTab,
          ),
          const SizedBox(height: 10),
          Flexible(
            child: FutureBuilder<TafsirResult>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2, color: c.gold),
                      ),
                    ),
                  );
                }
                if (snap.hasError || !snap.hasData) {
                  return Text('تعذّر تحميل التفسير.', style: TextStyle(color: c.muted));
                }
                return SingleChildScrollView(
                  child: _TafsirBody(result: snap.data!, ti: _ti, lead: true),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Divider(height: 1, color: c.line),
          Row(
            children: [
              TextButton.icon(
                onPressed: _openFull,
                icon: Icon(Icons.open_in_full, size: 16, color: c.ink),
                label: Text(
                  _ti == 2 ? 'اقرأ الكل' : 'افتح في شاشة كاملة',
                  style: TextStyle(fontWeight: FontWeight.w600, color: c.ink, fontSize: 13.5),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'نسخ الآية',
                onPressed: _copy,
                icon: Icon(_copied ? Icons.check : Icons.copy_rounded, color: _copied ? c.gold : c.ink, size: 20),
              ),
              IconButton(
                tooltip: _saved ? 'إزالة من المحفوظات' : 'حفظ الآية',
                onPressed: () => setState(() => _saved = Prefs.toggleBookmark(widget.surah, widget.ayah)),
                icon: Icon(_saved ? Icons.bookmark : Icons.bookmark_border, color: _saved ? c.gold : c.ink, size: 21),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TafsirBody extends StatelessWidget {
  final TafsirResult result;
  final int ti;

  /// In the floating card, Ibn Kathir shows only its opening paragraphs.
  final bool lead;

  const _TafsirBody({required this.result, required this.ti, required this.lead});

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    final info = kTafsirs[ti];
    final children = <Widget>[];
    if (result.grouped) {
      children.add(Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          decoration: BoxDecoration(color: c.track, borderRadius: BorderRadius.circular(999)),
          child: Text(
            'تفسير الآيات ${ar(result.from)}–${ar(result.to)} معًا',
            style: TextStyle(fontSize: 12, color: c.muted),
          ),
        ),
      ));
    }
    if (result.text.isEmpty) {
      children.add(Text(
        'لم يُفرِد ${info.full} لهذه الآية تعليقًا مستقلًا في هذا المصدر. جرّب تفسيرًا آخر.',
        style: TextStyle(fontSize: 15, height: 1.9, color: c.ink),
      ));
    } else {
      var ps = paragraphs(result.text);
      if (lead && ti == 2) {
        final picked = <String>[];
        var len = 0;
        for (final p in ps) {
          if (len >= 260) break;
          picked.add(p);
          len += p.length;
        }
        ps = picked;
      }
      for (final p in ps) {
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(p, style: TextStyle(fontSize: lead ? 15 : 17, height: lead ? 1.95 : 2.0, color: c.ink)),
        ));
      }
    }
    children.add(Text('المصدر: ${info.full}', style: TextStyle(fontSize: 12, color: c.muted)));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}

class FullTafsirScreen extends StatefulWidget {
  final int surah;
  final int ayah;
  final int tab;

  const FullTafsirScreen({super.key, required this.surah, required this.ayah, required this.tab});

  @override
  State<FullTafsirScreen> createState() => _FullTafsirScreenState();
}

class _FullTafsirScreenState extends State<FullTafsirScreen> {
  late int _ti;
  late Future<TafsirResult> _future;

  @override
  void initState() {
    super.initState();
    _ti = widget.tab;
    _future = Tafsir.get(_ti, widget.surah, widget.ayah);
  }

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    final s = Quran.surahs[widget.surah - 1];
    final fs = Prefs.settings.value.fontSize;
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
                        Text(kTafsirs[_ti].full, style: TextStyle(fontFamily: kTitle, fontSize: 17, color: c.ink)),
                        Text('${s.name} · الآية ${ar(widget.ayah)}', style: TextStyle(fontSize: 12, color: c.muted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Divider(height: 1, color: c.line),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: c.line),
                    ),
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: '${s.ayat[widget.ayah - 1].text}\u00A0'),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: AyahMarker(n: widget.ayah, size: fs * 1.2),
                        ),
                      ]),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(fontFamily: kQuran, fontSize: fs * 0.95, height: 2.1, color: c.ink),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Segmented(
                    labels: kTafsirs.map((t) => t.name).toList(),
                    subLabels: kTafsirs.map((t) => t.level).toList(),
                    index: _ti,
                    onChanged: (i) => setState(() {
                      _ti = i;
                      Prefs.sessionTab = i;
                      _future = Tafsir.get(i, widget.surah, widget.ayah);
                    }),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<TafsirResult>(
                    future: _future,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: c.gold)),
                        );
                      }
                      if (!snap.hasData) {
                        return Text('تعذّر تحميل التفسير.', style: TextStyle(color: c.muted));
                      }
                      return _TafsirBody(result: snap.data!, ti: _ti, lead: false);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
