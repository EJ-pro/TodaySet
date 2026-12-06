import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ads/ad_widgets.dart';
import '../../ads/ads.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/strings.dart';
import '../collection/collection_screen.dart';
import '../history/history_screen.dart';
import '../home/home_screen.dart';
import '../home/spin_sheet.dart';
import '../me/me_screen.dart';

/// Bottom tabs: Home · History · [Spin] · Collection · Me.
/// The raised center button opens the Spin sheet.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  DateTime? _lastBack;

  @override
  void initState() {
    super.initState();
    // Ads (and their consent question, where the law needs one) start once
    // the person is in the app, not on the first-run screens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AdsScope.read(context)?.start();
    });
  }

  /// Back on another tab goes Home; on Home, a second back within 2 s exits.
  void _onBack() {
    if (_index != 0) {
      setState(() => _index = 0);
      return;
    }
    final now = DateTime.now();
    final last = _lastBack;
    if (last != null && now.difference(last) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    showToast(context, S.of(context).pressBackToExit);
  }

  static const double _barHeight = 62;
  static const double _spinSize = 68;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    Widget tab(int i, IconData icon, String label) => _TabItem(
      icon: icon,
      label: label,
      selected: _index == i,
      onTap: () => setState(() => _index = i),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          HistoryScreen(),
          CollectionScreen(),
          MeScreen(),
        ],
      ),
      bottomNavigationBar: ColoredBox(
        color: AppColors.bg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // History, Collection and Me only: Home has its own ad card.
            BannerSlot(visible: _index != 0),
            SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 12),
          child: SizedBox(
            height: _barHeight + 14,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    height: _barHeight,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: AppColors.nav,
                      border: Border.all(color: AppColors.line),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        tab(0, Icons.home_outlined, s.tabHome),
                        tab(1, Icons.calendar_month_outlined, s.tabHistory),
                        const SizedBox(width: _spinSize + 8),
                        tab(2, Icons.style_outlined, s.tabCollection),
                        tab(3, Icons.person_outline, s.tabMe),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  child: _SpinButton(
                    size: _spinSize,
                    tooltip: s.openSpin,
                    onPressed: () => showSpinSheet(context),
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

class _SpinButton extends StatelessWidget {
  const _SpinButton({
    required this.size,
    required this.tooltip,
    required this.onPressed,
  });

  final double size;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.fillGradient,
          border: Border.all(color: AppColors.bg, width: 5),
          boxShadow: AppColors.glow,
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: const Center(
              child: Icon(
                Icons.casino_outlined,
                size: 28,
                color: AppColors.onAccent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.textFaint;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.inter(
                  11,
                  weight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
