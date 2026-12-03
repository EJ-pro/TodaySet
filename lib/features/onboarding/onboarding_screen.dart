import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';

/// S01 First-run setup: equipment, level, unit. Skippable.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  EquipmentAccess _access = EquipmentAccess.gym;
  Level _level = Level.beginner;
  WeightUnit _unit = WeightUnit.kg;

  void _next() {
    if (_step < 2) {
      setState(() => _step++);
      return;
    }
    AppScope.read(
      context,
    ).completeOnboarding(access: _access, level: _level, unit: _unit);
  }

  void _skip() => AppScope.read(context).completeOnboarding();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final List<Widget> options;
    final String title;
    final String body;
    final String hint;

    switch (_step) {
      case 0:
        title = s.obEquipTitle;
        body = s.obEquipBody;
        hint = s.obEquipHint;
        options = [
          _OptionCard(
            icon: Icons.fitness_center,
            title: s.obGym,
            subtitle: s.obGymSub,
            selected: _access == EquipmentAccess.gym,
            onTap: () => setState(() => _access = EquipmentAccess.gym),
          ),
          _OptionCard(
            icon: Icons.home_outlined,
            title: s.obHome,
            subtitle: s.obHomeSub,
            selected: _access == EquipmentAccess.dumbbells,
            onTap: () => setState(() => _access = EquipmentAccess.dumbbells),
          ),
          _OptionCard(
            icon: Icons.accessibility_new,
            title: s.obNone,
            subtitle: s.obNoneSub,
            selected: _access == EquipmentAccess.bodyweight,
            onTap: () => setState(() => _access = EquipmentAccess.bodyweight),
          ),
        ];
      case 1:
        title = s.obLevelTitle;
        body = s.obLevelBody;
        hint = s.obLevelHint;
        options = [
          _OptionCard(
            icon: Icons.spa_outlined,
            title: s.level(Level.beginner),
            subtitle: s.obBeginnerSub,
            selected: _level == Level.beginner,
            onTap: () => setState(() => _level = Level.beginner),
          ),
          _OptionCard(
            icon: Icons.trending_up,
            title: s.level(Level.intermediate),
            subtitle: s.obIntermediateSub,
            selected: _level == Level.intermediate,
            onTap: () => setState(() => _level = Level.intermediate),
          ),
          _OptionCard(
            icon: Icons.bolt_outlined,
            title: s.level(Level.advanced),
            subtitle: s.obAdvancedSub,
            selected: _level == Level.advanced,
            onTap: () => setState(() => _level = Level.advanced),
          ),
        ];
      default:
        title = s.obUnitTitle;
        body = s.obUnitBody;
        hint = s.obUnitHint;
        options = [
          _OptionCard(
            icon: Icons.scale_outlined,
            title: 'kg',
            subtitle: s.kilograms,
            selected: _unit == WeightUnit.kg,
            onTap: () => setState(() => _unit = WeightUnit.kg),
          ),
          _OptionCard(
            icon: Icons.scale_outlined,
            title: 'lb',
            subtitle: s.pounds,
            selected: _unit == WeightUnit.lb,
            onTap: () => setState(() => _unit = WeightUnit.lb),
          ),
        ];
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        for (var i = 0; i < 3; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            child: Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: i <= _step
                                    ? AppColors.accent
                                    : AppColors.line,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _skip,
                    child: Text(
                      s.skip,
                      style: AppText.inter(
                        14,
                        weight: FontWeight.w600,
                        color: AppColors.textSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                children: [
                  Text(
                    s.stepOf(_step + 1),
                    style: AppText.inter(
                      13,
                      weight: FontWeight.w600,
                      color: AppColors.textSoft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: AppText.grotesk(
                      32,
                      letterSpacing: -0.8,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    body,
                    style: AppText.inter(
                      15,
                      color: AppColors.textSoft,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 28),
                  for (final o in options)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: o,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PrimaryButton(
                    label: _step < 2 ? s.continueLabel : s.startSpinning,
                    onPressed: _next,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    hint,
                    textAlign: TextAlign.center,
                    style: AppText.inter(12, color: AppColors.textFaint),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Panel(
        onTap: onTap,
        borderColor: selected ? AppColors.accent : AppColors.line,
        borderWidth: selected ? 1.5 : 1,
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: selected ? AppColors.accent : AppColors.surface2,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                size: 26,
                color: selected ? AppColors.onAccent : AppColors.text,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppText.inter(17, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppText.inter(14, color: AppColors.textSoft),
                  ),
                ],
              ),
            ),
            if (selected) const Icon(Icons.check, color: AppColors.accent),
          ],
        ),
      ),
    );
  }
}
