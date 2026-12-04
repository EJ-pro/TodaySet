import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../auth/auth_service.dart';
import '../../auth/login_provider.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/strings.dart';

/// Login, required before onboarding when Supabase is configured.
/// Buttons follow the phone's region (Kakao first in Korea); the rest sit
/// behind "Other ways to sign in".
///
/// Brand rules: before launch, swap these buttons for the official assets
/// (Kakao login button guide, Google Sign-In branding, Apple HIG).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  LoginProvider? _busy;
  bool _showOthers = false;

  Future<void> _signIn(LoginProvider provider) async {
    final auth = AuthScope.read(context);
    if (auth == null || _busy != null) return;
    final s = S.of(context);
    setState(() => _busy = provider);
    try {
      await auth.signIn(provider);
    } on AuthCancelled {
      // Backed out: nothing to show (the service logged the reason).
      debugPrint('TodaySet: ${provider.name} sign-in cancelled');
    } catch (e, stack) {
      debugPrint('TodaySet: ${provider.name} sign-in failed: $e\n$stack');
      if (mounted) showToast(context, s.loginFailed);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    // The phone's region, not the app language.
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    final primary = primaryProviders(
      countryCode: locale.countryCode,
      languageCode: locale.languageCode,
      isIOS: isIOS,
    );
    final others = otherProviders(primary: primary, isIOS: isIOS);

    Widget button(LoginProvider p) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _ProviderButton(
        provider: p,
        label: s.continueWith(p),
        busy: _busy == p,
        onPressed: _busy == null ? () => _signIn(p) : null,
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            Center(
              child: Image.asset('assets/branding/mark.png', width: 72),
            ),
            const SizedBox(height: 24),
            Text(
              s.loginTitle,
              textAlign: TextAlign.center,
              style: AppText.grotesk(28, letterSpacing: -0.6),
            ),
            const SizedBox(height: 8),
            Text(
              s.loginBody,
              textAlign: TextAlign.center,
              style: AppText.inter(15, color: AppColors.textSoft),
            ),
            const SizedBox(height: 40),
            for (final p in primary) button(p),
            if (others.isNotEmpty) ...[
              if (_showOthers)
                for (final p in others) button(p)
              else
                TextButton(
                  onPressed: () => setState(() => _showOthers = true),
                  child: Text(
                    s.otherLoginMethods,
                    style: AppText.inter(14, color: AppColors.textSoft),
                  ),
                ),
            ],
            const SizedBox(height: 24),
            Text(
              s.loginTerms,
              textAlign: TextAlign.center,
              style: AppText.inter(12, color: AppColors.textFaint),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    required this.provider,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final LoginProvider provider;
  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (provider) {
      // Kakao login button colors (#FEE500, label black at 85%).
      LoginProvider.kakao => (
        const Color(0xFFFEE500),
        const Color(0xD9000000),
        Icons.chat_bubble_rounded,
      ),
      LoginProvider.google => (
        Colors.white,
        const Color(0xFF1F1F1F),
        Icons.g_mobiledata_rounded,
      ),
      LoginProvider.apple => (Colors.white, Colors.black, Icons.apple),
    };
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        height: 54,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: busy
                        ? SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: fg,
                            ),
                          )
                        : Icon(icon, color: fg, size: 24),
                  ),
                  Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.inter(
                        16,
                        weight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 28),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
