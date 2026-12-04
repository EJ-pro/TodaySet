/// Ways to sign in, and which ones the login screen offers first.
enum LoginProvider {
  kakao,
  google,
  apple;

  /// From Supabase `app_metadata.provider` ('kakao', 'google', 'apple').
  static LoginProvider? fromName(String? name) {
    for (final p in values) {
      if (p.name == name) return p;
    }
    return null;
  }
}

/// Countries where Kakao comes first. Add more as they make sense
/// (e.g. LINE for JP/TW/TH would need a custom OIDC provider in Supabase).
const Set<String> kakaoFirstCountries = {'KR'};

/// Login buttons shown first, by the phone's region (not the app language,
/// which the user can switch).
///
/// - Korea: Kakao, Google
/// - Elsewhere: Google
/// - iOS: Apple is always offered. App Store guideline 4.8 asks for it
///   when other social logins are offered.
List<LoginProvider> primaryProviders({
  required String? countryCode,
  required String languageCode,
  required bool isIOS,
}) {
  final country = countryCode?.toUpperCase();
  final kakaoFirst = country != null && country.isNotEmpty
      ? kakaoFirstCountries.contains(country)
      : languageCode == 'ko';
  return [
    if (kakaoFirst) LoginProvider.kakao,
    if (isIOS) LoginProvider.apple,
    LoginProvider.google,
  ];
}

/// The rest, behind "Other ways to sign in" (e.g. a Korean abroad who
/// wants Kakao, or a visitor in Korea without Kakao).
List<LoginProvider> otherProviders({
  required List<LoginProvider> primary,
  required bool isIOS,
}) {
  final all = [
    LoginProvider.kakao,
    LoginProvider.google,
    if (isIOS) LoginProvider.apple,
  ];
  return [for (final p in all) if (!primary.contains(p)) p];
}
