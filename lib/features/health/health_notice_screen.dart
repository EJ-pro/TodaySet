import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';

/// Health notice. Shown before anything else until accepted (and again
/// whenever [AppState.healthNoticeVersion] goes up), and readable from Me.
class HealthNoticeScreen extends StatelessWidget {
  const HealthNoticeScreen({super.key, this.readOnly = false});

  /// Opened from Me: back button, no accept button.
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final points = [
      (Icons.medical_services_outlined, s.healthDoctor),
      (Icons.swap_horiz, s.healthSkip),
      (Icons.fitness_center, s.healthForm),
      (Icons.pan_tool_outlined, s.healthStop),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (readOnly)
              SizedBox(
                height: 56,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: s.back,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Text(
                      s.healthNotice,
                      style: AppText.inter(16, weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, readOnly ? 4 : 32, 20, 16),
                children: [
                  if (!readOnly) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.surface2,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.favorite_border,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  Text(
                    s.healthTitle,
                    style: AppText.grotesk(
                      30,
                      letterSpacing: -0.8,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.healthIntro,
                    style: AppText.inter(
                      15,
                      color: AppColors.textSoft,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Panel(
                    child: Column(
                      children: [
                        for (var i = 0; i < points.length; i++) ...[
                          if (i > 0)
                            const Divider(height: 24, color: AppColors.line),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                points[i].$1,
                                size: 22,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  points[i].$2,
                                  style: AppText.inter(15, height: 1.45),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!readOnly)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PrimaryButton(
                      label: s.healthAgree,
                      onPressed: () =>
                          AppScope.read(context).acceptHealthNotice(),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.healthFoot,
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
