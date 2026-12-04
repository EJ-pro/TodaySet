import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart' as kakao;
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
// Hides its AuthUser: the app has its own (auth_service.dart).
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../core/env.dart';
import 'auth_service.dart';
import 'login_provider.dart';

/// [AuthService] on Supabase Auth.
///
/// Every provider signs in natively and hands its OpenID Connect ID token to
/// `signInWithIdToken`, so there is no browser hop:
/// - Google: google_sign_in 7 (Android Credential Manager / iOS SDK)
/// - Kakao: Kakao SDK (KakaoTalk app, else Kakao account web login).
///   Needs "OpenID Connect" turned on in Kakao Developers, and the
///   **native app key** as the Kakao Client ID in Supabase: the ID token's
///   audience is the key that requested it.
/// - Apple: native sheet on iOS; on Android, Supabase's web OAuth flow.
///
/// Setup steps: docs/02 Dev/Supabase 연동과 로그인.md
class SupabaseAuthService extends AuthService {
  SupabaseAuthService(this._client) {
    _sub = _client.auth.onAuthStateChange.listen((_) => notifyListeners());
  }

  final SupabaseClient _client;
  late final StreamSubscription<AuthState> _sub;
  bool _googleReady = false;

  @override
  AuthUser? get user {
    final u = _client.auth.currentUser;
    if (u == null) return null;
    return AuthUser(
      id: u.id,
      email: u.email,
      provider: LoginProvider.fromName(u.appMetadata['provider'] as String?),
    );
  }

  @override
  Future<void> signIn(LoginProvider provider) => switch (provider) {
    LoginProvider.google => _google(),
    LoginProvider.kakao => _kakao(),
    LoginProvider.apple => _apple(),
  };

  Future<void> _google() async {
    final google = GoogleSignIn.instance;
    if (!_googleReady) {
      await google.initialize(
        serverClientId: Env.googleWebClientId,
        clientId: Env.googleIosClientId.isEmpty ? null : Env.googleIosClientId,
      );
      _googleReady = true;
    }
    final GoogleSignInAccount account;
    try {
      account = await google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthCancelled();
      }
      rethrow;
    }
    final idToken = account.authentication.idToken;
    if (idToken == null) throw StateError('Google returned no ID token.');
    await _client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
    );
  }

  Future<void> _kakao() async {
    kakao.OAuthToken token;
    try {
      if (await kakao.isKakaoTalkInstalled()) {
        try {
          token = await kakao.UserApi.instance.loginWithKakaoTalk();
        } on PlatformException catch (e) {
          // Backed out in KakaoTalk: stop. Other KakaoTalk failures (not
          // linked to an account, …): fall back to the account web login.
          if (e.code == 'CANCELED') throw const AuthCancelled();
          token = await kakao.UserApi.instance.loginWithKakaoAccount();
        }
      } else {
        token = await kakao.UserApi.instance.loginWithKakaoAccount();
      }
    } on PlatformException catch (e) {
      if (e.code == 'CANCELED') throw const AuthCancelled();
      rethrow;
    }
    final idToken = token.idToken;
    if (idToken == null) {
      throw StateError(
        'Kakao returned no ID token: turn on OpenID Connect in Kakao Developers.',
      );
    }
    await _client.auth.signInWithIdToken(
      provider: OAuthProvider.kakao,
      idToken: idToken,
      accessToken: token.accessToken,
    );
  }

  Future<void> _apple() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      // No native Apple sheet on Android: Supabase's web flow, back via
      // the login-callback deep link.
      await _client.auth.signInWithOAuth(
        OAuthProvider.apple,
        redirectTo: Env.authRedirect,
      );
      return;
    }
    final rawNonce = _client.auth.generateRawNonce();
    final hashed = sha256.convert(utf8.encode(rawNonce)).toString();
    final AuthorizationCredentialAppleID credential;
    try {
      credential = await SignInWithApple.getAppleIDCredential(
        scopes: [AppleIDAuthorizationScopes.email],
        nonce: hashed,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        throw const AuthCancelled();
      }
      rethrow;
    }
    final idToken = credential.identityToken;
    if (idToken == null) throw StateError('Apple returned no ID token.');
    await _client.auth.signInWithIdToken(
      provider: OAuthProvider.apple,
      idToken: idToken,
      nonce: rawNonce,
    );
  }

  @override
  Future<void> signOut() => _signOut(SignOutScope.local);

  /// [SignOutScope.local] ends this device's session only (other phones stay
  /// signed in) and works offline.
  Future<void> _signOut(SignOutScope scope) async {
    final provider = user?.provider;
    await _client.auth.signOut(scope: scope);
    // Also forget the provider session, so the next login can pick an account.
    try {
      if (provider == LoginProvider.google && _googleReady) {
        await GoogleSignIn.instance.signOut();
      } else if (provider == LoginProvider.kakao) {
        await kakao.UserApi.instance.logout();
      }
    } catch (e) {
      debugPrint('TodaySet: provider sign-out failed: $e');
    }
  }

  @override
  Future<void> deleteAccount() async {
    // Server function: deletes auth.users row; every table cascades.
    // supabase/migrations/20261204000000_init.sql › delete_my_account
    await _client.rpc('delete_my_account');
    if (user?.provider == LoginProvider.kakao) {
      try {
        await kakao.UserApi.instance.unlink();
      } catch (e) {
        debugPrint('TodaySet: Kakao unlink failed: $e');
      }
    }
    // The user row is gone, so the server can't end the session: local only.
    await _signOut(SignOutScope.local);
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
