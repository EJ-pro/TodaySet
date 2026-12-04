import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import 'profile_widgets.dart';

/// Me › Injuries: areas plus a free-text note. Exercises that load an
/// injured area stay out of draws; the count below shows how many.
class InjuryScreen extends StatefulWidget {
  const InjuryScreen({super.key});

  @override
  State<InjuryScreen> createState() => _InjuryScreenState();
}

class _InjuryScreenState extends State<InjuryScreen> {
  late InjuryDraft _draft;
  String _saved = '';
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    final state = AppScope.read(context);
    _draft = InjuryDraft(areas: {...state.injuries}, note: state.injuryNote);
    _saved = _key;
    _ready = true;
  }

  String get _key => [
    ...(_draft.areas.map((a) => a.name).toList()..sort()),
    _draft.note.trim(),
  ].join('|');

  bool get _dirty => _key != _saved;

  void _save() {
    final state = AppScope.read(context);
    state.setInjuries({..._draft.areas}, _draft.note);
    setState(() => _saved = _key);
    showToast(context, S.of(context).injuriesSaved);
  }

  Future<void> _leave() async {
    final navigator = Navigator.of(context);
    if (_dirty) {
      final s = S.of(context);
      final ok = await confirmAction(
        context,
        title: s.discardTitle,
        body: s.discardBody,
        confirm: s.leave,
        cancel: s.keepEditing,
      );
      if (!ok || !mounted) return;
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final blocked = state.injuryBlocked.length;
    final (before, count, after) = s.injuryBlockedParts(blocked);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            s.injuriesLabel,
            style: AppText.inter(16, weight: FontWeight.w600),
          ),
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            32 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          children: [
            Text(
              s.obInjuryBody,
              style: AppText.inter(14, color: AppColors.textSoft),
            ),
            const SizedBox(height: 16),
            InjuryPicker(draft: _draft, onChanged: () => setState(() {})),
            const SizedBox(height: 8),
            // What's saved now (updates on save, after the toast).
            if (state.activeInjuries.isEmpty)
              Text(
                s.noInjuries,
                style: AppText.inter(14, color: AppColors.textSoft),
              )
            else
              Text.rich(
                TextSpan(
                  style: AppText.inter(14, color: AppColors.textSoft),
                  children: [
                    TextSpan(text: before),
                    TextSpan(
                      text: count,
                      style: AppText.inter(
                        14,
                        weight: FontWeight.w700,
                        color: AppColors.accent,
                      ),
                    ),
                    TextSpan(text: after),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: s.save,
              height: 52,
              onPressed: _dirty ? _save : null,
            ),
            const SizedBox(height: 12),
            Text(
              s.obInjuryHint,
              style: AppText.inter(12, color: AppColors.textFaint),
            ),
          ],
        ),
      ),
    );
  }
}
