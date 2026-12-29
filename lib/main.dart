import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/security.dart';
import 'data/demo_api.dart';
import 'state/app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final prefs = await SharedPreferences.getInstance();
  const vault = SecureVault();
  final store = AppStore(
    // Server tayyor boʻlganda shu qator almashadi. Qarang: docs/server.md
    api: DemoApi(read: () => vault.read('demo_bank'), write: (v) => vault.write('demo_bank', v)),
    vault: vault,
    prefs: prefs,
  );
  runApp(JohaApp(store: store));
  await store.start();
}
