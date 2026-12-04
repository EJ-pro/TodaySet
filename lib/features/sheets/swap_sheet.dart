import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';

/// Sheet C: replace one exercise when the machine is taken.
/// Pops with the chosen [Exercise]. Does not use a respin.
class SwapSheet extends StatefulWidget {
  const SwapSheet({super.key, required this.current, required this.workout});

  final Exercise current;
  final List<Exercise> workout;

  @override
  State<SwapSheet> createState() => _SwapSheetState();
}

class _SwapSheetState extends State<SwapSheet> {
  final Random _random = Random();
  final Set<String> _shown = {};
  List<Exercise> _options = [];
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    _options = _compute();
  }

  void _load() {
    final options = _compute();
    setState(() {
      _options = options;
      _selected = 0;
    });
  }

  List<Exercise> _compute() {
    final state = AppScope.read(context);
    var options = state.engine.swapCandidates(
      widget.current,
      widget.workout,
      state.settings,
      random: _random,
      excluded: state.drawExcluded,
      skip: _shown,
    );
    if (options.isEmpty && _shown.isNotEmpty) {
      // Went through everything once: start over.
      _shown.clear();
      options = state.engine.swapCandidates(
        widget.current,
        widget.workout,
        state.settings,
        random: _random,
        excluded: state.drawExcluded,
      );
    }
    _shown.addAll(options.map((e) => e.id));
    return options;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final chosen = _options.isEmpty ? null : _options.elementAt(_selected);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 20),
            Text(s.swapTitle, style: AppText.grotesk(22, letterSpacing: -0.4)),
            const SizedBox(height: 6),
            Text(
              s.swapBody(s.name(widget.current)),
              style: AppText.inter(14, color: AppColors.textSoft, height: 1.45),
            ),
            const SizedBox(height: 14),
            if (_options.isEmpty)
              Panel(
                color: AppColors.surface2,
                child: Text(
                  s.noSwap(widget.current.part),
                  style: AppText.inter(14, color: AppColors.textSoft),
                ),
              ),
            for (var i = 0; i < _options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  onTap: () => setState(() => _selected = i),
                  color: AppColors.surface2,
                  radius: 18,
                  padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
                  borderColor: i == _selected
                      ? AppColors.accent
                      : AppColors.line,
                  borderWidth: i == _selected ? 1.5 : 1,
                  child: Row(
                    children: [
                      ExerciseMedia(
                        exercise: _options.elementAt(i),
                        width: 56,
                        height: 56,
                        radius: 12,
                        color: AppColors.surface,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.name(_options.elementAt(i)),
                              style: AppText.inter(15, weight: FontWeight.w600),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${s.equipment(_options.elementAt(i).equipment)} · ${s.setsReps(_options.elementAt(i))}',
                              style: AppText.inter(
                                13,
                                color: AppColors.textSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        i == _selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: i == _selected
                            ? AppColors.accent
                            : AppColors.textDim,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  flex: 10,
                  child: SecondaryButton(
                    height: 52,
                    label: s.showOthers,
                    onPressed: _load,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 13,
                  child: PrimaryButton(
                    height: 52,
                    label: chosen == null ? s.swap : s.swapTo(s.name(chosen)),
                    onPressed: chosen == null
                        ? null
                        : () => Navigator.of(context).pop(chosen),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
