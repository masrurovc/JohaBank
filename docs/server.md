# Serverga ulash

Ilova server bilan faqat `lib/data/api.dart` dagi `JohaApi` interfeysi orqali gaplashadi.
Hozir uni `DemoApi` (telefon ichidagi sinov banki) bajaradi. Haqiqiy serverga oʻtish uchun:

1. `JohaApi` ni HTTP orqali bajaradigan sinf yozing (masalan `lib/data/http_api.dart`).
2. `lib/main.dart` da `DemoApi(...)` oʻrniga shuni qoʻying.
3. `lib/core/brand.dart` da `demo = false` qiling: sinov belgilari va tayyor raqamlar yoʻqoladi.

Ekranlarga tegish shart emas.

## Server bajarishi shart boʻlgan qoidalar

`DemoApi` va `test/demo_bank_test.dart` shu qoidalarning ishlaydigan namunasi.

- **Pul butun sonda.** Hamma summa tiyin yoki sentda, `double` yoʻq.
- **Idempotentlik.** `submit(order, key)` bir xil `key` bilan qayta kelsa, birinchi natija qaytadi,
  pul ikkinchi marta yechilmaydi.
- **Hisob-kitob serverda.** Komissiya, limit, qoldiq va kursni server hisoblaydi. Ilovadan kelgan
  qoldiqqa ishonilmaydi.
- **Xatolar.** `ApiException(code, message, params)`; `message` oʻzbekcha manba matn, tarjimasi
  `lib/core/l10n_ru.dart` da.

## Haqiqiy pulga oʻtishdan oldin hal qilinadigan ishlar

Bular hozirgi sinov ilovasida **yoʻq**:

| Ish | Nega kerak |
|---|---|
| Litsenziyali hamkor (bank yoki toʻlov tashkiloti) bilan shartnoma | Kartadan kartaga oʻtkazma va kartalar faqat u orqali ishlaydi |
| Karta raqamini hamkor SDK yoki sahifasida kiritish | Raqam bizning serverga tushsa PCI DSS sertifikati kerak boʻladi |
| Davlat tasdiqlagan masofaviy identifikatsiya xizmati | Hozirgi rasm va selfi tekshirilmaydi |
| Server sessiyasi, qurilmani bogʻlash, sertifikat pinning | Kod va biometriya hozir faqat telefonda tekshiriladi |
| Toʻlovni Keystore kaliti bilan imzolash | Server tasdiqni aynan shu telefon berganini bilishi uchun |
| Push xabarlar, firibgarlik nazorati, audit jurnali | Hamkor va regulyator talabi |
