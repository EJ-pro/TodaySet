import 'package:flutter/widgets.dart';

import 'login_provider.dart';

/// The signed-in account, independent of the auth package.
class AuthUser {
  const AuthUser({required this.id, this.email, this.provider});

  /// Supabase auth user id (UUID). Every server row is keyed by it.
  final String id;
  final String? email;
  final LoginProvider? provider;
}

/// The person closed the login sheet. Not an error to show.
class AuthCancelled implements Exception {
  const AuthCancelled();
}

/// Sign-in state. Screens only talk to this, so tests can use [FakeAuthService]
/// and the app runs without a server when Supabase isn't configured.
abstract class AuthService extends ChangeNotifier {
  AuthUser? get user;

  bool get signedIn => user != null;

  /// Throws [AuthCancelled] when the person backs out.
  Future<void> signIn(LoginProvider provider);

  Future<void> signOut();

  /// Deletes the account and everything stored for it on the server.
  /// Required by Google Play and the App Store for apps with accounts.
  Future<void> deleteAccount();
}

/// Signs in instantly. For widget tests.
class FakeAuthService extends AuthService {
  FakeAuthService({AuthUser? user}) : _user = user;

  AuthUser? _user;
  final List<LoginProvider> attempts = [];

  @override
  AuthUser? get user => _user;

  @override
  Future<void> signIn(LoginProvider provider) async {
    attempts.add(provider);
    _user = AuthUser(id: 'test-user', provider: provider);
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    _user = null;
    notifyListeners();
  }

  @override
  Future<void> deleteAccount() => signOut();
}

/// Gives screens the [AuthService]. [of] is null when the app runs without
/// a server (tests, builds without .env.json).
class AuthScope extends InheritedNotifier<AuthService> {
  const AuthScope({super.key, required AuthService? auth, required super.child})
    : super(notifier: auth);

  static AuthService? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthScope>()?.notifier;

  static AuthService? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AuthScope>()?.notifier;
}
