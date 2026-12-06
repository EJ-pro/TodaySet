import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart' as kakao;
// Hides its AuthUser: the app has its own (auth_service.dart).
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import 'ads/google_ads.dart';
import 'app.dart';
import 'auth/auth_service.dart';
import 'auth/supabase_auth_service.dart';
import 'core/env.dart';
import 'data/db/database.dart';
import 'data/db/drift_repository.dart';
import 'data/repository.dart';
import 'purchase/play_plus.dart';
import 'sync/supabase_sync_remote.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind the system bars and keep their icons light on the dark app.
  // Screens keep their content clear of the bars with SafeArea / viewPadding.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  final repository = DriftRepository(AppDatabase());
  StoredData? stored;
  try {
    stored = await repository.load();
  } catch (error, stack) {
    // Start with defaults rather than not starting at all. Nothing is
    // deleted: saved rows stay in the database for a later fix.
    debugPrint('TodaySet: could not load saved data: $error\n$stack');
  }
  final auth = await _auth();
  runApp(
    TodaySetApp(
      repository: repository,
      stored: stored,
      auth: auth,
      // Same server as sign-in: sync runs only with an account.
      syncRemote: auth == null
          ? null
          : SupabaseSyncRemote(Supabase.instance.client),
      ads: GoogleAds(),
      // Plus needs an account: the server ties each purchase to one.
      plus: auth == null
          ? null
          : PlayPlus(
              client: Supabase.instance.client,
              auth: auth,
              store: repository,
            ),
    ),
  );
}

/// Supabase sign-in, when .env.json gave the keys. Without them the app runs
/// fully local with no login screen, which is for development only: release
/// builds must pass --dart-define-from-file (docs/02 Dev/Supabase 연동과 로그인.md).
Future<AuthService?> _auth() async {
  if (!Env.supabaseConfigured) {
    debugPrint('TodaySet: no Supabase keys, running local-only without login.');
    return null;
  }
  try {
    if (Env.kakaoConfigured) {
      await kakao.KakaoSdk.init(nativeAppKey: Env.kakaoNativeAppKey);
    }
    // Restores the saved session (kept on the phone), offline too.
    await Supabase.initialize(url: Env.supabaseUrl, anonKey: Env.supabaseKey);
    return SupabaseAuthService(Supabase.instance.client);
  } catch (error, stack) {
    debugPrint('TodaySet: could not start Supabase: $error\n$stack');
    return null;
  }
}
