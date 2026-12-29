import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' hide Category;
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/i18n.dart';
import '../core/money.dart';
import '../core/security.dart';
import '../data/api.dart';
import '../data/models.dart';

enum Stage { starting, signedOut, createPin, ready }

class AppStore extends ChangeNotifier {
  AppStore({required this.api, required this.vault, required this.prefs, Biometrics? biometrics})
    : biometrics = biometrics ?? Biometrics(),
      pin = PinGuard(vault);

  final JohaApi api;
  final Vault vault;
  final SharedPreferences prefs;
  final Biometrics biometrics;
  final PinGuard pin;

  Stage stage = Stage.starting;
  bool locked = false;
  Snapshot? _data;
  bool bioAvailable = false;

  /// Tizim oynasi (biometriya, kamera, ulashish) ochiq: fon qulfi ishlamasin.
  bool systemDialog = false;

  Snapshot get data => _data!;
  bool get hasData => _data != null;

  // --- Sozlamalar

  ThemeMode get themeMode => ThemeMode.values.byName(prefs.getString('theme') ?? 'dark');
  bool get hideBalance => prefs.getBool('hide') ?? false;
  bool get bioOn => bioAvailable && (prefs.getBool('bio') ?? false);
  int get lockAfter => prefs.getInt('lockAfter') ?? 60;

  void setTheme(ThemeMode m) => _pref(prefs.setString('theme', m.name));
  void toggleBalance() => _pref(prefs.setBool('hide', !hideBalance));
  void setLockAfter(int seconds) => _pref(prefs.setInt('lockAfter', seconds));
  void setLang(AppLang l) {
    langNotifier.value = l;
    _pref(prefs.setString('lang', l.name));
  }

  void _pref(Future<void> save) {
    unawaited(save);
    notifyListeners();
  }

  /// Yoqishdan oldin biometriyaning oʻzi bilan tasdiqlanadi.
  Future<BioResult> setBiometrics(bool on) async {
    if (on) {
      final r = await _bio('Tez kirishni yoqish'.tr);
      if (r != BioResult.ok) return r;
    }
    _pref(prefs.setBool('bio', on));
    return BioResult.ok;
  }

  // --- Kirish

  Future<void> start() async {
    langNotifier.value = AppLang.values.byName(prefs.getString('lang') ?? 'uz');
    bioAvailable = await biometrics.available();
    if (!await api.hasSession()) {
      stage = Stage.signedOut;
    } else if (!await pin.isSet()) {
      stage = Stage.createPin;
    } else {
      stage = Stage.ready;
      locked = true;
    }
    notifyListeners();
    if (stage != Stage.signedOut) await refresh();
  }

  Future<void> signIn(String ticket, String code) async {
    await api.signIn(ticket, code);
    await refresh();
    stage = Stage.createPin;
    notifyListeners();
  }

  Future<void> createPin(String code) async {
    await pin.set(code);
    bioAvailable = await biometrics.available();
  }

  void finishSetup() {
    stage = Stage.ready;
    locked = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    await api.signOut();
    await pin.clear();
    await prefs.remove('bio');
    stage = Stage.signedOut;
    locked = false;
    notifyListeners();
  }

  void lock() {
    if (stage != Stage.ready || locked) return;
    locked = true;
    notifyListeners();
  }

  void _unlock() {
    locked = false;
    notifyListeners();
    unawaited(refresh());
  }

  Future<PinCheck> checkPin(String code) async {
    final r = await pin.verify(code);
    if (r.outcome == PinOutcome.wiped) await signOut();
    return r;
  }

  Future<PinCheck> unlockWithPin(String code) async {
    final r = await checkPin(code);
    if (r.outcome == PinOutcome.ok) _unlock();
    return r;
  }

  Future<BioResult> unlockWithBio() async {
    final r = await _bio('Joha Bank ilovasiga kirish'.tr);
    if (r == BioResult.ok) _unlock();
    return r;
  }

  Future<BioResult> _bio(String reason) => guardSystemDialog(() => biometrics.authenticate(reason));
  Future<BioResult> confirmWithBio(String reason) => _bio(reason);

  Future<T> guardSystemDialog<T>(Future<T> Function() run) async {
    systemDialog = true;
    try {
      return await run();
    } finally {
      // Ilova qayta faol boʻlganda keladigan hodisa oʻtib ketsin.
      Timer(const Duration(milliseconds: 600), () => systemDialog = false);
    }
  }

  // --- Maʼlumot

  Timer? _kycTimer;

  Future<void> refresh() async {
    final s = await api.snapshot();
    _data = s;
    notifyListeners();
    _kycTimer?.cancel();
    if (s.profile.kyc == KycStatus.pending) {
      _kycTimer = Timer(const Duration(seconds: 2), () => unawaited(refresh()));
    }
  }

  /// API amalini bajaradi va ekrandagi maʼlumotni yangilaydi.
  Future<T> run<T>(Future<T> Function(JohaApi api) action) async {
    final r = await action(api);
    await refresh();
    return r;
  }

  static final _rnd = Random.secure();
  static String newKey() =>
      List.generate(4, (_) => _rnd.nextInt(1 << 30).toRadixString(36)).join('-');

  // --- Hisoblangan qiymatlar

  List<BankCard> get cards => data.cards;
  BankCard? cardById(String id) {
    for (final c in cards) {
      if (c.id == id) return c;
    }
    return null;
  }

  BankCard? get primaryCard {
    for (final c in cards) {
      if (c.primary) return c;
    }
    return cards.isEmpty ? null : cards.first;
  }

  int get totalUzs => cards.fold(0, (a, c) => a + toUzs(c.balance, c.currency));

  int toUzs(int minor, Currency c) {
    if (c == Currency.uzs) return minor;
    return minor * data.rates.firstWhere((r) => r.currency == c).buy ~/ 100;
  }

  int get unread => data.notices.where((n) => !n.read).length;

  /// Oy boʻyicha xarajatlar, soʻmda.
  Map<Category, int> spendingIn(DateTime month) {
    final m = <Category, int>{};
    for (final t in data.txns) {
      if (!t.spending || t.at.year != month.year || t.at.month != month.month) continue;
      m[t.category] = (m[t.category] ?? 0) + toUzs(-t.amount, t.currency);
    }
    return Map.fromEntries(m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
  }

  @override
  void dispose() {
    _kycTimer?.cancel();
    super.dispose();
  }
}
