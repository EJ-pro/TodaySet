import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/auth/login_provider.dart';

void main() {
  test('Korea shows Kakao first, then Google', () {
    final p = primaryProviders(
      countryCode: 'KR',
      languageCode: 'ko',
      isIOS: false,
    );
    expect(p, [LoginProvider.kakao, LoginProvider.google]);
    expect(otherProviders(primary: p, isIOS: false), isEmpty);
  });

  test('Region decides, not language: Korean speaker in the US', () {
    final p = primaryProviders(
      countryCode: 'US',
      languageCode: 'ko',
      isIOS: false,
    );
    expect(p, [LoginProvider.google]);
    expect(otherProviders(primary: p, isIOS: false), [LoginProvider.kakao]);
  });

  test('No region: Korean language falls back to Kakao first', () {
    expect(
      primaryProviders(countryCode: null, languageCode: 'ko', isIOS: false),
      [LoginProvider.kakao, LoginProvider.google],
    );
    expect(
      primaryProviders(countryCode: '', languageCode: 'en', isIOS: false),
      [LoginProvider.google],
    );
  });

  test('iOS always offers Apple', () {
    expect(
      primaryProviders(countryCode: 'kr', languageCode: 'ko', isIOS: true),
      [LoginProvider.kakao, LoginProvider.apple, LoginProvider.google],
    );
    final us = primaryProviders(
      countryCode: 'US',
      languageCode: 'en',
      isIOS: true,
    );
    expect(us, [LoginProvider.apple, LoginProvider.google]);
    expect(otherProviders(primary: us, isIOS: true), [LoginProvider.kakao]);
  });

  test('provider names round-trip from Supabase metadata', () {
    expect(LoginProvider.fromName('kakao'), LoginProvider.kakao);
    expect(LoginProvider.fromName('email'), isNull);
    expect(LoginProvider.fromName(null), isNull);
  });
}
