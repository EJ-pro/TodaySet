import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../auth/auth_service.dart';
import '../../ads/ads.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../domain/training_stats.dart';
import '../../l10n/strings.dart';
import '../../purchase/plus.dart';
import '../../state/app_state.dart';
import '../../sync/sync_controller.dart';
import '../health/health_notice_screen.dart';
import '../plus/plus_screen.dart';
import '../profile/body_screen.dart';
import '../profile/health_sync_sheet.dart';
import '../profile/injury_screen.dart';

/// S09 Me and settings.
class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final settings = state.settings;
    final auth = AuthScope.of(context);
    final account = auth?.user;
    final sync = SyncScope.of(context);
    final ads = AdsScope.of(context);
    final plusUntil = PlusScope.of(context)?.until;

    Future<void> signOut() async {
      // A last push first, so the question can say what would be lost.
      final pending = sync == null ? 0 : await sync.prepareSignOut();
      if (!context.mounted) return;
      final healthOnlyHere =
          sync != null &&
          !sync.healthSync &&
          (state.currentWeightKg != null || state.activeInjuries.isNotEmpty);
      final ok = await confirmAction(
        context,
        title: s.signOutTitle,
        body: [
          s.signOutBody,
          if (pending > 0) s.signOutPending(pending),
          if (healthOnlyHere) s.signOutHealthLocal,
        ].join('\n\n'),
        confirm: s.signOut,
        cancel: s.cancel,
      );
      if (!ok || !context.mounted) return;
      try {
        await auth!.signOut();
        // The next account on this phone starts empty.
        await sync?.clearLocal();
      } catch (e) {
        debugPrint('TodaySet: sign-out failed: $e');
        if (context.mounted) showToast(context, s.actionFailed);
      }
    }

    String backupValue() {
      final c = sync!;
      final last = c.lastSynced;
      return switch (c.status) {
        SyncStatus.syncing => s.backupSyncing,
        SyncStatus.failed => s.backupFailed,
        SyncStatus.idle => last == null ? s.backupWaiting : s.backupAt(last),
      };
    }

    Future<void> deleteAccount() async {
      final ok = await confirmAction(
        context,
        title: s.deleteAccountTitle,
        body: s.deleteAccountBody,
        confirm: s.delete,
        cancel: s.cancel,
      );
      if (!ok || !context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      try {
        await auth!.deleteAccount();
        await sync?.clearLocal();
        messenger.showSnackBar(SnackBar(content: Text(s.accountDeleted)));
      } catch (e) {
        debugPrint('TodaySet: account deletion failed: $e');
        if (context.mounted) showToast(context, s.actionFailed);
      }
    }

    Widget stat(String value, String label, {Color color = AppColors.text}) =>
        Expanded(
          child: Panel(
            radius: 16,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: AppText.grotesk(22, color: color)),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: AppText.inter(12, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
        );

    Future<void> pickEquipment() async {
      final v = await _pick<EquipmentAccess>(context, s.equipmentLabel, {
        for (final a in EquipmentAccess.values) a: s.access(a),
      }, settings.access);
      if (v != null) state.updateSettings(settings.copyWith(access: v));
    }

    Future<void> pickLevel() async {
      final v = await _pick<Level>(context, s.levelLabel, {
        for (final l in Level.values) l: s.level(l),
      }, settings.level);
      if (v != null) state.updateSettings(settings.copyWith(level: v));
    }

    Future<void> pickUnit() async {
      final v = await _pick<WeightUnit>(context, s.units, {
        WeightUnit.kg: s.unitKg,
        WeightUnit.lb: s.unitLb,
      }, state.unit);
      if (v != null) state.setUnit(v);
    }

    Future<void> pickLanguage() async {
      final v = await _pick<AppLanguageChoice>(context, s.language, {
        for (final c in AppLanguageChoice.values) c: s.languageName(c),
      }, state.language);
      if (v != null) state.setLanguage(v);
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          SizedBox(
            height: 44,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                s.me,
                style: AppText.grotesk(28, letterSpacing: -0.6),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              stat('${state.streak}', s.dayStreak, color: AppColors.streak),
              const SizedBox(width: 8),
              stat('${state.sessions.length}', s.workouts),
              const SizedBox(width: 8),
              stat(
                '${TrainingStats(state.sessions, now: DateTime.now()).longestStreak}',
                s.bestStreak,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Material(
            color: AppColors.accentFill,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (_) => const PlusScreen(),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.plusTitle,
                            style: AppText.inter(
                              15,
                              weight: FontWeight.w700,
                              color: AppColors.onAccent,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            plusUntil != null
                                ? '${s.plusActiveTitle} · ${s.plusActiveUntil(plusUntil.toLocal())}'
                                : s.plusSub,
                            style: AppText.inter(13, color: AppColors.onAccent),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.onAccent),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _GroupLabel(s.training),
          _Group(
            children: [
              _Row(
                label: s.profileAndBody,
                value: state.currentWeightKg == null
                    ? s.notSet
                    : '${weightIn(state.currentWeightKg!, state.unit)} ${state.unitLabel}',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const BodyScreen()),
                ),
              ),
              _Row(
                label: s.injuriesLabel,
                value: state.activeInjuries.isEmpty
                    ? s.noInjuries
                    : s.injuryAreaCount(state.activeInjuries.length),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const InjuryScreen()),
                ),
              ),
              _Row(
                label: s.equipmentLabel,
                value: s.access(settings.access),
                onTap: pickEquipment,
              ),
              _Row(
                label: s.levelLabel,
                value: s.level(settings.level),
                onTap: pickLevel,
              ),
              _Row(label: s.units, value: state.unitLabel, onTap: pickUnit),
              _Row(
                label: s.hiddenExercises,
                value: '${state.excluded.length}',
                onTap: () =>
                    showAppSheet<void>(context, (_) => const _HiddenSheet()),
              ),
            ],
          ),
          if (account != null) ...[
            const SizedBox(height: 16),
            _GroupLabel(s.account),
            _Group(
              children: [
                _Row(
                  label: s.signedInAs,
                  value: s.accountValue(account.provider, account.email),
                  onTap: () {},
                ),
                if (sync != null) ...[
                  _Row(
                    label: s.backupLabel,
                    value: backupValue(),
                    onTap: () => sync.syncNow(),
                  ),
                  _Row(
                    label: s.healthBackup,
                    value: sync.healthSync ? s.onLabel : s.offLabel,
                    onTap: () => showHealthSyncSheet(context),
                  ),
                ],
                _Row(label: s.signOut, value: '', onTap: signOut),
                _Row(label: s.deleteAccount, value: '', onTap: deleteAccount),
              ],
            ),
          ],
          const SizedBox(height: 16),
          _GroupLabel(s.app),
          _Group(
            children: [
              // Required where Google's consent form applies (EEA, UK, CH).
              if (ads != null && ads.privacyOptionsRequired)
                _Row(
                  label: s.adPrivacyOptions,
                  value: '',
                  onTap: () => ads.showPrivacyOptions(),
                ),
              _Row(
                label: s.language,
                value: s.languageName(state.language),
                onTap: pickLanguage,
              ),
              _Row(
                label: s.healthNotice,
                value: '',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const HealthNoticeScreen(readOnly: true),
                  ),
                ),
              ),
              _Row(
                label: s.legal,
                value: '',
                onTap: () => showToast(context, s.legalSoon),
              ),
              // Required by the RepDB free-tier license: a visible credit link.
              _Row(
                label: s.credits,
                value: s.creditsValue,
                onTap: () async {
                  final ok = await launchUrl(Uri.parse('https://repdb.co'), mode: LaunchMode.externalApplication);
                  if (!ok && context.mounted) showToast(context, s.linkFailed);
                },
              ),
              _Row(
                label: s.videoCredits,
                value: s.videoCreditsValue,
                onTap: () async {
                  final ok = await launchUrl(Uri.parse('https://www.gymvisual.com'), mode: LaunchMode.externalApplication);
                  if (!ok && context.mounted) showToast(context, s.linkFailed);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<T?> _pick<T>(
  BuildContext context,
  String title,
  Map<T, String> options,
  T current,
) {
  return showAppSheet<T>(
    context,
    (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 18),
            Text(title, style: AppText.grotesk(22)),
            const SizedBox(height: 12),
            for (final entry in options.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  color: AppColors.surface2,
                  radius: 16,
                  borderColor: entry.key == current
                      ? AppColors.accent
                      : AppColors.line,
                  borderWidth: entry.key == current ? 1.5 : 1,
                  onTap: () => Navigator.of(sheetContext).pop(entry.key),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.value,
                          style: AppText.inter(15, weight: FontWeight.w600),
                        ),
                      ),
                      if (entry.key == current)
                        const Icon(Icons.check, color: AppColors.accent),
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

class _HiddenSheet extends StatelessWidget {
  const _HiddenSheet();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = S.of(context);
    final hidden = state.engine.exercises
        .where((e) => state.excluded.contains(e.id))
        .toList();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 18),
            Text(s.hiddenExercises, style: AppText.grotesk(22)),
            const SizedBox(height: 6),
            Text(
              s.hiddenBody,
              style: AppText.inter(14, color: AppColors.textSoft),
            ),
            const SizedBox(height: 12),
            if (hidden.isEmpty)
              Text(
                s.hiddenEmpty,
                style: AppText.inter(14, color: AppColors.textSoft),
              ),
            for (final e in hidden)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  color: AppColors.surface2,
                  radius: 16,
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.name(e),
                          style: AppText.inter(15, weight: FontWeight.w600),
                        ),
                      ),
                      TextButton(
                        onPressed: () => state.setExcluded(e, false),
                        child: Text(
                          s.showAgain,
                          style: AppText.inter(
                            14,
                            weight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        text,
        style: AppText.inter(
          12,
          weight: FontWeight.w600,
          color: AppColors.textFaint,
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppColors.surface2),
            children.elementAt(i),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: Text(label, style: AppText.inter(15))),
                Text(
                  value.isEmpty ? '›' : '$value ›',
                  style: AppText.inter(15, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
