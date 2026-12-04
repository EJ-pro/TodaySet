import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/injury.dart';
import '../../l10n/strings.dart';

/// Reads "72.5" or "72,5". Null for empty or invalid text, or outside [min]–[max].
double? parseNumber(String text, {double min = 0, double max = 1e6}) {
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  if (v == null || v < min || v > max) return null;
  return v;
}

/// Profile fields being edited (text as typed).
class ProfileDraft {
  ProfileDraft({
    this.weight = '',
    this.height = '',
    this.birthYear = '',
    this.sex,
  });

  String weight;
  String height;
  String birthYear;
  Sex? sex;
}

/// Injury choice being edited.
class InjuryDraft {
  InjuryDraft({Set<InjuryArea>? areas, this.note = ''})
    : areas = areas ?? <InjuryArea>{};

  final Set<InjuryArea> areas;
  String note;
}

InputDecoration fieldDecoration(String label, {String? hint, String? suffix}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: c, width: w),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    suffixText: suffix,
    labelStyle: AppText.inter(14, color: AppColors.textSoft),
    hintStyle: AppText.inter(14, color: AppColors.textDim),
    suffixStyle: AppText.inter(14, color: AppColors.textSoft),
    filled: true,
    fillColor: AppColors.surface,
    enabledBorder: border(AppColors.line),
    focusedBorder: border(AppColors.accent, 1.5),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );
}

/// Weight (optional), height, birth year and sex.
class ProfileForm extends StatefulWidget {
  const ProfileForm({
    super.key,
    required this.draft,
    required this.unitLabel,
    this.showWeight = true,
    this.onChanged,
  });

  final ProfileDraft draft;
  final String unitLabel;
  final bool showWeight;
  final VoidCallback? onChanged;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final TextEditingController _weight = TextEditingController(
    text: widget.draft.weight,
  );

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  void _changed() => widget.onChanged?.call();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final decimal = [
      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showWeight) ...[
          TextField(
            controller: _weight,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: decimal,
            style: AppText.inter(16),
            decoration: fieldDecoration(
              s.bodyWeight,
              suffix: widget.unitLabel,
            ),
            onChanged: (v) {
              widget.draft.weight = v;
              _changed();
            },
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: WheelField(
                label: s.heightLabel,
                suffix: 'cm',
                value: widget.draft.height,
                min: 100,
                max: 230,
                initial: 170,
                onChanged: (v) {
                  setState(() => widget.draft.height = v);
                  _changed();
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: WheelField(
                label: s.birthYearLabel,
                value: widget.draft.birthYear,
                min: DateTime.now().year - 90,
                max: DateTime.now().year - 10,
                initial: 1995,
                onChanged: (v) {
                  setState(() => widget.draft.birthYear = v);
                  _changed();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          s.sexLabel,
          style: AppText.inter(13, weight: FontWeight.w600, color: AppColors.textSoft),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final x in Sex.values)
              ChoicePill(
                label: s.sexName(x),
                selected: widget.draft.sex == x,
                onTap: () {
                  setState(() {
                    widget.draft.sex = widget.draft.sex == x ? null : x;
                  });
                  _changed();
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// Injury areas as pills plus a free-text note. Areas found in the note are
/// listed so the user sees what will be avoided.
class InjuryPicker extends StatefulWidget {
  const InjuryPicker({super.key, required this.draft, this.onChanged});

  final InjuryDraft draft;
  final VoidCallback? onChanged;

  @override
  State<InjuryPicker> createState() => _InjuryPickerState();
}

class _InjuryPickerState extends State<InjuryPicker> {
  late final TextEditingController _note = TextEditingController(
    text: widget.draft.note,
  );

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final fromText = areasInText(widget.draft.note).difference(
      widget.draft.areas,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final a in InjuryArea.values)
              ChoicePill(
                label: s.injuryArea(a),
                selected: widget.draft.areas.contains(a),
                onTap: () {
                  setState(() {
                    if (!widget.draft.areas.remove(a)) widget.draft.areas.add(a);
                  });
                  widget.onChanged?.call();
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _note,
          maxLines: 2,
          maxLength: 120,
          style: AppText.inter(15),
          decoration: fieldDecoration(s.injuryNoteLabel, hint: s.injuryNoteHint),
          onChanged: (v) {
            setState(() => widget.draft.note = v);
            widget.onChanged?.call();
          },
        ),
        if (fromText.isNotEmpty)
          Text(
            s.detectedAreas(fromText),
            style: AppText.inter(13, color: AppColors.accent),
          ),
      ],
    );
  }
}

/// Small selectable pill (sex, injury areas).
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: SizedBox(
        height: 44,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            gradient: selected ? AppColors.fillGradient : null,
            color: selected ? null : AppColors.surface,
            shape: StadiumBorder(
              side: selected
                  ? BorderSide.none
                  : const BorderSide(color: AppColors.line),
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    style: AppText.inter(
                      14,
                      weight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AppColors.onAccent : AppColors.text,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A field that opens a scroll wheel instead of the keyboard (height, birth
/// year). [value] is the draft text: empty means not set.
class WheelField extends StatelessWidget {
  const WheelField({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.initial,
    required this.onChanged,
    this.suffix,
  });

  final String label;
  final String value;
  final int min;
  final int max;

  /// Where the wheel starts when nothing is set yet.
  final int initial;
  final String? suffix;

  /// Gets the new text, or '' when cleared.
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final current = double.tryParse(value.replaceAll(',', '.'))?.round();
    return Semantics(
      button: true,
      label: label,
      value: current?.toString() ?? s.notSet,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final pick = await showWheelPicker(
            context,
            title: label,
            suffix: suffix,
            min: min,
            max: max,
            selected: current ?? initial,
            canClear: current != null,
          );
          if (pick == null) return;
          onChanged(pick.value?.toString() ?? '');
        },
        child: InputDecorator(
          isEmpty: current == null,
          decoration: fieldDecoration(
            label,
            hint: s.pickerSelect,
            suffix: suffix,
          ).copyWith(
            suffixIcon: const Icon(
              Icons.unfold_more,
              size: 20,
              color: AppColors.textSoft,
            ),
          ),
          child: Text(current?.toString() ?? '', style: AppText.inter(16)),
        ),
      ),
    );
  }
}

/// Result of [showWheelPicker]: [value] null means "cleared".
class WheelPick {
  const WheelPick(this.value);
  final int? value;
}

/// Bottom sheet with a number wheel. Null when dismissed.
Future<WheelPick?> showWheelPicker(
  BuildContext context, {
  required String title,
  required int min,
  required int max,
  required int selected,
  String? suffix,
  bool canClear = false,
}) {
  // Keep an out-of-range saved value pickable.
  final lo = selected < min ? selected : min;
  final hi = selected > max ? selected : max;
  var index = selected.clamp(lo, hi) - lo;
  // Not disposed: the sheet still builds the wheel while it animates out.
  final controller = FixedExtentScrollController(initialItem: index);
  return showAppSheet<WheelPick>(context, (sheetContext) {
    final s = S.of(sheetContext);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          const SizedBox(height: 12),
          Text(title, style: AppText.grotesk(20)),
          const SizedBox(height: 8),
          SizedBox(
            height: 220,
            child: CupertinoPicker(
              scrollController: controller,
              itemExtent: 44,
              magnification: 1.1,
              useMagnifier: true,
              selectionOverlay: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onSelectedItemChanged: (i) {
                index = i;
                HapticFeedback.selectionClick();
              },
              children: [
                for (var v = lo; v <= hi; v++)
                  Center(
                    child: Text(
                      suffix == null ? '$v' : '$v $suffix',
                      style: AppText.inter(20, weight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (canClear) ...[
                Expanded(
                  child: SecondaryButton(
                    label: s.pickerClear,
                    height: 52,
                    onPressed: () =>
                        Navigator.of(sheetContext).pop(const WheelPick(null)),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 2,
                child: PrimaryButton(
                  label: s.pickerDone,
                  height: 52,
                  onPressed: () =>
                      Navigator.of(sheetContext).pop(WheelPick(lo + index)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  });
}
