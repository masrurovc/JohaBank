import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../core/money.dart';
import '../core/validators.dart';
import 'api.dart';
import 'catalog.dart';
import 'models.dart';
import 'rules.dart';

/// Telefon ichida ishlaydigan sinov banki. Haqiqiy pul ham, tarmoq ham yoʻq,
/// lekin qoidalar haqiqiy: qoldiq, komissiya, limit, muzlatilgan karta, takror yuborish.
class DemoApi implements JohaApi {
  DemoApi({
    required this.read,
    required this.write,
    this.latency = const Duration(milliseconds: 450),
    this.kycDelay = const Duration(seconds: 4),
    DateTime Function()? clock,
  }) : now = clock ?? DateTime.now;

  final Future<String?> Function() read;
  final Future<void> Function(String?) write;
  final Duration latency;
  final Duration kycDelay;
  final DateTime Function() now;

  static const demoCode = '1111';
  static const transferFee = 50; // 0,5%
  static const unverified = Limits(perOperation: 3000000 * 100, perMonth: 15000000 * 100);
  static const verified = Limits(perOperation: 50000000 * 100, perMonth: 200000000 * 100);
  static const rates = [Rate(Currency.usd, 1192000, 1204000), Rate(Currency.eur, 1385000, 1412000)];

  final _tickets = <String, ({String kind, String a, String b})>{};
  final _done = <String, Txn>{};
  final _rnd = Random();
  _State? _s;

  Future<void> _wait() => latency == Duration.zero ? Future.value() : Future.delayed(latency);

  String _id() =>
      '${now().microsecondsSinceEpoch.toRadixString(36)}${_rnd.nextInt(1 << 20).toRadixString(36)}';

  Future<_State> _load() async {
    final cached = _s;
    if (cached != null) return cached;
    final raw = await read();
    if (raw == null) throw const ApiException('no_session', 'Qayta kiring');
    return _s = _State.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> _save() async => write(_s == null ? null : jsonEncode(_s!.toJson()));

  // --- Kirish

  @override
  Future<String> requestOtp(String phone) async {
    await _wait();
    if (!phoneValid(phone)) {
      throw const ApiException('phone', 'Telefon raqamini toʻliq kiriting');
    }
    final t = _id();
    _tickets[t] = (kind: 'login', a: digitsOf(phone), b: '');
    return t;
  }

  @override
  Future<void> signIn(String ticket, String code) async {
    await _wait();
    final t = _tickets[ticket];
    if (t == null || t.kind != 'login') {
      throw const ApiException('ticket', 'Kod eskirgan. Yangisini soʻrang');
    }
    if (code != demoCode) throw const ApiException('code', 'Kod notoʻgʻri');
    _tickets.remove(ticket);
    _s = _seed(t.a);
    await _save();
  }

  @override
  Future<bool> hasSession() async => _s != null || await read() != null;

  @override
  Future<void> signOut() async {
    _s = null;
    _done.clear();
    await write(null);
  }

  @override
  Future<Snapshot> snapshot() async {
    final s = await _load();
    if (s.profile.kyc == KycStatus.pending &&
        s.kycAt != null &&
        now().difference(s.kycAt!) >= kycDelay) {
      s.profile = Profile(
        phone: s.profile.phone,
        firstName: s.profile.firstName,
        lastName: s.profile.lastName,
        passport: s.profile.passport,
        kyc: KycStatus.verified,
      );
      _notice(s, 'Identifikatsiya tasdiqlandi', 'Limitlaringiz oshirildi.');
      await _save();
    }
    return Snapshot(
      profile: s.profile,
      cards: List.unmodifiable(s.cards),
      txns: List.unmodifiable(s.txns),
      templates: List.unmodifiable(s.templates),
      goals: List.unmodifiable(s.goals),
      deposits: List.unmodifiable(s.deposits),
      loans: List.unmodifiable(s.loans),
      notices: List.unmodifiable(s.notices),
      rates: rates,
      limits: _limits(s),
      usedThisMonth: _used(s),
      cashback: s.cashback,
    );
  }

  Limits _limits(_State s) => s.profile.kyc == KycStatus.verified ? verified : unverified;

  /// Limitga faqat chetga chiqqan pul kiradi, soʻmda.
  int _used(_State s) {
    final n = now();
    return s.txns
        .where((t) => t.spending && t.at.year == n.year && t.at.month == n.month)
        .where((t) => t.details['seed'] != '1')
        .fold(0, (a, t) => a + _toUzs(-t.amount, t.currency));
  }

  int _toUzs(int minor, Currency c) {
    if (c == Currency.uzs) return minor;
    return minor * rates.firstWhere((r) => r.currency == c).buy ~/ 100;
  }

  // --- Kartalar

  @override
  Future<String> beginLinkCard(String number, String expiry) async {
    await _wait();
    final d = digitsOf(number);
    final s = await _load();
    if (!luhnValid(d) || networkOf(d) == null) {
      throw const ApiException('card', 'Karta raqami notoʻgʻri. Raqamlarni tekshiring');
    }
    if (!expiryValid(expiry, now())) {
      throw const ApiException('expiry', 'Karta muddati notoʻgʻri yoki oʻtgan');
    }
    if (s.cards.any((c) => c.first6 == d.substring(0, 6) && c.last4 == d.substring(12))) {
      throw const ApiException('duplicate', 'Bu karta allaqachon qoʻshilgan');
    }
    final t = _id();
    _tickets[t] = (kind: 'link', a: d, b: expiry);
    return t;
  }

  @override
  Future<BankCard> confirmLinkCard(String ticket, String code, CardDesign design) async {
    await _wait();
    final s = await _load();
    final t = _tickets[ticket];
    if (t == null || t.kind != 'link') {
      throw const ApiException('ticket', 'Kod eskirgan. Yangisini soʻrang');
    }
    if (code != demoCode) throw const ApiException('code', 'Kod notoʻgʻri');
    _tickets.remove(ticket);
    final net = networkOf(t.a)!;
    final foreign = net == CardNetwork.visa || net == CardNetwork.mastercard;
    final card = BankCard(
      id: _id(),
      title: net.label,
      network: net,
      first6: t.a.substring(0, 6),
      last4: t.a.substring(12),
      expiry: t.b,
      balance: foreign ? 24000 : (800 + int.parse(t.a.substring(12)) % 4000) * 100000,
      currency: foreign ? Currency.usd : Currency.uzs,
      design: design,
      issued: false,
      primary: s.cards.isEmpty,
    );
    s.cards.add(card);
    _notice(s, 'Karta qoʻshildi', '${net.label} ${card.masked}');
    await _save();
    return card;
  }

  @override
  Future<BankCard> issueCard(CardNetwork network, CardDesign design) async {
    await _wait();
    final s = await _load();
    if (s.cards.where((c) => c.issued).length >= 5) {
      throw const ApiException('too_many', 'Bir kishiga 5 tagacha karta ochiladi');
    }
    final foreign = network == CardNetwork.visa || network == CardNetwork.mastercard;
    if (foreign && s.profile.kyc != KycStatus.verified) {
      throw const ApiException('kyc', 'Valyuta kartasi uchun avval identifikatsiyadan oʻting');
    }
    final card = _newCard(
      network,
      design,
      foreign ? Currency.usd : Currency.uzs,
      0,
      primary: s.cards.isEmpty,
    );
    s.cards.add(card);
    _notice(s, 'Yangi karta tayyor', '${network.label} ${card.masked}');
    await _save();
    return card;
  }

  BankCard _newCard(
    CardNetwork net,
    CardDesign design,
    Currency cur,
    int balance, {
    bool primary = false,
  }) {
    final bin = switch (net) {
      CardNetwork.uzcard => '860000',
      CardNetwork.humo => '986000',
      CardNetwork.visa => '400000',
      CardNetwork.mastercard => '510000',
    };
    final last = (1000 + _rnd.nextInt(9000)).toString();
    final y = (now().year + 5) % 100;
    return BankCard(
      id: _id(),
      title: 'Joha Card',
      network: net,
      first6: bin,
      last4: last,
      expiry: '${now().month.toString().padLeft(2, '0')}/${y.toString().padLeft(2, '0')}',
      balance: balance,
      currency: cur,
      design: design,
      issued: true,
      primary: primary,
    );
  }

  @override
  Future<CardSecrets> cardSecrets(String cardId) async {
    await _wait();
    final c = _card(await _load(), cardId);
    if (!c.issued) {
      throw const ApiException('foreign_card', 'Rekvizitlar kartani chiqargan bankda koʻrinadi');
    }
    // Sinov raqami: oʻrtasidagi olti raqam karta identifikatoridan, oxiri Luhn boʻyicha.
    final h = c.id.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0x3fffffff);
    for (var i = 0; i < 100; i++) {
      final mid = ((h + i) % 1000000).toString().padLeft(6, '0');
      final n = '${c.first6}$mid${c.last4}';
      if (luhnValid(n)) {
        return CardSecrets(n, c.expiry, (100 + h % 900).toString());
      }
    }
    throw StateError('unreachable: 10 ketma-ket raqamdan biri Luhn shartini qanoatlantiradi');
  }

  BankCard _card(_State s, String id) => s.cards.firstWhere(
    (c) => c.id == id,
    orElse: () => throw const ApiException('card_missing', 'Karta topilmadi'),
  );

  void _put(_State s, BankCard c) {
    final i = s.cards.indexWhere((x) => x.id == c.id);
    s.cards[i] = c;
  }

  @override
  Future<void> updateCard(BankCard card) async {
    await _wait();
    final s = await _load();
    final old = _card(s, card.id);
    if (card.primary && !old.primary) {
      s.cards = [for (final c in s.cards) c.copyWith(primary: c.id == card.id)];
    }
    // Qoldiqni mijoz tomoni oʻzgartira olmaydi.
    _put(s, card.copyWith(balance: old.balance, primary: old.primary || card.primary));
    await _save();
  }

  @override
  Future<void> removeCard(String cardId) async {
    await _wait();
    final s = await _load();
    final c = _card(s, cardId);
    if (c.issued && c.balance > 0) {
      throw const ApiException('not_empty', 'Avval kartadagi pulni boshqa kartaga oʻtkazing');
    }
    s.cards.removeWhere((x) => x.id == cardId);
    if (c.primary && s.cards.isNotEmpty) {
      s.cards[0] = s.cards[0].copyWith(primary: true);
    }
    await _save();
  }

  // --- Oluvchini topish

  static const _names = [
    'Dilnoza K.',
    'Jasur T.',
    'Malika R.',
    'Sardor A.',
    'Nigora S.',
    'Bekzod Y.',
    'Shahnoza M.',
    'Otabek N.',
    'Kamola X.',
    'Aziz F.',
  ];

  @override
  Future<Recipient> findByCard(String number) async {
    await _wait();
    final d = digitsOf(number);
    if (!luhnValid(d) || networkOf(d) == null) {
      throw const ApiException('card', 'Karta raqami notoʻgʻri. Raqamlarni tekshiring');
    }
    return Recipient(
      name: _names[int.parse(d.substring(12)) % _names.length],
      token: 'tok_${d.hashCode.toRadixString(36)}',
      masked: '${d.substring(0, 4)} •••• ${d.substring(12)}',
      network: networkOf(d),
    );
  }

  @override
  Future<Recipient> findByPhone(String phone) async {
    await _wait();
    final d = digitsOf(phone);
    if (d.length != 9) throw const ApiException('phone', 'Telefon raqamini toʻliq kiriting');
    final s = await _load();
    if (d == s.profile.phone) {
      throw const ApiException('self', 'Bu sizning raqamingiz. Boshqa raqam kiriting');
    }
    return Recipient(
      name: _names[int.parse(d.substring(5)) % _names.length],
      token: 'ph_$d',
      masked: '+998 ${GroupFormatter.apply(d, const [2, 3, 2, 2])}',
    );
  }

  @override
  Future<AccountInfo> lookupAccount(String serviceId, String account) async {
    await _wait();
    final h = account.codeUnits.fold(17, (a, b) => (a * 31 + b) & 0xffffff);
    if (account.replaceAll('0', '').isEmpty) {
      throw const ApiException('account', 'Bunday hisob topilmadi. Raqamni tekshiring');
    }
    final debt = (h % 420 + 18) * 100000;
    final paid = h % 5 == 0;
    return AccountInfo(owner: _names[h % _names.length], balance: paid ? debt ~/ 4 : -debt);
  }

  // --- Pul harakati

  @override
  Future<Quote> quote(Order o) async => _quote(await _load(), o);

  Quote _quote(_State s, Order o) {
    final from = _card(s, o.fromCardId);
    if (o.amount <= 0) throw const ApiException('amount', 'Summani kiriting');
    if (from.frozen) {
      throw const ApiException('frozen', 'Karta muzlatilgan. Avval uni faollashtiring');
    }
    final min = from.currency == Currency.uzs ? 1000 * 100 : 100;
    if (o.amount < min) {
      throw ApiException('min', 'Eng kam summa {min}', {'min': money(min, from.currency)});
    }

    var fee = 0;
    int? receive;
    Currency? receiveCurrency;
    switch (o.kind) {
      case OrderKind.card || OrderKind.phone:
        if (from.currency != Currency.uzs) {
          throw const ApiException(
            'currency',
            'Valyuta kartasidan faqat oʻz kartangizga oʻtkaziladi',
          );
        }
        fee = o.kind == OrderKind.phone ? 0 : feeOf(o.amount, transferFee);
      case OrderKind.own || OrderKind.exchange:
        final to = _card(s, o.targetId);
        if (to.id == from.id) {
          throw const ApiException('same', 'Boshqa kartani tanlang');
        }
        if (to.frozen) {
          throw const ApiException('frozen_to', 'Oluvchi karta muzlatilgan');
        }
        receiveCurrency = to.currency;
        receive = convert(rates, o.amount, from.currency, to.currency);
        if (receive <= 0) throw const ApiException('amount', 'Summa juda kichik');
      case OrderKind.service || OrderKind.goalIn || OrderKind.depositOpen || OrderKind.loanPay:
        if (from.currency != Currency.uzs) {
          throw const ApiException('uzs_only', 'Bu amal uchun soʻm kartasini tanlang');
        }
        if (o.kind == OrderKind.depositOpen) {
          final p = depositProducts.firstWhere((p) => p.id == o.targetId);
          if (o.amount < p.min) {
            throw ApiException('min', 'Eng kam summa {min}', {'min': money(p.min, Currency.uzs)});
          }
        }
        if (o.kind == OrderKind.loanPay) {
          final loan = s.loans.firstWhere((l) => l.id == o.targetId);
          if (o.amount > loan.left) {
            throw ApiException('max', 'Qolgan qarz {max}', {'max': money(loan.left, Currency.uzs)});
          }
        }
    }

    final total = o.amount + fee;
    if (total > from.balance) {
      throw ApiException('funds', 'Mablagʻ yetarli emas. Kartada {b}', {
        'b': money(from.balance, from.currency),
      });
    }

    final outside =
        o.kind == OrderKind.card || o.kind == OrderKind.phone || o.kind == OrderKind.service;
    if (outside) {
      final limits = _limits(s);
      if (o.amount > limits.perOperation) {
        throw ApiException('limit_op', 'Bir amal uchun limit {l}', {
          'l': money(limits.perOperation, Currency.uzs),
        });
      }
      if (_used(s) + o.amount > limits.perMonth) {
        throw ApiException('limit_month', 'Oylik limit {l}', {
          'l': money(limits.perMonth, Currency.uzs),
        });
      }
      if (from.dailyLimit > 0) {
        final n = now();
        final today = s.txns
            .where(
              (t) =>
                  t.cardId == from.id &&
                  t.spending &&
                  t.details['seed'] != '1' &&
                  t.at.year == n.year &&
                  t.at.month == n.month &&
                  t.at.day == n.day,
            )
            .fold(0, (a, t) => a - t.amount);
        if (today + o.amount > from.dailyLimit) {
          throw ApiException('limit_card', 'Kartaning kunlik limiti {l}', {
            'l': money(from.dailyLimit, from.currency),
          });
        }
      }
    }
    return Quote(fee: fee, total: total, receive: receive, receiveCurrency: receiveCurrency);
  }

  @override
  Future<Txn> submit(Order o, {required String key}) async {
    await _wait();
    final again = _done[key];
    if (again != null) return again;
    final s = await _load();
    final q = _quote(s, o);
    final from = _card(s, o.fromCardId);
    final at = now();

    _put(s, from.copyWith(balance: from.balance - q.total));

    final own = o.kind == OrderKind.own || o.kind == OrderKind.exchange;
    final txn = Txn(
      id: _id(),
      title: o.title,
      subtitle: o.subtitle,
      amount: -o.amount,
      currency: from.currency,
      category: switch (o.kind) {
        OrderKind.exchange => Category.exchange,
        OrderKind.own => from.currency == q.receiveCurrency ? Category.transfer : Category.exchange,
        OrderKind.goalIn || OrderKind.depositOpen => Category.savings,
        OrderKind.loanPay => Category.loan,
        _ => o.category,
      },
      at: at,
      cardId: from.id,
      fee: q.fee,
      note: o.note,
      details: {
        if (own) 'own': '1',
        if (o.account.isNotEmpty) 'account': o.account,
        if (q.receive != null) 'receive': money(q.receive!, q.receiveCurrency!),
        'ref': (100000000 + _rnd.nextInt(899999999)).toString(),
      },
      repeat: o.kind == OrderKind.depositOpen || o.kind == OrderKind.loanPay ? null : o,
    );
    s.txns.insert(0, txn);

    switch (o.kind) {
      case OrderKind.own || OrderKind.exchange:
        final to = _card(s, o.targetId);
        _put(s, to.copyWith(balance: to.balance + q.receive!));
        s.txns.insert(
          0,
          Txn(
            id: _id(),
            title: from.title,
            subtitle: from.masked,
            amount: q.receive!,
            currency: to.currency,
            category: txn.category,
            at: at,
            cardId: to.id,
            details: const {'own': '1'},
          ),
        );
      case OrderKind.goalIn:
        final i = s.goals.indexWhere((g) => g.id == o.targetId);
        s.goals[i] = s.goals[i].copyWith(saved: s.goals[i].saved + o.amount);
      case OrderKind.depositOpen:
        final p = depositProducts.firstWhere((p) => p.id == o.targetId);
        s.deposits.add(
          Deposit(
            id: _id(),
            productId: p.id,
            title: p.title,
            amount: o.amount,
            rate: p.rate,
            months: p.months,
            openedAt: at,
          ),
        );
      case OrderKind.loanPay:
        final i = s.loans.indexWhere((l) => l.id == o.targetId);
        final left = s.loans[i].left - o.amount;
        if (left <= 0) {
          s.loans.removeAt(i);
          _notice(s, 'Kredit yopildi', 'Qarzingiz qolmadi.');
        } else {
          s.loans[i] = s.loans[i].copyWith(left: left);
        }
      case OrderKind.service:
        s.cashback += o.amount ~/ 100;
      case OrderKind.card || OrderKind.phone:
        break;
    }
    if (!own) {
      _notice(s, o.title, money(-o.amount, from.currency));
    }
    _done[key] = txn;
    await _save();
    return txn;
  }

  void _credit(_State s, String cardId, int amount, String title, Category category) {
    final c = _card(s, cardId);
    if (c.currency != Currency.uzs) {
      throw const ApiException('uzs_only', 'Bu amal uchun soʻm kartasini tanlang');
    }
    _put(s, c.copyWith(balance: c.balance + amount));
    s.txns.insert(
      0,
      Txn(
        id: _id(),
        title: title,
        subtitle: c.masked,
        amount: amount,
        currency: c.currency,
        category: category,
        at: now(),
        cardId: c.id,
      ),
    );
    _notice(s, title, money(amount, c.currency, sign: true));
  }

  // --- Andozalar, maqsadlar, omonat, kredit

  @override
  Future<void> saveTemplate(String title, Order order) async {
    final s = await _load();
    s.templates.insert(0, Template(id: _id(), title: title, order: order));
    await _save();
  }

  @override
  Future<void> removeTemplate(String id) async {
    final s = await _load();
    s.templates.removeWhere((t) => t.id == id);
    await _save();
  }

  @override
  Future<void> createGoal(String title, int target) async {
    await _wait();
    final s = await _load();
    s.goals.add(Goal(id: _id(), title: title, target: target, saved: 0));
    await _save();
  }

  @override
  Future<void> closeGoal(String id, String toCardId) async {
    await _wait();
    final s = await _load();
    final g = s.goals.firstWhere((g) => g.id == id);
    if (g.saved > 0) _credit(s, toCardId, g.saved, g.title, Category.savings);
    s.goals.removeWhere((x) => x.id == id);
    await _save();
  }

  @override
  Future<void> closeDeposit(String id, String toCardId) async {
    await _wait();
    final s = await _load();
    final d = s.deposits.firstWhere((d) => d.id == id);
    final matured = !now().isBefore(d.maturesAt);
    final early = depositProducts.firstWhere((p) => p.id == d.productId).early;
    // Muddatidan oldin: "Erkin" omonatda foiz saqlanadi, qolganlarida faqat asosiy summa qaytadi.
    final interest = matured || early ? d.interestAt(now()) : 0;
    _credit(s, toCardId, d.amount + interest, 'Omonat qaytarildi', Category.savings);
    s.deposits.removeWhere((x) => x.id == id);
    await _save();
  }

  @override
  Future<void> takeLoan(int amount, int months, String toCardId) async {
    await _wait();
    final s = await _load();
    if (s.profile.kyc != KycStatus.verified) {
      throw const ApiException('kyc', 'Kredit uchun avval identifikatsiyadan oʻting');
    }
    if (s.loans.isNotEmpty) {
      throw const ApiException('loan_exists', 'Avval amaldagi kreditni yoping');
    }
    final monthly = annuity(amount, months, loanRate);
    s.loans.add(
      Loan(
        id: _id(),
        amount: amount,
        left: monthly * months,
        monthly: monthly,
        months: months,
        rate: loanRate,
        openedAt: now(),
      ),
    );
    _credit(s, toCardId, amount, 'Kredit mablagʻi', Category.loan);
    await _save();
  }

  @override
  Future<void> withdrawCashback(String toCardId) async {
    await _wait();
    final s = await _load();
    if (s.cashback <= 0) throw const ApiException('empty', 'Keshbek hali yigʻilmagan');
    _credit(s, toCardId, s.cashback, 'Keshbek', Category.income);
    s.cashback = 0;
    await _save();
  }

  // --- Profil

  @override
  Future<void> submitKyc(KycForm f) async {
    await _wait();
    final s = await _load();
    if (!passportValid(f.passport)) {
      throw const ApiException('passport', 'Pasport seriyasi va raqamini tekshiring');
    }
    if (!pinflValid(f.pinfl, birth: f.birth)) {
      throw const ApiException('pinfl', 'JSHSHIR tugʻilgan sanaga mos emas');
    }
    final n = now();
    if (DateTime(f.birth.year + 16, f.birth.month, f.birth.day).isAfter(n)) {
      throw const ApiException('age', 'Xizmat 16 yoshdan boshlab ochiladi');
    }
    final p = f.passport.replaceAll(' ', '').toUpperCase();
    // Hujjat rasmi va JSHSHIR saqlanmaydi.
    s.profile = Profile(
      phone: s.profile.phone,
      firstName: f.firstName.trim(),
      lastName: f.lastName.trim(),
      kyc: KycStatus.pending,
      passport: '${p.substring(0, 2)} •••••${p.substring(7)}',
    );
    s.kycAt = n;
    await _save();
  }

  @override
  Future<void> markNoticesRead() async {
    final s = await _load();
    s.notices = [
      for (final n in s.notices)
        Notice(id: n.id, title: n.title, body: n.body, at: n.at, read: true),
    ];
    await _save();
  }

  void _notice(_State s, String title, String body) {
    s.notices.insert(0, Notice(id: _id(), title: title, body: body, at: now()));
    if (s.notices.length > 60) s.notices.removeLast();
  }

  // --- Boshlangʻich sinov maʼlumotlari

  _State _seed(String phone) {
    final n = now();
    final rnd = Random(7);
    final main = _newCard(
      CardNetwork.humo,
      CardDesign.tun,
      Currency.uzs,
      1248050000,
      primary: true,
    );
    final usd = _newCard(CardNetwork.visa, CardDesign.anor, Currency.usd, 32450);
    const shops = [
      ('Korzinka', Category.food, 85, 420),
      ('Makro', Category.food, 60, 350),
      ('Oqtepa Lavash', Category.food, 35, 120),
      ('Yandex Go', Category.transport, 12, 48),
      ('Metro', Category.transport, 3, 6),
      ('Uzum Market', Category.shopping, 90, 780),
      ('Dorixona', Category.health, 25, 180),
      ('Kinoteatr', Category.entertainment, 45, 140),
      ('Beeline', Category.mobile, 30, 60),
      ('Elektr energiyasi', Category.utility, 90, 260),
      ('Uzonline', Category.internet, 120, 160),
    ];
    final txns = <Txn>[];
    for (var m = 0; m < 6; m++) {
      final month = DateTime(n.year, n.month - m);
      final days = m == 0 ? n.day : DateTime(month.year, month.month + 1, 0).day;
      if (days >= 5) {
        txns.add(
          Txn(
            id: _id(),
            title: 'Ish haqi',
            subtitle: main.masked,
            amount: (8200 + rnd.nextInt(900)) * 100000,
            currency: Currency.uzs,
            category: Category.income,
            at: DateTime(month.year, month.month, 5, 10, 12),
            cardId: main.id,
            details: const {'seed': '1'},
          ),
        );
      }
      final count = m == 0 ? (days * 0.7).ceil().clamp(2, 18) : 16;
      for (var i = 0; i < count; i++) {
        final (title, cat, lo, hi) = shops[rnd.nextInt(shops.length)];
        var at = DateTime(
          month.year,
          month.month,
          1 + rnd.nextInt(days),
          8 + rnd.nextInt(13),
          rnd.nextInt(60),
        );
        if (at.isAfter(n)) at = n.subtract(Duration(minutes: 20 + rnd.nextInt(600)));
        txns.add(
          Txn(
            id: _id(),
            title: title,
            subtitle: cat.label,
            amount: -(lo + rnd.nextInt(hi - lo)) * 100000,
            currency: Currency.uzs,
            category: cat,
            at: at,
            cardId: main.id,
            details: const {'seed': '1'},
          ),
        );
      }
    }
    txns.sort((a, b) => b.at.compareTo(a.at));
    final s = _State(
      profile: Profile(phone: phone),
      cards: [main, usd],
      txns: txns,
      goals: [Goal(id: _id(), title: 'Taʼtil uchun', target: 1500000000, saved: 420000000)],
      cashback: 3640000,
    );
    _notice(
      s,
      'Xush kelibsiz',
      'Bu sinov rejimi: pul haqiqiy emas, hamma amalni bemalol sinab koʻring.',
    );
    return s;
  }
}

class _State {
  _State({
    required this.profile,
    required this.cards,
    required this.txns,
    List<Template>? templates,
    List<Goal>? goals,
    List<Deposit>? deposits,
    List<Loan>? loans,
    List<Notice>? notices,
    this.cashback = 0,
    this.kycAt,
  }) : templates = templates ?? [],
       goals = goals ?? [],
       deposits = deposits ?? [],
       loans = loans ?? [],
       notices = notices ?? [];

  Profile profile;
  List<BankCard> cards;
  List<Txn> txns;
  List<Template> templates;
  List<Goal> goals;
  List<Deposit> deposits;
  List<Loan> loans;
  List<Notice> notices;
  int cashback;
  DateTime? kycAt;

  Map<String, Object?> toJson() => {
    'profile': profile.toJson(),
    'cards': [for (final x in cards) x.toJson()],
    'txns': [for (final x in txns) x.toJson()],
    'templates': [for (final x in templates) x.toJson()],
    'goals': [for (final x in goals) x.toJson()],
    'deposits': [for (final x in deposits) x.toJson()],
    'loans': [for (final x in loans) x.toJson()],
    'notices': [for (final x in notices) x.toJson()],
    'cashback': cashback,
    'kycAt': kycAt?.toIso8601String(),
  };

  factory _State.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) => [
      for (final x in j[key] as List) f(Map<String, dynamic>.from(x as Map)),
    ];
    return _State(
      profile: Profile.fromJson(Map<String, dynamic>.from(j['profile'] as Map)),
      cards: list('cards', BankCard.fromJson),
      txns: list('txns', Txn.fromJson),
      templates: list('templates', Template.fromJson),
      goals: list('goals', Goal.fromJson),
      deposits: list('deposits', Deposit.fromJson),
      loans: list('loans', Loan.fromJson),
      notices: list('notices', Notice.fromJson),
      cashback: j['cashback'] as int,
      kycAt: j['kycAt'] == null ? null : DateTime.parse(j['kycAt'] as String),
    );
  }
}
