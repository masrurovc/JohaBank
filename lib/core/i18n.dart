import 'package:flutter/foundation.dart';

import 'l10n_ru.dart';

enum AppLang {
  uz('Oʻzbekcha'),
  ru('Русский');

  const AppLang(this.label);
  final String label;
}

/// Manba tili oʻzbekcha: kalit oʻzi matn. Tarjima topilmasa oʻzbekchasi chiqadi.
/// test/l10n_test.dart har bir `.tr` matnning ruscha tarjimasi borligini tekshiradi.
final langNotifier = ValueNotifier<AppLang>(AppLang.uz);

extension Tr on String {
  String get tr => switch (langNotifier.value) {
    AppLang.uz => this,
    AppLang.ru => ru[this] ?? this,
  };

  /// `'{n} kun'.trp({'n': 5})`
  String trp(Map<String, Object> params) {
    var s = tr;
    params.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    return s;
  }
}
