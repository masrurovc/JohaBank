import 'models.dart';

/// Foydalanuvchiga koʻrsatiladigan xato. `message` oʻzbekcha manba matn (`.tr` bilan chiqariladi).
class ApiException implements Exception {
  const ApiException(this.code, this.message, [this.params = const {}]);
  final String code;
  final String message;
  final Map<String, Object> params;
  @override
  String toString() => 'ApiException($code)';
}

/// Ilova bilan server orasidagi yagona chegara.
///
/// Hozir `DemoApi` (telefon ichidagi sinov banki) ishlaydi. Server tayyor boʻlganda
/// shu interfeysni HTTP orqali bajaradigan sinf yoziladi va `main.dart` da almashtiriladi;
/// ekranlarga tegish shart emas. Shartnoma: docs/server.md.
abstract interface class JohaApi {
  /// SMS kod yuboradi, bir martalik chipta qaytaradi.
  Future<String> requestOtp(String phone);
  Future<void> signIn(String ticket, String code);
  Future<bool> hasSession();
  Future<void> signOut();

  Future<Snapshot> snapshot();

  /// Karta ulash ikki bosqichli: raqam va muddat, keyin bank yuborgan SMS kod.
  Future<String> beginLinkCard(String number, String expiry);
  Future<BankCard> confirmLinkCard(String ticket, String code, CardDesign design);
  Future<BankCard> issueCard(CardNetwork network, CardDesign design);
  Future<CardSecrets> cardSecrets(String cardId);
  Future<void> updateCard(BankCard card);
  Future<void> removeCard(String cardId);

  Future<Recipient> findByCard(String number);
  Future<Recipient> findByPhone(String phone);
  Future<AccountInfo> lookupAccount(String serviceId, String account);

  Future<Quote> quote(Order order);

  /// `key` takrorlanmas kalit: tarmoq uzilib qayta yuborilsa, pul ikki marta yechilmaydi.
  Future<Txn> submit(Order order, {required String key});

  Future<void> saveTemplate(String title, Order order);
  Future<void> removeTemplate(String id);

  Future<void> createGoal(String title, int target);

  /// Jamgʻarmani karta hisobiga qaytaradi va maqsadni yopadi.
  Future<void> closeGoal(String id, String toCardId);
  Future<void> closeDeposit(String id, String toCardId);
  Future<void> takeLoan(int amount, int months, String toCardId);
  Future<void> withdrawCashback(String toCardId);

  Future<void> submitKyc(KycForm form);
  Future<void> markNoticesRead();
}
