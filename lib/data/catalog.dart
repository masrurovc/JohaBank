import 'models.dart';

enum ServiceGroup {
  mobile('Mobil aloqa', Category.mobile),
  utility('Kommunal', Category.utility),
  internet('Internet va TV', Category.internet),
  transport('Transport', Category.transport),
  government('Davlat toʻlovlari', Category.government),
  education('Taʼlim', Category.education),
  games('Oʻyinlar', Category.entertainment),
  loans('Kredit soʻndirish', Category.loan),
  charity('Xayriya', Category.shopping);

  const ServiceGroup(this.label, this.category);
  final String label;
  final Category category;
}

class Service {
  const Service(
    this.id,
    this.name,
    this.group,
    this.fieldLabel, {
    this.hint = '',
    this.length = 0,
    this.minLength = 5,
    this.phone = false,
    this.lookup = false,
    this.prefixes = const [],
    this.presets = const [10000, 25000, 50000, 100000],
    this.min = 1000,
  });

  final String id;
  final String name;
  final ServiceGroup group;
  final String fieldLabel;
  final String hint;

  /// 0 boʻlsa uzunlik erkin, `minLength` dan kam emas.
  final int length;
  final int minLength;
  final bool phone;

  /// Hisob egasi va qarzni oldindan koʻrsatadi.
  final bool lookup;

  /// Mobil operator kodlari: raqam terilganda operator oʻzi topiladi.
  final List<String> prefixes;

  /// Soʻmda.
  final List<int> presets;
  final int min;
}

/// Sinov katalogi. Haqiqiy roʻyxat toʻlov hamkorining serveridan keladi.
const services = <Service>[
  Service(
    'beeline',
    'Beeline',
    ServiceGroup.mobile,
    'Telefon raqami',
    phone: true,
    prefixes: ['90', '91'],
  ),
  Service(
    'ucell',
    'Ucell',
    ServiceGroup.mobile,
    'Telefon raqami',
    phone: true,
    prefixes: ['93', '94', '50'],
  ),
  Service(
    'uztelecom',
    'Uztelecom',
    ServiceGroup.mobile,
    'Telefon raqami',
    phone: true,
    prefixes: ['95', '99', '77'],
  ),
  Service(
    'mobiuz',
    'Mobiuz',
    ServiceGroup.mobile,
    'Telefon raqami',
    phone: true,
    prefixes: ['97', '88', '87'],
  ),
  Service('humans', 'Humans', ServiceGroup.mobile, 'Telefon raqami', phone: true, prefixes: ['33']),
  Service(
    'perfectum',
    'Perfectum',
    ServiceGroup.mobile,
    'Telefon raqami',
    phone: true,
    prefixes: ['98'],
  ),

  Service(
    'electricity',
    'Elektr energiyasi',
    ServiceGroup.utility,
    'Shaxsiy hisob raqami',
    hint: '8 raqam',
    length: 8,
    lookup: true,
    presets: [50000, 100000, 200000, 300000],
  ),
  Service(
    'gas',
    'Tabiiy gaz',
    ServiceGroup.utility,
    'Shaxsiy hisob raqami',
    hint: '8 raqam',
    length: 8,
    lookup: true,
    presets: [50000, 100000, 200000, 300000],
  ),
  Service(
    'water',
    'Ichimlik suvi',
    ServiceGroup.utility,
    'Shaxsiy hisob raqami',
    hint: '8 raqam',
    length: 8,
    lookup: true,
    presets: [20000, 50000, 100000, 150000],
  ),
  Service(
    'heat',
    'Issiqlik taʼminoti',
    ServiceGroup.utility,
    'Shaxsiy hisob raqami',
    hint: '8 raqam',
    length: 8,
    lookup: true,
    presets: [50000, 100000, 200000, 300000],
  ),
  Service(
    'waste',
    'Chiqindi olib ketish',
    ServiceGroup.utility,
    'Shaxsiy hisob raqami',
    hint: '8 raqam',
    length: 8,
    lookup: true,
    presets: [10000, 20000, 50000, 100000],
  ),

  Service(
    'uzonline',
    'Uzonline',
    ServiceGroup.internet,
    'Login yoki shartnoma',
    lookup: true,
    presets: [50000, 100000, 150000, 200000],
  ),
  Service(
    'turon',
    'Turon Telecom',
    ServiceGroup.internet,
    'Shartnoma raqami',
    lookup: true,
    presets: [50000, 100000, 150000, 200000],
  ),
  Service(
    'comnet',
    'Comnet',
    ServiceGroup.internet,
    'Shartnoma raqami',
    lookup: true,
    presets: [50000, 100000, 150000, 200000],
  ),
  Service(
    'sarkor',
    'Sarkor Telecom',
    ServiceGroup.internet,
    'Shartnoma raqami',
    lookup: true,
    presets: [50000, 100000, 150000, 200000],
  ),

  Service(
    'uzdigital',
    'Uzdigital TV',
    ServiceGroup.internet,
    'Abonent raqami',
    lookup: true,
    presets: [20000, 40000, 60000, 120000],
  ),
  Service('itv', 'iTV', ServiceGroup.internet, 'Hisob ID', presets: [20000, 40000, 60000, 120000]),

  Service(
    'atto',
    'ATTO transport kartasi',
    ServiceGroup.transport,
    'Karta raqami',
    hint: '16 raqam',
    length: 16,
    presets: [10000, 20000, 50000, 100000],
  ),
  Service(
    'tollroad',
    'Avtoturargoh',
    ServiceGroup.transport,
    'Avtomobil raqami',
    hint: '01A123BC',
    presets: [5000, 10000, 20000, 50000],
  ),

  Service(
    'fines',
    'YHXX jarimalari',
    ServiceGroup.government,
    'Qaror raqami',
    lookup: true,
    presets: [],
  ),
  Service(
    'tax',
    'Soliqlar',
    ServiceGroup.government,
    'JSHSHIR',
    hint: '14 raqam',
    length: 14,
    lookup: true,
    presets: [],
  ),
  Service(
    'duty',
    'Davlat bojlari',
    ServiceGroup.government,
    'Invoys raqami',
    lookup: true,
    presets: [],
  ),

  Service(
    'kindergarten',
    'Bogʻcha toʻlovi',
    ServiceGroup.education,
    'Bola ID raqami',
    lookup: true,
  ),
  Service(
    'university',
    'Universitet kontrakti',
    ServiceGroup.education,
    'Talaba ID raqami',
    lookup: true,
    presets: [500000, 1000000, 2000000, 5000000],
  ),

  Service('steam', 'Steam', ServiceGroup.games, 'Steam login', minLength: 3),
  Service('pubg', 'PUBG Mobile', ServiceGroup.games, 'Oʻyinchi ID', minLength: 6),

  Service(
    'bankloan',
    'Boshqa bank krediti',
    ServiceGroup.loans,
    'Shartnoma raqami',
    lookup: true,
    presets: [500000, 1000000, 2000000, 5000000],
  ),

  Service(
    'kindness',
    'Xayriya jamgʻarmasi',
    ServiceGroup.charity,
    'Ismingiz',
    minLength: 2,
    presets: [5000, 10000, 50000, 100000],
  ),
];

Service serviceById(String id) => services.firstWhere((s) => s.id == id);

/// 9 xonali raqamdan operatorni topadi.
Service? operatorOf(String digits) {
  if (digits.length < 2) return null;
  final p = digits.substring(0, 2);
  for (final s in services) {
    if (s.prefixes.contains(p)) return s;
  }
  return null;
}

const depositProducts = <DepositProduct>[
  DepositProduct('flex', 'Erkin', 1600, 12, 100000 * 100, true),
  DepositProduct('steady', 'Barqaror', 2100, 12, 500000 * 100, false),
  DepositProduct('long', 'Kelajak', 2300, 24, 1000000 * 100, false),
];
