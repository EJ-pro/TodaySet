import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../l10n/strings.dart';
import '../collection/collection_screen.dart';
import '../history/history_screen.dart';
import '../home/home_screen.dart';
import '../me/me_screen.dart';

/// Bottom tabs: Spin · History · Collection · Me.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          HistoryScreen(),
          CollectionScreen(),
          MeScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.nav,
          border: Border(top: BorderSide(color: AppColors.surface2)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _TabItem(
                  icon: Icons.casino_outlined,
                  label: s.tabSpin,
                  selected: _index == 0,
                  onTap: () => setState(() => _index = 0),
                ),
                _TabItem(
                  icon: Icons.calendar_month_outlined,
                  label: s.tabHistory,
                  selected: _index == 1,
                  onTap: () => setState(() => _index = 1),
                ),
                _TabItem(
                  icon: Icons.style_outlined,
                  label: s.tabCollection,
                  selected: _index == 2,
                  onTap: () => setState(() => _index = 2),
                ),
                _TabItem(
                  icon: Icons.person_outline,
                  label: s.tabMe,
                  selected: _index == 3,
                  onTap: () => setState(() => _index = 3),
                ),
              ],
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 4),
              Text(
                label,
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
