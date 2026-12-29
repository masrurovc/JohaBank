# Joha

Kartalar, oʻtkazmalar, toʻlovlar va moliyaviy xizmatlar uchun mobil ilova. Flutter, Android va iOS.

> **Sinov versiyasi.** Hamma maʼlumot telefon ichidagi sinov bankidan keladi. Haqiqiy pul, karta yoki
> pasport maʼlumoti kiritilmasin.

SMS kod: `1111`

## Ishga tushirish

```bash
flutter pub get
flutter run
```

```bash
flutter test
```

## Tuzilishi

| Papka | Nima bor |
|---|---|
| `lib/core` | Brend, ranglar va shriftlar, pul hisobi, xavfsizlik, tarjima |
| `lib/data` | Modellar, `JohaApi` shartnomasi, sinov banki, xizmatlar katalogi |
| `lib/state` | `AppStore`: ilova holati |
| `lib/ui` | Ekranlar |

- Brend nomini almashtirish: `lib/core/brand.dart` va `android/app/src/main/res/values/strings.xml`
- Haqiqiy serverga ulash: [docs/server.md](docs/server.md)
- APK va doʻkonlar: [docs/release.md](docs/release.md)
