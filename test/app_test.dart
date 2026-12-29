import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joha/app.dart';
import 'package:joha/core/i18n.dart';
import 'package:joha/core/security.dart';
import 'package:joha/data/demo_api.dart';
import 'package:joha/data/models.dart';
import 'package:joha/state/app_store.dart';
import 'package:joha/ui/cards/add_card_page.dart';
import 'package:joha/ui/cards/card_page.dart';
import 'package:joha/ui/history/analytics_page.dart';
import 'package:joha/ui/payments/pay_page.dart';
import 'package:joha/ui/payments/payments_page.dart';
import 'package:joha/ui/profile/kyc_page.dart';
import 'package:joha/ui/profile/notices_page.dart';
import 'package:joha/ui/profile/support_page.dart';
import 'package:joha/ui/services/deposits_page.dart';
import 'package:joha/ui/services/exchange_page.dart';
import 'package:joha/ui/services/loan_page.dart';
import 'package:joha/ui/services/savings_page.dart';
import 'package:joha/ui/transfer/qr_pages.dart';
import 'package:joha/ui/transfer/transfer_page.dart';
import 'package:joha/data/catalog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeBio extends Biometrics {
  FakeBio({this.has = false, this.answer = BioResult.ok});
  bool has;
  BioResult answer;
  int asked = 0;
  @override
  Future<bool> available() async => has;
  @override
  Future<BioResult> authenticate(String reason) async {
    asked++;
    return answer;
  }
}

Future<void> loadFonts() async {
  for (final (family, files) in [
    ('Onest', ['Onest-400', 'Onest-500', 'Onest-600', 'Onest-700']),
    ('Unbounded', ['Unbounded-500', 'Unbounded-600']),
  ]) {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await l.load();
  }
}

void main() {
  setUpAll(loadFonts);

  late AppStore store;
  late FakeBio bio;
  String? disk;

  Future<AppStore> make({bool signedIn = true, Map<String, Object> prefs = const {}}) async {
    SharedPreferences.setMockInitialValues(prefs);
    final vault = MemoryVault();
    final api = DemoApi(
      read: () async => disk,
      write: (v) async => disk = v,
      latency: Duration.zero,
      kycDelay: Duration.zero,
    );
    bio = FakeBio();
    final s = AppStore(
      api: api,
      vault: vault,
      prefs: await SharedPreferences.getInstance(),
      biometrics: bio,
    );
    if (signedIn) {
      await api.signIn(await api.requestOtp('901234567'), DemoApi.demoCode);
      await s.pin.set('2580');
    }
    return s;
  }

  setUp(() => disk = null);
  tearDown(() => langNotifier.value = AppLang.uz);

  Future<void> pin(WidgetTester t, String code) async {
    for (final d in code.split('')) {
      await t.tap(find.text(d).last);
      await t.pump(const Duration(milliseconds: 50));
    }
    // compute() haqiqiy izolatda ishlaydi.
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await t.pumpAndSettle();
  }

  Future<void> open(WidgetTester t, AppStore s, {Size size = const Size(390, 844)}) async {
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(JohaApp(store: s));
    await t.runAsync(s.start);
    await t.pumpAndSettle();
  }

  testWidgets('qulf: notoʻgʻri kod kiritmaydi, toʻgʻrisi ochadi', (t) async {
    store = (await t.runAsync(make))!;
    await open(t, store);
    expect(store.locked, isTrue);
    await pin(t, '1111');
    expect(store.locked, isTrue);
    expect(find.textContaining('Kod notoʻgʻri'), findsOneWidget);
    await pin(t, '2580');
    expect(store.locked, isFalse);
    expect(find.text('Hamma kartalarda'), findsOneWidget);
  });

  testWidgets('biometriya yoqilgan boʻlsa ochilishda oʻzi soʻraydi', (t) async {
    store = (await t.runAsync(() => make(prefs: {'bio': true})))!;
    bio.has = true;
    await open(t, store);
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(bio.asked, 1);
    expect(store.locked, isFalse);
  });

  testWidgets('fonda uzoq tursa qulflanadi va ostidagi sahifa yopilmaydi', (t) async {
    store = (await t.runAsync(() => make(prefs: {'lockAfter': 0})))!;
    await open(t, store);
    await pin(t, '2580');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(store.locked, isTrue);
  });

  testWidgets('8 marta xato: ilova tozalanadi', (t) async {
    store = (await t.runAsync(make))!;
    await open(t, store);
    await t.runAsync(() => store.vault.write('pin_fails', '7|'));
    await pin(t, '1111');
    expect(store.stage, Stage.signedOut);
    expect(disk, isNull);
    expect(find.text('Telefon raqami bilan kirish'), findsOneWidget);
  });

  testWidgets('toʻliq yoʻl: oʻtkazma kod bilan tasdiqlanadi va pul yechiladi', (t) async {
    store = (await t.runAsync(make))!;
    await open(t, store);
    await pin(t, '2580');
    final before = store.primaryCard!.balance;
    await t.tap(find.text('Pul oʻtkazish'));
    await t.pumpAndSettle();
    await t.tap(find.text('Sinov raqamini toʻldirish'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(1), '100000');
    await t.pumpAndSettle();
    await t.tap(find.text('Davom etish'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('yuborish'));
    // Oyna ortidagi tugma aylanib turadi, shuning uchun pumpAndSettle emas.
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    for (final d in '2580'.split('')) {
      await t.tap(find.text(d).last);
      await t.pump(const Duration(milliseconds: 50));
    }
    for (var i = 0; i < 40 && find.text('Bajarildi').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pumpAndSettle();
    expect(find.text('Bajarildi'), findsOneWidget);
    expect(store.primaryCard!.balance, before - 10050000);
  });

  // Har sahifa kichik ekranda va katta shriftda ham toshib ketmasligi kerak.
  final pages = <String, Widget Function(AppStore)>{
    'oʻtkazma': (_) => const TransferPage(),
    'qr': (_) => const MyQrPage(),
    'karta': (s) => CardPage(id: s.primaryCard!.id),
    'karta ulash': (_) => const LinkCardPage(),
    'karta ochish': (_) => const IssueCardPage(),
    'toʻlovlar': (_) => const PaymentsPage(),
    'mobil': (_) => const PayPage(),
    'elektr': (_) => PayPage(service: serviceById('electricity')),
    'tahlil': (_) => const AnalyticsPage(),
    'ayirboshlash': (_) => const ExchangePage(),
    'jamgʻarma': (_) => const SavingsPage(),
    'omonat': (_) => const DepositsPage(),
    'omonat ochish': (_) => OpenDepositPage(product: depositProducts.first),
    'kredit': (_) => const LoanPage(),
    'identifikatsiya': (_) => const KycPage(),
    'xabarlar': (_) => const NoticesPage(),
    'yordam': (_) => const SupportPage(),
  };
  for (final lang in AppLang.values) {
    for (final scale in [1.0, 1.4]) {
      testWidgets('sigʻish: 340×640, ${lang.name}, shrift ×$scale', (t) async {
        store = (await t.runAsync(() => make(prefs: {'lang': lang.name})))!;
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await open(t, store, size: const Size(340, 640));
        expect(t.takeException(), isNull, reason: 'qulf');
        await pin(t, '2580');
        expect(store.locked, isFalse);
        expect(t.takeException(), isNull, reason: 'asosiy');
        final nav = t.state<NavigatorState>(find.byType(Navigator).first);
        for (final e in pages.entries) {
          nav.push(MaterialPageRoute<void>(builder: (_) => e.value(store)));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: e.key);
          final list = find.byType(Scrollable).last;
          await t.drag(list, const Offset(0, -600), warnIfMissed: false);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '${e.key}, pasti');
          nav.pop();
          await t.pumpAndSettle();
        }
      });
    }
  }

  test('xarajat oy boʻyicha faqat haqiqiy chiqimlarni qoʻshadi', () async {
    store = await make();
    await store.refresh();
    final now = DateTime.now();
    final sum = store.spendingIn(now).values.fold(0, (a, b) => a + b);
    final manual = store.data.txns
        .where((x) => x.spending && x.at.year == now.year && x.at.month == now.month)
        .fold(0, (a, x) => a - x.amount);
    expect(sum, manual);
    expect(store.spendingIn(now).containsKey(Category.income), isFalse);
  });
}
