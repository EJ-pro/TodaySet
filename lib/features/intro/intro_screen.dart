import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../l10n/strings.dart';

/// Brief launch screen drawn by the app, right after the OS splash.
///
/// The OS splash can't be localized reliably (Android 12+ allows only an icon
/// and a branding image; iOS caches launch screens), so it shows just the icon
/// and the "TodaySet" wordmark. This screen repeats them and adds a tagline in
/// the app's language, which already honours the in-app language setting.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  /// How long the intro stays before the app appears (see TodaySetApp).
  static const Duration hold = Duration(milliseconds: 1200);

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _in,
    curve: Curves.easeOut,
  );
  late final Animation<double> _rise = Tween<double>(
    begin: 12,
    end: 0,
  ).animate(_fade);

  @override
  void initState() {
    super.initState();
    _in.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect "remove animations" in system accessibility settings.
    if (MediaQuery.disableAnimationsOf(context)) _in.value = 1;
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Semantics(
        label: 'TodaySet. ${s.introTagline}',
        excludeSemantics: true,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Same mark as the OS splash, so the hand-off doesn't jump.
              Image.asset('assets/branding/mark.png', width: 112, height: 112),
              AnimatedBuilder(
                animation: _in,
                builder: (context, child) => Opacity(
                  opacity: _fade.value,
                  child: Transform.translate(
                    offset: Offset(0, _rise.value),
                    child: child,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                  child: Column(
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: 'Today'),
                            TextSpan(
                              text: 'Set',
                              style: AppText.grotesk(
                                36,
                                color: AppColors.accent,
                                letterSpacing: -1,
                              ),
                            ),
                          ],
                        ),
                        style: AppText.grotesk(36, letterSpacing: -1),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.introTagline,
                        textAlign: TextAlign.center,
                        style: AppText.inter(
                          15,
                          color: AppColors.textSoft,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
