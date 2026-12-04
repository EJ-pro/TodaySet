/// Build-time configuration, passed with
/// `flutter run --dart-define-from-file=.env.json` (see .env.example.json).
///
/// Nothing here is secret: the Supabase publishable (anon) key and OAuth
/// client ids ship inside every app build. Row Level Security on the server
/// is what protects the data. Never put the service-role key here.
class Env {
  const Env._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Supabase publishable key (sb_publishable_…) or legacy anon key.
  static const String supabaseKey = String.fromEnvironment('SUPABASE_KEY');

  /// Google Cloud "Web application" OAuth client id. Supabase checks the ID
  /// token's audience against it, and Android asks for it as serverClientId.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// Google Cloud iOS OAuth client id (iOS only).
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  /// Kakao Developers › 앱 키 › 네이티브 앱 키.
  static const String kakaoNativeAppKey = String.fromEnvironment(
    'KAKAO_NATIVE_APP_KEY',
  );

  /// Deep link that browser-based logins (OAuth) return to.
  /// Must match AndroidManifest and Supabase › Auth › URL Configuration.
  static const String authRedirect = 'com.ejpro.todayset://login-callback';

  /// False in tests and in builds without .env.json: the app then runs
  /// fully local with no login screen (development only).
  static bool get supabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

  static bool get kakaoConfigured => kakaoNativeAppKey.isNotEmpty;
}
