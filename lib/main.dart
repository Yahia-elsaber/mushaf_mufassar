import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:home_widget/home_widget.dart';

import 'data.dart';
import 'home_widgets.dart';
import 'screens/index_screen.dart';
import 'screens/reader_screen.dart';
import 'theme.dart';

final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.init();
  runApp(const MushafApp());
}

class MushafApp extends StatefulWidget {
  const MushafApp({super.key});

  @override
  State<MushafApp> createState() => _MushafAppState();
}

class _MushafAppState extends State<MushafApp> with WidgetsBindingObserver {
  bool _ready = false;
  StreamSubscription<Uri?>? _clicks;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _boot();
  }

  Future<void> _boot() async {
    await Quran.load();
    if (!mounted) return;
    setState(() => _ready = true);

    // Opened from a home-screen widget?
    try {
      final uri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      _openFromWidget(uri);
      _clicks = HomeWidget.widgetClicked.listen(_openFromWidget);
    } catch (_) {}

    // Draw the widget images once the first frame is on screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(seconds: 2), HomeWidgets.refresh);
    });
  }

  void _openFromWidget(Uri? uri) {
    if (uri == null) return;
    final s = int.tryParse(uri.queryParameters['s'] ?? '');
    final a = int.tryParse(uri.queryParameters['a'] ?? '') ?? 1;
    if (s == null || s < 1 || s > 114) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      navKey.currentState?.push(
        MaterialPageRoute<void>(builder: (_) => ReaderScreen(surah: s, ayah: a)),
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _ready) {
      HomeWidgets.refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clicks?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppSettings>(
      valueListenable: Prefs.settings,
      builder: (context, st, _) {
        return MaterialApp(
          navigatorKey: navKey,
          debugShowCheckedModeBanner: false,
          title: 'المصحف المفسَّر',
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: const [ThemeMode.system, ThemeMode.light, ThemeMode.dark][(st.theme < 0 || st.theme > 2) ? 0 : st.theme],
          home: _ready ? const IndexScreen() : const _Splash(),
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final c = MC.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Star(size: 64, stroke: 1.6),
            const SizedBox(height: 16),
            Text(
              'المصحف المفسَّر',
              style: TextStyle(fontFamily: kTitle, fontSize: 24, color: c.ink),
            ),
          ],
        ),
      ),
    );
  }
}
