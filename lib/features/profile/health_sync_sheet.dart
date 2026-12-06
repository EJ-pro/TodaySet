import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/strings.dart';
import '../../sync/sync_controller.dart';

/// Separate consent for backing up body weight and injuries (health data,
/// 개인정보 보호법 23조): what, why, where, how long, and that saying no is
/// fine. Off by default; turning it off deletes the server copies.
Future<void> showHealthSyncSheet(BuildContext context) async {
  final sync = SyncScope.read(context);
  if (sync == null) return;
  final s = S.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final turnOn = await showAppSheet<bool>(
    context,
    (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            const SizedBox(height: 12),
            Text(s.healthSyncTitle, style: AppText.grotesk(20)),
            const SizedBox(height: 12),
            Text(
              s.healthSyncBody,
              style: AppText.inter(14, color: AppColors.textSoft),
            ),
            const SizedBox(height: 20),
            if (sync.healthSync) ...[
              PrimaryButton(
                label: s.healthSyncKeepOn,
                height: 52,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
              const SizedBox(height: 10),
              SecondaryButton(
                label: s.healthSyncTurnOff,
                height: 48,
                onPressed: () => Navigator.of(sheetContext).pop(false),
              ),
            ] else ...[
              PrimaryButton(
                label: s.healthSyncAgree,
                height: 52,
                onPressed: () => Navigator.of(sheetContext).pop(true),
              ),
              const SizedBox(height: 10),
              SecondaryButton(
                label: s.healthSyncKeepLocal,
                height: 48,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ],
        ),
      ),
    ),
  );
  if (turnOn == null) return;
  try {
    await sync.setHealthSync(turnOn);
    messenger.showSnackBar(
      SnackBar(
        content: Text(turnOn ? s.healthSyncOnDone : s.healthSyncOffDone),
      ),
    );
  } catch (e) {
    debugPrint('TodaySet: health sync change failed: $e');
    messenger.showSnackBar(SnackBar(content: Text(s.networkNeeded)));
  }
}
