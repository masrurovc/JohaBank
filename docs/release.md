# APK va doʻkonlar

```bash
flutter build apk --release --split-per-abi
```

Natija: `build/app/outputs/flutter-apk/` ichida. Deyarli hamma telefonga `app-arm64-v8a-release.apk` toʻgʻri
keladi, eski 32-bitli telefonlarga `app-armeabi-v7a-release.apk`.

`--split-per-abi` ni tashlab ketmang: usiz versiya raqami kichikroq chiqadi va telefon yangi APK ni
eskisining ustiga oʻrnatmaydi. Har yangi versiyada `pubspec.yaml` dagi `version` ning `+` dan keyingi
raqamini oshiring.

Hozirgi yigʻma **sinov imzosi** bilan imzolanadi, Play Market uni qabul qilmaydi. Doʻkon uchun:

1. `keytool` bilan alohida kalit yarating. Kalit va parolni repoga qoʻshmang va zaxira nusxasini saqlang.
2. `android/app/build.gradle.kts` dagi `signingConfig` ni shu kalitga almashtiring.
3. `flutter build appbundle --release` bilan AAB yigʻing.

iOS uchun Mac va Xcode kerak: `flutter build ipa`.
