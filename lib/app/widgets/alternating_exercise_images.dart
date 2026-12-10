import 'dart:async';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/app/theme/app_colors.dart';
import 'package:my_bodybuilding_program/app/theme/app_tokens.dart';
import 'package:my_bodybuilding_program/app/widgets/exercise_image.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';

/// The start and end images of an exercise, alternating: each one shows for
/// [period], with a [fade] crossfade between them. Tap pauses or resumes
/// (a small pause glyph shows while paused); a horizontal swipe shows the
/// other image and pauses. With reduce motion on, both images sit side by
/// side, still. An exercise with one image (or none) shows it still.
class AlternatingExerciseImages extends StatefulWidget {
  const new({
    required this.exercise,
    this.radius = AppRadius.md,
    this.labelSize = 9,
    this.period = const Duration(seconds: 1),
    this.fade = const Duration(milliseconds: 300),
    super.key,
  });

  final Exercise? exercise;

  /// Corner radius of a user photo or placeholder.
  final double radius;

  /// Font size of the muscle label on the placeholder.
  final double labelSize;
  final Duration period;
  final Duration fade;

  @override
  State<AlternatingExerciseImages> createState() =>
      _AlternatingExerciseImagesState();
}

class _AlternatingExerciseImagesState extends State<AlternatingExerciseImages> {
  Timer? _timer;
  int _index = 0;
  bool _paused = false;

  List<ExerciseImage> get _images => widget.exercise?.images ?? const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(AlternatingExerciseImages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise?.id != widget.exercise?.id) {
      _index = 0;
      _paused = false;
    }
    if (_index >= _images.length) _index = 0;
    if (oldWidget.period != widget.period) _timer?.cancel();
    _sync();
  }

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  /// Runs the timer only while two images alternate.
  void _sync() {
    final run = _images.length > 1 && !_paused && !_reduceMotion;
    if (!run) {
      _timer?.cancel();
      _timer = null;
    } else if (_timer == null || !_timer!.isActive) {
      _timer = Timer.periodic(widget.period, (_) => _show(1 - _index));
    }
  }

  void _show(int index) {
    if (!mounted || index == _index) return;
    setState(() => _index = index);
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    _sync();
  }

  void _swipe() {
    setState(() {
      _index = 1 - _index;
      _paused = true;
    });
    _sync();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _view(ExerciseImage? image) => ClipRRect(
    borderRadius: BorderRadius.circular(widget.radius),
    child: ExerciseImageView(
      exercise: widget.exercise,
      image: image,
      labelSize: widget.labelSize,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final images = _images;
    if (images.length < 2) {
      return Semantics(
        image: true,
        label: Strings.exerciseImages,
        child: _view(images.firstOrNull),
      );
    }
    if (_reduceMotion) {
      return Semantics(
        image: true,
        label: Strings.exerciseImages,
        child: Row(
          children: [
            for (final (i, image) in images.indexed) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(child: _view(image)),
            ],
          ],
        ),
      );
    }
    return Semantics(
      image: true,
      label: Strings.exerciseImages,
      hint: _paused ? Strings.imagesPaused : null,
      onTap: _togglePause,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _togglePause,
        onHorizontalDragEnd: (_) => _swipe(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (final (i, image) in images.indexed)
              AnimatedOpacity(
                key: ValueKey(i),
                opacity: i == _index ? 1 : 0,
                duration: widget.fade,
                child: _view(image),
              ),
            if (_paused)
              Positioned(
                right: AppSpacing.xs,
                bottom: AppSpacing.xs,
                child: _PauseGlyph(size: widget.labelSize * 2),
              ),
          ],
        ),
      ),
    );
  }
}

class _PauseGlyph extends StatelessWidget {
  const new({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh.withValues(alpha: 0.85),
        shape: BoxShape.circle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxs),
        child: Icon(
          Symbols.pause_rounded,
          size: size.clamp(14, 20),
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }
}
