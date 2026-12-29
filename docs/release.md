# APK va doʻkonlar

```bash
flutter build apk --release --target-platform android-arm64
```

Natija: `build/app/outputs/flutter-apk/app-release.apk`.

Hozirgi yigʻma **sinov imzosi** bilan imzolanadi, Play Market uni qabul qilmaydi. Doʻkon uchun:

1. `keytool` bilan alohida kalit yarating. Kalit va parolni repoga qoʻshmang va zaxira nusxasini saqlang.
2. `android/app/build.gradle.kts` dagi `signingConfig` ni shu kalitga almashtiring.
3. `flutter build appbundle --release` bilan AAB yigʻing.

iOS uchun Mac va Xcode kerak: `flutter build ipa`.
