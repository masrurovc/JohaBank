import '../core/money.dart';

T _enum<T extends Enum>(List<T> values, Object? name) =>
    values.firstWhere((v) => v.name == name, orElse: () => values.first);

enum CardNetwork {
  uzcard('Uzcard'),
  humo('Humo'),
  visa('Visa'),
  mastercard('Mastercard');

  const CardNetwork(this.label);
  final String label;
}

enum CardDesign {
  tun('Tun'),
  oltin('Oltin'),
  zumrad('Zumrad'),
  anor('Anor'),
  marvarid('Marvarid');

  const CardDesign(this.label);
  final String label;
}

/// Toʻliq karta raqami bu yerda yoʻq: ilova faqat bosh 6 va oxirgi 4 raqamni saqlaydi.
class BankCard {
  const BankCard({
    required this.id,
    required this.title,
    required this.network,
    required this.first6,
    required this.last4,
    required this.expiry,
    required this.balance,
    required this.currency,
    required this.design,
    required this.issued,
    this.frozen = false,
    this.primary = false,
    this.dailyLimit = 0,
  });

  final String id;
  final String title;
  final CardNetwork network;
  final String first6;
  final String last4;
  final String expiry;
  final int balance;
  final Currency currency;
  final CardDesign design;

  /// `true`: ilova orqali chiqarilgan karta. `false`: boshqa bankning ulangan kartasi.
  final bool issued;
  final bool frozen;
  final bool primary;

  /// 0 = cheklov yoʻq.
  final int dailyLimit;

  String get masked => '•• $last4';
  String get maskedLong => '${first6.substring(0, 4)} ${first6.substring(4)}•• •••• $last4';

  BankCard copyWith({
    String? title,
    int? balance,
    CardDesign? design,
    bool? frozen,
    bool? primary,
    int? dailyLimit,
  }) => BankCard(
    id: id,
    title: title ?? this.title,
    network: network,
    first6: first6,
    last4: last4,
    expiry: expiry,
    balance: balance ?? this.balance,
    currency: currency,
    design: design ?? this.design,
    issued: issued,
    frozen: frozen ?? this.frozen,
    primary: primary ?? this.primary,
    dailyLimit: dailyLimit ?? this.dailyLimit,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'network': network.name,
    'first6': first6,
    'last4': last4,
    'expiry': expiry,
    'balance': balance,
    'currency': currency.name,
    'design': design.name,
    'issued': issued,
    'frozen': frozen,
    'primary': primary,
    'dailyLimit': dailyLimit,
  };

  factory BankCard.fromJson(Map<String, dynamic> j) => BankCard(
    id: j['id'] as String,
    title: j['title'] as String,
    network: _enum(CardNetwork.values, j['network']),
    first6: j['first6'] as String,
    last4: j['last4'] as String,
    expiry: j['expiry'] as String,
    balance: j['balance'] as int,
    currency: _enum(Currency.values, j['currency']),
    design: _enum(CardDesign.values, j['design']),
    issued: j['issued'] as bool,
    frozen: j['frozen'] as bool,
    primary: j['primary'] as bool,
    dailyLimit: j['dailyLimit'] as int,
  );
}

class CardSecrets {
  const CardSecrets(this.number, this.expiry, this.cvv);
  final String number;
  final String expiry;
  final String cvv;
}

enum Category {
  transfer('Oʻtkazmalar'),
  mobile('Mobil aloqa'),
  utility('Kommunal'),
  internet('Internet va TV'),
  transport('Transport'),
  food('Oziq-ovqat'),
  shopping('Xaridlar'),
  health('Sogʻliq'),
  education('Taʼlim'),
  government('Davlat toʻlovlari'),
  entertainment('Koʻngilochar'),
  savings('Jamgʻarma'),
  loan('Kredit'),
  income('Tushum'),
  exchange('Valyuta ayirboshlash');

  const Category(this.label);
  final String label;
}

enum TxnStatus { done, pending, failed }

class Txn {
  const Txn({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.currency,
    required this.category,
    required this.at,
    required this.cardId,
    this.fee = 0,
    this.status = TxnStatus.done,
    this.note = '',
    this.details = const {},
    this.repeat,
  });

  final String id;
  final String title;
  final String subtitle;

  /// Kirim musbat, chiqim manfiy. Komissiya alohida, `fee` da.
  final int amount;
  final Currency currency;
  final Category category;
  final DateTime at;
  final String cardId;
  final int fee;
  final TxnStatus status;
  final String note;
  final Map<String, String> details;

  /// Takrorlash uchun boshlangʻich buyurtma.
  final Order? repeat;

  bool get income => amount > 0;

  /// Oʻz hisoblari orasidagi harakat xarajat hisoblanmaydi.
  bool get spending =>
      amount < 0 &&
      category != Category.exchange &&
      category != Category.savings &&
      details['own'] != '1';

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'amount': amount,
    'currency': currency.name,
    'category': category.name,
    'at': at.toIso8601String(),
    'cardId': cardId,
    'fee': fee,
    'status': status.name,
    'note': note,
    'details': details,
    'repeat': repeat?.toJson(),
  };

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
    id: j['id'] as String,
    title: j['title'] as String,
    subtitle: j['subtitle'] as String,
    amount: j['amount'] as int,
    currency: _enum(Currency.values, j['currency']),
    category: _enum(Category.values, j['category']),
    at: DateTime.parse(j['at'] as String),
    cardId: j['cardId'] as String,
    fee: j['fee'] as int,
    status: _enum(TxnStatus.values, j['status']),
    note: j['note'] as String,
    details: Map<String, String>.from(j['details'] as Map),
    repeat: j['repeat'] == null
        ? null
        : Order.fromJson(Map<String, dynamic>.from(j['repeat'] as Map)),
  );
}

enum OrderKind { card, phone, own, service, exchange, goalIn, depositOpen, loanPay }

/// Har qanday pul harakati shu bitta buyurtma orqali oʻtadi: hisob-kitob (quote),
/// tasdiqlash (PIN/biometriya), yuborish (submit).
class Order {
  const Order({
    required this.kind,
    required this.fromCardId,
    required this.amount,
    required this.title,
    this.subtitle = '',
    this.targetId = '',
    this.account = '',
    this.note = '',
    this.category = Category.transfer,
    this.extra = const {},
  });

  final OrderKind kind;
  final String fromCardId;
  final int amount;

  /// Oluvchi yoki xizmat nomi.
  final String title;
  final String subtitle;

  /// Oʻz kartasi, xizmat, maqsad yoki kredit identifikatori; karta oʻtkazmasida
  /// oluvchi kartasining bir martalik tokeni (raqamning oʻzi emas).
  final String targetId;

  /// Xizmatdagi hisob raqami yoki telefon.
  final String account;
  final String note;
  final Category category;
  final Map<String, String> extra;

  Order copyWith({String? fromCardId, int? amount, String? note}) => Order(
    kind: kind,
    fromCardId: fromCardId ?? this.fromCardId,
    amount: amount ?? this.amount,
    title: title,
    subtitle: subtitle,
    targetId: targetId,
    account: account,
    note: note ?? this.note,
    category: category,
    extra: extra,
  );

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'fromCardId': fromCardId,
    'amount': amount,
    'title': title,
    'subtitle': subtitle,
    'targetId': targetId,
    'account': account,
    'note': note,
    'category': category.name,
    'extra': extra,
  };

  factory Order.fromJson(Map<String, dynamic> j) => Order(
    kind: _enum(OrderKind.values, j['kind']),
    fromCardId: j['fromCardId'] as String,
    amount: j['amount'] as int,
    title: j['title'] as String,
    subtitle: j['subtitle'] as String,
    targetId: j['targetId'] as String,
    account: j['account'] as String,
    note: j['note'] as String,
    category: _enum(Category.values, j['category']),
    extra: Map<String, String>.from(j['extra'] as Map),
  );
}

class Quote {
  const Quote({required this.fee, required this.total, this.receive, this.receiveCurrency});
  final int fee;
  final int total;

  /// Valyuta ayirboshlashda oluvchi hisobga tushadigan summa.
  final int? receive;
  final Currency? receiveCurrency;
}

class Recipient {
  const Recipient({required this.name, required this.token, required this.masked, this.network});
  final String name;
  final String token;
  final String masked;
  final CardNetwork? network;
}

class AccountInfo {
  const AccountInfo({required this.owner, required this.balance});
  final String owner;

  /// Manfiy: qarz. Musbat: oldindan toʻlangan.
  final int balance;
}

class Template {
  const Template({required this.id, required this.title, required this.order});
  final String id;
  final String title;
  final Order order;
  Map<String, Object?> toJson() => {'id': id, 'title': title, 'order': order.toJson()};
  factory Template.fromJson(Map<String, dynamic> j) => Template(
    id: j['id'] as String,
    title: j['title'] as String,
    order: Order.fromJson(Map<String, dynamic>.from(j['order'] as Map)),
  );
}

class Goal {
  const Goal({required this.id, required this.title, required this.target, required this.saved});
  final String id;
  final String title;
  final int target;
  final int saved;
  double get progress => target == 0 ? 0 : (saved / target).clamp(0, 1).toDouble();
  Goal copyWith({int? saved}) =>
      Goal(id: id, title: title, target: target, saved: saved ?? this.saved);
  Map<String, Object?> toJson() => {'id': id, 'title': title, 'target': target, 'saved': saved};
  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
    id: j['id'] as String,
    title: j['title'] as String,
    target: j['target'] as int,
    saved: j['saved'] as int,
  );
}

class DepositProduct {
  const DepositProduct(this.id, this.title, this.rate, this.months, this.min, this.early);
  final String id;
  final String title;

  /// Yillik foiz, bazis punktda (2200 = 22%).
  final int rate;
  final int months;
  final int min;

  /// Muddatidan oldin yopish mumkinmi.
  final bool early;
}

class Deposit {
  const Deposit({
    required this.id,
    required this.productId,
    required this.title,
    required this.amount,
    required this.rate,
    required this.months,
    required this.openedAt,
  });
  final String id;
  final String productId;
  final String title;
  final int amount;
  final int rate;
  final int months;
  final DateTime openedAt;

  DateTime get maturesAt => DateTime(openedAt.year, openedAt.month + months, openedAt.day);

  /// Oddiy foiz: summa × stavka × kun / 365. Muddat tugaganda ochilishda
  /// vaʼda qilingan foizning oʻzi beriladi.
  int interestAt(DateTime now) {
    if (!now.isBefore(maturesAt)) return interestFull;
    final days = now.difference(openedAt).inDays;
    final earned = amount * rate * days ~/ (10000 * 365);
    return earned > interestFull ? interestFull : earned;
  }

  int get interestFull => amount * rate * months ~/ (10000 * 12);

  Map<String, Object?> toJson() => {
    'id': id,
    'productId': productId,
    'title': title,
    'amount': amount,
    'rate': rate,
    'months': months,
    'openedAt': openedAt.toIso8601String(),
  };
  factory Deposit.fromJson(Map<String, dynamic> j) => Deposit(
    id: j['id'] as String,
    productId: j['productId'] as String,
    title: j['title'] as String,
    amount: j['amount'] as int,
    rate: j['rate'] as int,
    months: j['months'] as int,
    openedAt: DateTime.parse(j['openedAt'] as String),
  );
}

class Loan {
  const Loan({
    required this.id,
    required this.amount,
    required this.left,
    required this.monthly,
    required this.months,
    required this.rate,
    required this.openedAt,
  });
  final String id;
  final int amount;

  /// Qolgan qarz: asosiy summa va foiz birga.
  final int left;
  final int monthly;
  final int months;
  final int rate;
  final DateTime openedAt;
  Loan copyWith({int? left}) => Loan(
    id: id,
    amount: amount,
    left: left ?? this.left,
    monthly: monthly,
    months: months,
    rate: rate,
    openedAt: openedAt,
  );
  Map<String, Object?> toJson() => {
    'id': id,
    'amount': amount,
    'left': left,
    'monthly': monthly,
    'months': months,
    'rate': rate,
    'openedAt': openedAt.toIso8601String(),
  };
  factory Loan.fromJson(Map<String, dynamic> j) => Loan(
    id: j['id'] as String,
    amount: j['amount'] as int,
    left: j['left'] as int,
    monthly: j['monthly'] as int,
    months: j['months'] as int,
    rate: j['rate'] as int,
    openedAt: DateTime.parse(j['openedAt'] as String),
  );
}

enum KycStatus { none, pending, verified }

class Profile {
  const Profile({
    required this.phone,
    this.firstName = '',
    this.lastName = '',
    this.kyc = KycStatus.none,
    this.passport = '',
  });
  final String phone;
  final String firstName;
  final String lastName;
  final KycStatus kyc;

  /// Yashirilgan koʻrinishda: "AA •••••67".
  final String passport;

  String get fullName => '$firstName $lastName'.trim();

  Map<String, Object?> toJson() => {
    'phone': phone,
    'firstName': firstName,
    'lastName': lastName,
    'kyc': kyc.name,
    'passport': passport,
  };
  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    phone: j['phone'] as String,
    firstName: j['firstName'] as String,
    lastName: j['lastName'] as String,
    kyc: _enum(KycStatus.values, j['kyc']),
    passport: j['passport'] as String,
  );
}

class KycForm {
  const KycForm({
    required this.firstName,
    required this.lastName,
    required this.birth,
    required this.passport,
    required this.pinfl,
    this.documentPhoto,
    this.selfie,
  });
  final String firstName;
  final String lastName;
  final DateTime birth;
  final String passport;
  final String pinfl;
  final String? documentPhoto;
  final String? selfie;
}

class Notice {
  const Notice({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
    this.read = false,
  });
  final String id;
  final String title;
  final String body;
  final DateTime at;
  final bool read;
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'at': at.toIso8601String(),
    'read': read,
  };
  factory Notice.fromJson(Map<String, dynamic> j) => Notice(
    id: j['id'] as String,
    title: j['title'] as String,
    body: j['body'] as String,
    at: DateTime.parse(j['at'] as String),
    read: j['read'] as bool,
  );
}

class Rate {
  const Rate(this.currency, this.buy, this.sell);
  final Currency currency;

  /// 1 birlik uchun tiyinda. `buy`: bank sotib oladi, `sell`: bank sotadi.
  final int buy;
  final int sell;
}

class Limits {
  const Limits({required this.perOperation, required this.perMonth});
  final int perOperation;
  final int perMonth;
}

class Snapshot {
  const Snapshot({
    required this.profile,
    required this.cards,
    required this.txns,
    required this.templates,
    required this.goals,
    required this.deposits,
    required this.loans,
    required this.notices,
    required this.rates,
    required this.limits,
    required this.usedThisMonth,
    required this.cashback,
  });
  final Profile profile;
  final List<BankCard> cards;

  /// Yangisi birinchi.
  final List<Txn> txns;
  final List<Template> templates;
  final List<Goal> goals;
  final List<Deposit> deposits;
  final List<Loan> loans;
  final List<Notice> notices;
  final List<Rate> rates;
  final Limits limits;
  final int usedThisMonth;
  final int cashback;
}
