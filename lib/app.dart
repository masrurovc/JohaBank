import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/brand.dart';
import 'state/app_store.dart';
import 'ui/auth/auth_flow.dart';
import 'ui/auth/lock_screen.dart';
import 'ui/home/shell.dart';
import 'ui/widgets/brand_art.dart';
import 'ui/widgets/kit.dart';

class JohaApp extends StatefulWidget {
  const JohaApp({super.key, required this.store});
  final AppStore store;
  @override
  State<JohaApp> createState() => _JohaAppState();
}

class _JohaAppState extends State<JohaApp>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final _nav = GlobalKey<NavigatorState>();
  late final _open = AnimationController(vsync: this, duration: const Duration(milliseconds: 780));
  AppStore get store => widget.store;

  bool _wasLocked = false;
  bool _showLock = false;
  bool _covered = false;
  Stage _stage = Stage.starting;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    // WidgetsApp dan oldin roʻyxatdan oʻtadi: qulf ustida "orqaga" ostidagi sahifani yopmaydi.
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_sync);
    _open.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        setState(() => _showLock = false);
        _open.value = 0;
      }
    });
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    store.removeListener(_sync);
    _open.dispose();
    super.dispose();
  }

  void _sync() {
    if (store.locked && !_wasLocked) {
      _open.stop();
      _open.value = 0;
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() => _showLock = true);
    } else if (!store.locked && _wasLocked) {
      if (store.stage != Stage.ready ||
          MediaQueryData.fromView(View.of(context)).disableAnimations) {
        setState(() => _showLock = false);
      } else {
        _open.forward(from: 0);
      }
    }
    _wasLocked = store.locked;
    if (store.stage != _stage) {
      _stage = store.stage;
      _nav.currentState?.popUntil((r) => r.isFirst);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (store.stage != Stage.ready) return;
    if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;
      // Ulashish yoki ruxsat oynasida qisqa chiqib-kirish kod soʻratmaydi.
      final allowed = store.systemDialog ? math.max(store.lockAfter, 120) : store.lockAfter;
      if (left != null && DateTime.now().difference(left).inSeconds >= allowed) {
        store.lock();
      }
      if (_covered) setState(() => _covered = false);
    } else {
      if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
        _leftAt ??= DateTime.now();
      }
      // Oxirgi ilovalar roʻyxatida qoldiq koʻrinmasin.
      if (!_covered && !store.systemDialog) setState(() => _covered = true);
    }
  }

  @override
  Future<bool> didPopRoute() async {
    if (!_showLock) return false;
    await SystemNavigator.pop();
    return true;
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: store,
    child: ValueListenableBuilder(
      valueListenable: langNotifier,
      builder: (context, lang, _) {
        final mode = context.select<AppStore, ThemeMode>((s) => s.themeMode);
        return MaterialApp(
          key: ValueKey(lang),
          navigatorKey: _nav,
          title: Brand.name,
          debugShowCheckedModeBanner: false,
          theme: johaTheme(JohaColors.light, Brightness.light),
          darkTheme: johaTheme(JohaColors.dark, Brightness.dark),
          themeMode: mode,
          locale: Locale(lang.name),
          supportedLocales: [for (final l in AppLang.values) Locale(l.name)],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const _Root(),
          builder: (context, child) => AnnotatedRegion(
            value: overlayStyle(Theme.of(context).brightness == Brightness.dark),
            child: Stack(
              children: [
                // Qulf ostidagi ekran oʻqilmaydi va fokus olmaydi.
                ExcludeSemantics(
                  excluding: store.locked,
                  child: ExcludeFocus(excluding: store.locked, child: child!),
                ),
                if (_showLock)
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: !store.locked,
                      child: ArcReveal(t: _open, child: const LockScreen()),
                    ),
                  ),
                if (_covered)
                  Positioned.fill(
                    child: ColoredBox(
                      color: context.c.bg,
                      child: const Center(child: JohaMark(size: 84)),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _Root extends StatelessWidget {
  const _Root();
  @override
  Widget build(BuildContext context) {
    final (stage, ready) = context.select<AppStore, (Stage, bool)>((s) => (s.stage, s.hasData));
    return switch (stage) {
      Stage.signedOut => const WelcomePage(),
      Stage.createPin => const SetupFlow(),
      Stage.ready when ready => const Shell(),
      _ => const Scaffold(body: Center(child: JohaMark(size: 84))),
    };
  }
}
