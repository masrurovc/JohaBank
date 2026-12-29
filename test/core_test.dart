import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:joha/core/l10n_ru.dart';
import 'package:joha/core/money.dart';
import 'package:joha/core/qr.dart';
import 'package:joha/core/security.dart';
import 'package:joha/core/validators.dart';
import 'package:joha/data/rules.dart';

void main() {
  group('pul', () {
    test('formatlash', () {
      expect(money(1248050000, Currency.uzs), '12\u00A0480\u00A0500\u00A0soʻm');
      expect(money(-32450, Currency.usd), '−324,50\u00A0\$');
      expect(money(150, Currency.uzs, unit: false), '1,50');
      expect(money(500, Currency.uzs, sign: true, unit: false), '+5');
    });
    test('oʻqish formatlashning teskarisi', () {
      for (final v in [0, 1, 99, 100, 123456, 98765432100]) {
        expect(parseMoney(money(v, Currency.usd)), v);
      }
      expect(parseMoney('abc'), 0);
      expect(parseMoney('1.5'), 150);
    });
    test('komissiya yuqoriga yaxlitlanadi', () {
      expect(feeOf(10000, 50), 50);
      expect(feeOf(10001, 50), 51);
    });
    test('annuitet butun soʻm va qarzni qoplaydi', () {
      final m = annuity(1000000000, 12, 2800);
      expect(m % 100, 0);
      expect(m, closeTo(96505990, 200));
    });
    test('summa maydoni', () {
      TextEditingValue type(String s, {bool cents = false}) =>
          AmountFormatter(allowCents: cents)
              .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: s));
      expect(type('1250000').text, '1\u00A0250\u00A0000');
      expect(type('007').text, '7');
      expect(type('12.345', cents: true).text, '12,34');
      expect(type('12.345').text, '12');
    });
  });

  group('tekshiruvlar', () {
    test('Luhn', () {
      expect(luhnValid('4111 1111 1111 1111'), isTrue);
      expect(luhnValid('4111 1111 1111 1112'), isFalse);
      expect(luhnValid('4111'), isFalse);
    });
    test('karta oyning oxirigacha amal qiladi', () {
      expect(expiryValid('12/26', DateTime(2026, 12, 31)), isTrue);
      expect(expiryValid('12/26', DateTime(2027, 1, 1)), isFalse);
      expect(expiryValid('13/28', DateTime(2026)), isFalse);
    });
    test('oson kodlar', () {
      for (final p in ['0000', '1234', '4321', '9999']) {
        expect(pinWeak(p), isTrue, reason: p);
      }
      expect(pinWeak('2580'), isFalse);
    });
  });

  test('QR: faqat oʻz kodimiz oʻqiladi', () {
    final r = PayRequest.decode(const PayRequest(phone: '901234567', amount: 5000000).encode())!;
    expect(r.phone, '901234567');
    expect(r.amount, 5000000);
    for (final bad in [
      'https://example.com',
      'joha://pay?to=12',
      'joha://x?to=901234567',
      '',
      '::',
    ]) {
      expect(PayRequest.decode(bad), isNull, reason: bad);
    }
    expect(PayRequest.decode('joha://pay?to=901234567&amount=-5')!.amount, isNull);
  });

  group('kirish kodi', () {
    late MemoryVault vault;
    late DateTime now;
    late PinGuard g;
    setUp(() async {
      vault = MemoryVault();
      now = DateTime(2026, 1, 1);
      g = PinGuard(vault, clock: () => now);
      await g.set('2580');
    });

    test('PBKDF2 maʼlum namunaga mos', () {
      // RFC 7914, 11-boʻlim: P="passwd", S="salt", c=1.
      final h = pbkdf2(utf8.encode('passwd'), utf8.encode('salt'), 1);
      expect(
        h.map((b) => b.toRadixString(16).padLeft(2, '0')).join(),
        '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc',
      );
    });

    test('kod ochiq saqlanmaydi', () {
      expect(vault.data.values.join(), isNot(contains('2580')));
    });

    test('toʻrtinchi xatoda bloklanadi, vaqt oʻtgach ochiladi', () async {
      for (var i = 0; i < 3; i++) {
        expect((await g.verify('0001')).outcome, PinOutcome.wrong);
      }
      expect((await g.verify('0001')).outcome, PinOutcome.blocked);
      expect((await g.verify('2580')).outcome, PinOutcome.blocked);
      now = now.add(const Duration(seconds: 31));
      expect((await g.verify('2580')).outcome, PinOutcome.ok);
      expect((await g.verify('0001')).left, 3);
    });

    test('sakkizinchi xatoda tozalash talab qilinadi', () async {
      var last = PinOutcome.ok;
      for (var i = 0; i < 8; i++) {
        last = (await g.verify('0001')).outcome;
        now = now.add(const Duration(hours: 1));
      }
      expect(last, PinOutcome.wiped);
    });
  });

  test('har bir .tr matnning ruscha tarjimasi bor', () {
    const names = {'Joha Card', '{n} kun'};
    final missing = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      for (final m in RegExp(r"'((?:[^'\\]|\\.)*)'\s*\.trp?\b").allMatches(src)) {
        final k = m.group(1)!.replaceAll(r'\n', '\n');
        if (!ru.containsKey(k) && !names.contains(k)) missing.add(k);
      }
      for (final m in RegExp(r"ApiException\(\s*'[^']*',\s*'([^']*)'").allMatches(src)) {
        if (!ru.containsKey(m.group(1))) missing.add(m.group(1)!);
      }
    }
    expect(missing, isEmpty);
  });

  test('tarjimada oʻrin belgilari saqlangan', () {
    Set<String> marks(String s) => RegExp(r'\{\w+\}').allMatches(s).map((m) => m.group(0)!).toSet();
    ru.forEach((k, v) => expect(marks(v), marks(k), reason: k));
  });
}
