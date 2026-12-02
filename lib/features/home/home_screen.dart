import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../../state/app_state.dart';
import '../result/result_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.settings;
    final theme = Theme.of(context);
    final available = state.engine.eligible(s).length;

    void update(DrawSettings next) => state.updateSettings(next);

    void togglePart(BodyPart part, bool on) {
      final next = {...s.parts};
      if (on) {
        next.add(part);
      } else {
        next.remove(part);
      }
      update(s.copyWith(parts: next));
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            Text(
              'TodaySet',
              style: theme.textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              "Spin today's workout",
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 32),
            const _SectionTitle('Body parts'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All random'),
                  selected: s.allRandom,
                  onSelected: (_) => update(s.copyWith(parts: {})),
                ),
                for (final part in BodyPart.values)
                  FilterChip(
                    label: Text(part.label),
                    selected: s.parts.contains(part),
                    onSelected: (on) => togglePart(part, on),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            const _SectionTitle('How many exercises'),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: 'Fewer',
                  onPressed: s.count > DrawSettings.minCount
                      ? () => update(s.copyWith(count: s.count - 1))
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: Text(
                    '${s.count}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'More',
                  onPressed: s.count < DrawSettings.maxCount
                      ? () => update(s.copyWith(count: s.count + 1))
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 28),
            const _SectionTitle('Equipment'),
            SegmentedButton<EquipmentAccess>(
              segments: [
                for (final a in EquipmentAccess.values)
                  ButtonSegment(value: a, label: Text(a.label)),
              ],
              selected: {s.access},
              onSelectionChanged: (v) => update(s.copyWith(access: v.first)),
            ),
            const SizedBox(height: 20),
            const _SectionTitle('Level'),
            SegmentedButton<Level>(
              segments: [
                for (final l in Level.values)
                  ButtonSegment(value: l, label: Text(l.label)),
              ],
              selected: {s.level},
              onSelectionChanged: (v) => update(s.copyWith(level: v.first)),
            ),
            const SizedBox(height: 36),
            FilledButton.icon(
              onPressed: available == 0
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ResultScreen(),
                        ),
                      ),
              icon: const Icon(Icons.casino_outlined),
              label: const Text('Spin'),
            ),
            if (available < s.count) ...[
              const SizedBox(height: 10),
              Text(
                available == 0
                    ? 'No exercises match these settings.'
                    : 'Only $available exercises match these settings.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
