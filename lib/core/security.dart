import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

import 'i18n.dart';

/// Maxfiy maʼlumotlar ombori. Androidda Keystore, iOS da Keychain kaliti bilan shifrlanadi.
abstract interface class Vault {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
}

class SecureVault implements Vault {
  const SecureVault();
  static const _s = FlutterSecureStorage();
  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> write(String key, String? value) =>
      value == null ? _s.delete(key: key) : _s.write(key: key, value: value);
}

class MemoryVault implements Vault {
  final data = <String, String>{};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String? value) async =>
      value == null ? data.remove(key) : data[key] = value;
}

/// PBKDF2-HMAC-SHA256, bitta blok (32 bayt).
Uint8List pbkdf2(List<int> secret, List<int> salt, int iterations) {
  final mac = Hmac(sha256, secret);
  var u = mac.convert([...salt, 0, 0, 0, 1]).bytes;
  final out = Uint8List.fromList(u);
  for (var i = 1; i < iterations; i++) {
    u = mac.convert(u).bytes;
    for (var j = 0; j < out.length; j++) {
      out[j] ^= u[j];
    }
  }
  return out;
}

String _hash((String, String, int) a) =>
    base64Encode(pbkdf2(utf8.encode(a.$1), base64Decode(a.$2), a.$3));

enum PinOutcome { ok, wrong, blocked, wiped }

class PinCheck {
  const PinCheck(this.outcome, {this.left = 0, this.until});
  final PinOutcome outcome;

  /// Bloklanishgacha qolgan urinishlar.
  final int left;
  final DateTime? until;
}

/// Kirish kodi. Kodning oʻzi hech qayerda saqlanmaydi, faqat tuzlangan xeshi.
class PinGuard {
  PinGuard(this.vault, {DateTime Function()? clock}) : now = clock ?? DateTime.now;
  final Vault vault;
  final DateTime Function() now;

  static const length = 4;
  static const freeAttempts = 4;
  static const maxAttempts = 8;
  static const iterations = 10000;

  Future<bool> isSet() async => await vault.read('pin') != null;

  Future<void> set(String pin) async {
    final r = Random.secure();
    final salt = base64Encode(List.generate(16, (_) => r.nextInt(256)));
    final hash = await compute(_hash, (pin, salt, iterations));
    await vault.write('pin', jsonEncode({'s': salt, 'h': hash, 'n': iterations}));
    await vault.write('pin_fails', null);
  }

  Future<void> clear() async {
    await vault.write('pin', null);
    await vault.write('pin_fails', null);
  }

  Future<(int, DateTime?)> _fails() async {
    final raw = await vault.read('pin_fails');
    if (raw == null) return (0, null);
    final p = raw.split('|');
    return (int.parse(p[0]), p[1].isEmpty ? null : DateTime.parse(p[1]));
  }

  Future<DateTime?> blockedUntil() async {
    final (_, until) = await _fails();
    return until != null && until.isAfter(now()) ? until : null;
  }

  /// 4 ta xato bepul, keyin 30 soniya, 1, 5, 15 daqiqa kutish. 8-xatoda ilova
  /// tozalanadi va SMS orqali qayta kirish kerak boʻladi.
  Future<PinCheck> verify(String pin) async {
    final (fails, until) = await _fails();
    if (until != null && until.isAfter(now())) {
      return PinCheck(PinOutcome.blocked, until: until);
    }
    final raw = await vault.read('pin');
    if (raw == null) return const PinCheck(PinOutcome.wiped);
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final h = await compute(_hash, (pin, j['s'] as String, j['n'] as int));
    if (_same(h, j['h'] as String)) {
      await vault.write('pin_fails', null);
      return const PinCheck(PinOutcome.ok);
    }
    final f = fails + 1;
    if (f >= maxAttempts) return const PinCheck(PinOutcome.wiped);
    const waits = [
      Duration(seconds: 30),
      Duration(minutes: 1),
      Duration(minutes: 5),
      Duration(minutes: 15),
    ];
    final block = f >= freeAttempts ? now().add(waits[f - freeAttempts]) : null;
    await vault.write('pin_fails', '$f|${block?.toIso8601String() ?? ''}');
    return block == null
        ? PinCheck(PinOutcome.wrong, left: freeAttempts - f)
        : PinCheck(PinOutcome.blocked, until: block);
  }

  static bool _same(String a, String b) {
    if (a.length != b.length) return false;
    var d = 0;
    for (var i = 0; i < a.length; i++) {
      d |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return d == 0;
  }
}

enum BioResult { ok, cancelled, lockedOut, unavailable }

/// Barmoq izi va yuz: qaysi biri ishlashini telefon tizimi hal qiladi.
class Biometrics {
  final _auth = LocalAuthentication();

  Future<bool> available() async {
    if (kIsWeb) return false;
    try {
      return await _auth.canCheckBiometrics && (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on Exception {
      return false;
    }
  }

  Future<BioResult> authenticate(String reason) async {
    if (kIsWeb) return BioResult.unavailable;
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        authMessages: [
          AndroidAuthMessages(
            signInTitle: 'Shaxsni tasdiqlang'.tr,
            signInHint: 'Barmoq izi yoki yuz'.tr,
            cancelButton: 'Kod bilan'.tr,
          ),
        ],
      );
      return ok ? BioResult.ok : BioResult.cancelled;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout => BioResult.lockedOut,
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.noCredentialsSet => BioResult.unavailable,
        _ => BioResult.cancelled,
      };
    } on PlatformException {
      return BioResult.unavailable;
    }
  }
}

/// Karta rekvizitlari ochiq turganda skrinshot va ekran yozuvini taqiqlaydi.
abstract final class ScreenGuard {
  static const _ch = MethodChannel('uz.joha/screen');
  static Future<void> secure(bool on) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _ch.invokeMethod<void>('secure', on);
    } on PlatformException catch (e) {
      debugPrint('ScreenGuard: $e');
    } on MissingPluginException {
      // Testlarda platforma kodi yoʻq.
    }
  }
}
