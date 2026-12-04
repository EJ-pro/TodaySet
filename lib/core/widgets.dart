import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../domain/models.dart';
import 'theme.dart';

/// Rounded dark card used across screens.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.surface,
    this.borderColor = AppColors.line,
    this.borderWidth = 1,
    this.radius = 20,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor, width: borderWidth),
    );
    return Material(
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Coral gradient button with a soft glow.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 56,
    this.textStyle,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = enabled ? AppColors.onAccent : AppColors.textDim;
    final radius = BorderRadius.circular(18);
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: enabled ? AppColors.fillGradient : null,
          color: enabled ? null : AppColors.surface2,
          borderRadius: radius,
          boxShadow: enabled ? AppColors.glow : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 22, color: fg),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            (textStyle ??
                                    AppText.inter(16, weight: FontWeight.w700))
                                .copyWith(color: fg),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlined button.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fg = onPressed != null ? AppColors.text : AppColors.textDim;
    return SizedBox(
      height: height,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.lineStrong),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.inter(
                        15,
                        weight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small rounded square icon button (44x44).
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Material(
          color: filled ? AppColors.accentFill : AppColors.surface2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: filled
                ? BorderSide.none
                : const BorderSide(color: AppColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Icon(
              icon,
              size: 20,
              color: filled ? AppColors.onAccent : AppColors.textSoft,
            ),
          ),
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(
    this.text, {
    super.key,
    this.background = AppColors.surface2,
    this.color = AppColors.text,
  });

  final String text;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: AppText.inter(12, weight: FontWeight.w600, color: color),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.inter(
        13,
        weight: FontWeight.w600,
        color: AppColors.textSoft,
      ),
    );
  }
}

/// Still frame of the exercise for lists and cards.
class ExerciseMedia extends StatelessWidget {
  const ExerciseMedia({
    super.key,
    required this.exercise,
    this.width,
    this.height,
    this.radius = 14,
    this.color = AppColors.surface2,
  });

  final Exercise exercise;
  final double? width;
  final double? height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: color,
      alignment: Alignment.center,
      child: const Icon(
        Icons.fitness_center,
        size: 20,
        color: AppColors.textDim,
      ),
    );
    final thumb = exercise.thumb;
    if (thumb == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: placeholder,
      );
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);
    // Decode at the size shown, not the full image. `width` may be
    // double.infinity (fill the cell), so take the laid-out width then.
    return LayoutBuilder(
      builder: (context, box) {
        final w = width != null && width!.isFinite ? width! : box.maxWidth;
        final image = Image.asset(
          thumb,
          width: width,
          height: height,
          cacheWidth: w.isFinite && w > 0 ? (w * dpr).round() : null,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stack) => placeholder,
        );
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          // Gym visual stills are transparent: give them their dark frame.
          child: exercise.video == null
              ? image
              : ColoredBox(color: ExerciseFigure.videoBackground, child: image),
        );
      },
    );
  }
}

/// Exercise illustration.
/// - With a video (Gym visual): plays it muted on a loop.
/// - Otherwise, with a start and an end image (RepDB): switches between them.
/// - One image, or "reduce motion" on: shows it still.
/// RepDB and Gym visual are credited in Me.
class ExerciseFigure extends StatefulWidget {
  const ExerciseFigure({
    super.key,
    required this.exercise,
    this.height = 196,
    this.radius = 20,
  });

  final Exercise exercise;
  final double height;
  final double radius;

  /// Background of the RepDB flat illustrations, so the frame around a
  /// square image blends in.
  static const Color background = Color(0xFFD9EFFC);

  /// Background baked into the Gym visual videos (tools/build_gymvisual.py),
  /// and behind their transparent stills.
  static const Color videoBackground = Color(0xFF22222A);

  /// Background for this exercise's media.
  static Color backgroundFor(Exercise e) =>
      e.video != null ? videoBackground : background;

  /// Time on each image.
  static const Duration hold = Duration(milliseconds: 1100);

  @override
  State<ExerciseFigure> createState() => _ExerciseFigureState();
}

class _ExerciseFigureState extends State<ExerciseFigure> {
  Timer? _timer;
  int _frame = 0;
  VideoPlayerController? _video;
  bool _videoReady = false;

  @override
  void didUpdateWidget(ExerciseFigure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _frame = 0;
      _start();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) == true;

  void _start() {
    _timer?.cancel();
    _timer = null;
    final path = widget.exercise.video;
    if (path != null && !_still) {
      if (_video?.dataSource != path) _openVideo(path);
      return;
    }
    _closeVideo();
    if (widget.exercise.images.length < 2 || _still) return;
    _timer = Timer.periodic(ExerciseFigure.hold, (_) {
      if (mounted) {
        setState(() => _frame = (_frame + 1) % widget.exercise.images.length);
      }
    });
  }

  Future<void> _openVideo(String path) async {
    _closeVideo();
    final controller = VideoPlayerController.asset(
      path,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _video = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      if (!mounted || _video != controller) return;
      await controller.play();
      if (mounted && _video == controller) setState(() => _videoReady = true);
    } catch (_) {
      // No video support (tests, odd devices): the stills stay up.
      if (_video == controller) {
        _video = null;
        _videoReady = false;
      }
      controller.dispose();
    }
  }

  void _closeVideo() {
    final old = _video;
    _video = null;
    _videoReady = false;
    old?.dispose();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _closeVideo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise;
    final images = e.images;
    final placeholder = Center(
      child: Icon(
        Icons.fitness_center,
        size: 28,
        color: AppColors.textDim.withValues(alpha: 0.6),
      ),
    );
    final cache = (widget.height * MediaQuery.devicePixelRatioOf(context)).round();
    final video = _video;
    final Widget content;
    if (video != null && _videoReady) {
      content = Center(
        child: AspectRatio(
          aspectRatio: video.value.aspectRatio,
          child: VideoPlayer(video),
        ),
      );
    } else if (images.isEmpty) {
      content = placeholder;
    } else {
      content = Stack(
        fit: StackFit.expand,
        children: [
          // All frames stay decoded; only the opacity changes, so
          // switching never flickers.
          for (var i = 0; i < images.length; i++)
            AnimatedOpacity(
              opacity: i == _frame ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: Padding(
                padding: EdgeInsets.all(e.video != null ? 12 : 0),
                child: Image.asset(
                  images[i],
                  fit: BoxFit.contain,
                  cacheHeight: cache,
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stack) => placeholder,
                ),
              ),
            ),
        ],
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        width: double.infinity,
        height: widget.height,
        child: ColoredBox(
          color: ExerciseFigure.backgroundFor(e),
          child: content,
        ),
      ),
    );
  }
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 5,
        decoration: BoxDecoration(
          color: AppColors.lineStrong,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}

/// Opens one of the shared bottom sheets with the app's look.
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      side: BorderSide(color: AppColors.line),
    ),
    // Keep sheet content above the system navigation bar (3-button nav).
    builder: (context) => SafeArea(top: false, child: builder(context)),
  );
}

/// Asks before a step that loses work or cannot be undone.
/// Returns true only when the person taps [confirm].
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  String? body,
  required String confirm,
  required String cancel,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(title, style: AppText.grotesk(20)),
      content: body == null
          ? null
          : Text(body, style: AppText.inter(15, color: AppColors.textSoft)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(
            cancel,
            style: AppText.inter(15, color: AppColors.textSoft),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(
            confirm,
            style: AppText.inter(
              15,
              weight: FontWeight.w700,
              color: AppColors.accent,
            ),
          ),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
