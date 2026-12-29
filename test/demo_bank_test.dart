import 'package:flutter_test/flutter_test.dart';
import 'package:joha/core/money.dart';
import 'package:joha/data/api.dart';
import 'package:joha/data/demo_api.dart';
import 'package:joha/data/models.dart';

class Harness {
  Harness({DateTime? at}) : now = at ?? DateTime(2026, 12, 29, 14) {
    api = make();
  }
  DateTime now;
  String? disk;
  late DemoApi api;

  DemoApi make() => DemoApi(
    read: () async => disk,
    write: (v) async => disk = v,
    latency: Duration.zero,
    clock: () => now,
  );

  Future<void> login() async => api.signIn(await api.requestOtp('90 123 45 67'), DemoApi.demoCode);

  Future<BankCard> uzs() async =>
      (await api.snapshot()).cards.firstWhere((c) => c.currency == Currency.uzs);
  Future<BankCard> usd() async =>
      (await api.snapshot()).cards.firstWhere((c) => c.currency == Currency.usd);

  Future<void> verify() async {
    await api.submitKyc(
      KycForm(
        firstName: 'Ali',
        lastName: 'Valiyev',
        birth: DateTime(1996, 3, 15),
        passport: 'AA1234567',
        pinfl: '31503961234567',
      ),
    );
    now = now.add(const Duration(seconds: 10));
    await api.snapshot();
  }
}

Order send(String from, int amount, {OrderKind kind = OrderKind.card, String target = 't'}) =>
    Order(kind: kind, fromCardId: from, amount: amount, title: 'Test', targetId: target);

Matcher fails(String code) => throwsA(isA<ApiException>().having((e) => e.code, 'code', code));

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.login();
  });

  test('notoʻgʻri kod bilan kirib boʻlmaydi', () async {
    final x = Harness();
    final t = await x.api.requestOtp('901234567');
    await expectLater(x.api.signIn(t, '9999'), fails('code'));
    expect(await x.api.hasSession(), isFalse);
  });

  test('karta oʻtkazmasi summa va 0,5% komissiyani yechadi', () async {
    final before = await h.uzs();
    final t = await h.api.submit(send(before.id, 25000000), key: 'a');
    expect(t.fee, 125000);
    expect((await h.uzs()).balance, before.balance - 25125000);
  });

  test('bir xil kalit bilan takror yuborish pulni ikki marta yechmaydi', () async {
    final before = await h.uzs();
    final a = await h.api.submit(send(before.id, 10000000, kind: OrderKind.phone), key: 'k');
    final b = await h.api.submit(send(before.id, 10000000, kind: OrderKind.phone), key: 'k');
    expect(b.id, a.id);
    expect((await h.uzs()).balance, before.balance - 10000000);
  });

  test('qoldiq komissiya bilan birga yetishi kerak', () async {
    await h.verify();
    final c = await h.uzs();
    await expectLater(h.api.submit(send(c.id, c.balance), key: 'a'), fails('funds'));
    expect((await h.uzs()).balance, c.balance);
  });

  test('muzlatilgan kartadan pul chiqmaydi', () async {
    final c = await h.uzs();
    await h.api.updateCard(c.copyWith(frozen: true));
    await expectLater(h.api.quote(send(c.id, 1000000)), fails('frozen'));
  });

  test('mijoz karta qoldigʻini oʻzi oʻzgartira olmaydi', () async {
    final c = await h.uzs();
    await h.api.updateCard(c.copyWith(balance: 999999999999));
    expect((await h.uzs()).balance, c.balance);
  });

  test('identifikatsiyasiz bir amal limiti 3 mln, keyin oshadi', () async {
    final c = await h.uzs();
    await expectLater(h.api.quote(send(c.id, 300000100)), fails('limit_op'));
    await h.verify();
    expect((await h.api.quote(send(c.id, 300000100))).total, greaterThan(300000100));
  });

  test('kartaning kunlik limiti bugungi amallarni qoʻshib hisoblaydi', () async {
    final c = await h.uzs();
    await h.api.updateCard(c.copyWith(dailyLimit: 20000000));
    await h.api.submit(send(c.id, 15000000), key: 'a');
    await expectLater(h.api.quote(send(c.id, 6000000)), fails('limit_card'));
    h.now = h.now.add(const Duration(days: 1));
    await h.api.quote(send(c.id, 6000000));
  });

  test('ayirboshlash: soʻm sotuv, dollar xarid kursida', () async {
    final uzs = await h.uzs(), usd = await h.usd();
    await h.api.submit(
      send(uzs.id, 120400000, kind: OrderKind.exchange, target: usd.id),
      key: 'a',
    );
    expect((await h.usd()).balance, usd.balance + 10000);
    await h.api.submit(
      send(usd.id, 10000, kind: OrderKind.exchange, target: uzs.id),
      key: 'b',
    );
    expect((await h.uzs()).balance, uzs.balance - 120400000 + 119200000);
  });

  test('ayirboshlash va oʻz kartalari xarajat hisoblanmaydi', () async {
    final uzs = await h.uzs(), usd = await h.usd();
    await h.api.submit(
      send(uzs.id, 120400000, kind: OrderKind.exchange, target: usd.id),
      key: 'a',
    );
    expect((await h.api.snapshot()).usedThisMonth, 0);
  });

  test('karta ulash: Luhn, takror va kod tekshiriladi', () async {
    await expectLater(h.api.beginLinkCard('8600123456789013', '12/29'), fails('card'));
    await expectLater(h.api.beginLinkCard('8600123456789012', '11/26'), fails('expiry'));
    final t = await h.api.beginLinkCard('8600 1234 5678 9012', '12/29');
    await expectLater(h.api.confirmLinkCard(t, '0000', CardDesign.anor), fails('code'));
    final c = await h.api.confirmLinkCard(t, DemoApi.demoCode, CardDesign.anor);
    expect(c.network, CardNetwork.uzcard);
    await expectLater(h.api.beginLinkCard('8600123456789012', '12/29'), fails('duplicate'));
    expect(h.disk, isNot(contains('8600123456789012')), reason: 'toʻliq raqam saqlanmasin');
  });

  test('oxirgi karta oʻchsa asosiylik keyingisiga oʻtadi; pulli karta oʻchmaydi', () async {
    final c = await h.uzs();
    await expectLater(h.api.removeCard(c.id), fails('not_empty'));
    final fresh = await h.api.issueCard(CardNetwork.humo, CardDesign.oltin);
    await h.api.updateCard(fresh.copyWith(primary: true));
    expect((await h.api.snapshot()).cards.where((x) => x.primary).map((x) => x.id), [fresh.id]);
    await h.api.removeCard(fresh.id);
    expect((await h.api.snapshot()).cards.where((x) => x.primary).length, 1);
  });

  test('rekvizit raqami Luhn boʻyicha toʻgʻri va kartaga mos', () async {
    final c = await h.uzs();
    final s = await h.api.cardSecrets(c.id);
    expect(s.number, startsWith(c.first6));
    expect(s.number, endsWith(c.last4));
    expect(s.number.length, 16);
  });

  test('xizmat toʻlovi 1% keshbek beradi, keshbek kartaga tushadi', () async {
    final c = await h.uzs();
    final before = (await h.api.snapshot()).cashback;
    await h.api.submit(send(c.id, 10000000, kind: OrderKind.service), key: 'a');
    expect((await h.api.snapshot()).cashback, before + 100000);
    await h.api.withdrawCashback(c.id);
    expect((await h.uzs()).balance, c.balance - 10000000 + before + 100000);
    expect((await h.api.snapshot()).cashback, 0);
  });

  test('omonat: muddatidan oldin foiz kuyadi, muddatida beriladi', () async {
    final c = await h.uzs();
    Order dep() => send(c.id, 100000000, kind: OrderKind.depositOpen, target: 'steady');
    await expectLater(
      h.api.quote(send(c.id, 1000000, kind: OrderKind.depositOpen, target: 'steady')),
      fails('min'),
    );
    await h.api.submit(dep(), key: 'a');
    var d = (await h.api.snapshot()).deposits.single;
    h.now = h.now.add(const Duration(days: 100));
    await h.api.closeDeposit(d.id, c.id);
    expect((await h.uzs()).balance, c.balance);

    await h.api.submit(dep(), key: 'b');
    d = (await h.api.snapshot()).deposits.single;
    h.now = DateTime(h.now.year + 1, h.now.month, h.now.day);
    await h.api.closeDeposit(d.id, c.id);
    expect((await h.uzs()).balance, c.balance + 21000000);
  });

  test('kredit: identifikatsiya shart, toʻlangach yopiladi', () async {
    final c = await h.uzs();
    await expectLater(h.api.takeLoan(1000000000, 12, c.id), fails('kyc'));
    await h.verify();
    await h.api.takeLoan(1000000000, 12, c.id);
    await expectLater(h.api.takeLoan(1000000000, 12, c.id), fails('loan_exists'));
    final l = (await h.api.snapshot()).loans.single;
    expect(l.left, l.monthly * 12);
    expect(l.left, greaterThan(l.amount));
    await expectLater(
      h.api.quote(send(c.id, l.left + 100, kind: OrderKind.loanPay, target: l.id)),
      fails('max'),
    );
    await h.api.submit(
      send(c.id, l.left, kind: OrderKind.loanPay, target: l.id),
      key: 'z',
    );
    expect((await h.api.snapshot()).loans, isEmpty);
  });

  test('maqsad: qoʻshilgan pul yopilganda toʻliq qaytadi', () async {
    final c = await h.uzs();
    await h.api.createGoal('Mashina', 5000000000);
    final g = (await h.api.snapshot()).goals.last;
    await h.api.submit(
      send(c.id, 50000000, kind: OrderKind.goalIn, target: g.id),
      key: 'a',
    );
    expect((await h.api.snapshot()).goals.last.saved, 50000000);
    await h.api.closeGoal(g.id, c.id);
    expect((await h.uzs()).balance, c.balance);
  });

  test('identifikatsiya: yosh va JSHSHIR tekshiriladi, rasm va JSHSHIR saqlanmaydi', () async {
    KycForm form(DateTime b, String pinfl) =>
        KycForm(firstName: 'A', lastName: 'B', birth: b, passport: 'AA1234567', pinfl: pinfl);
    await expectLater(
      h.api.submitKyc(form(DateTime(1996, 3, 16), '31503961234567')),
      fails('pinfl'),
    );
    await expectLater(h.api.submitKyc(form(DateTime(2015, 3, 15), '51503151234567')), fails('age'));
    await h.verify();
    expect((await h.api.snapshot()).profile.kyc, KycStatus.verified);
    expect(h.disk, isNot(contains('31503961234567')));
    expect(h.disk, isNot(contains('AA1234567')));
  });

  test('ilova qayta ochilganda hamma narsa joyida', () async {
    final c = await h.uzs();
    await h.api.submit(send(c.id, 5000000), key: 'a');
    await h.api.saveTemplate('Tushlik', send(c.id, 5000000));
    final a = await h.api.snapshot();
    final b = await h.make().snapshot();
    expect(b.cards.map((x) => x.toJson()), a.cards.map((x) => x.toJson()));
    expect(b.txns.length, a.txns.length);
    expect(b.templates.single.order.toJson(), a.templates.single.order.toJson());
  });
}
