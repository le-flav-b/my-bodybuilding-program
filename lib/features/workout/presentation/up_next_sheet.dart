import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/app/theme/app_colors.dart';
import 'package:my_bodybuilding_program/app/theme/app_theme.dart';
import 'package:my_bodybuilding_program/app/theme/app_tokens.dart';
import 'package:my_bodybuilding_program/app/widgets/alternating_exercise_images.dart';
import 'package:my_bodybuilding_program/app/widgets/common.dart';
import 'package:my_bodybuilding_program/features/catalogue/presentation/catalogue_providers.dart';
import 'package:my_bodybuilding_program/features/program/domain/plan_format.dart';
import 'package:my_bodybuilding_program/features/program/domain/set_target.dart';
import 'package:my_bodybuilding_program/features/settings/presentation/units_providers.dart';
import 'package:my_bodybuilding_program/features/workout/domain/workout_clock.dart';
import 'package:my_bodybuilding_program/features/workout/presentation/player_parts.dart';
import 'package:my_bodybuilding_program/features/workout/presentation/workout_controller.dart';
import 'package:my_bodybuilding_program/features/workout/presentation/workout_providers.dart';

/// Opens the "Up next" sheet over the rest view for the workout exercise
/// [workoutExerciseId]. It closes by itself when the rest ends.
Future<void> showUpNextSheet(BuildContext context, String workoutExerciseId) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => UpNextSheet(workoutExerciseId: workoutExerciseId),
    );

/// Opens the same sheet for a catalogue exercise (session editor, exercise
/// picker), over whatever is on screen. [plan] adds its planned sets and
/// rest time.
Future<void> showExercisePreviewSheet(
  BuildContext context,
  String exerciseId, {
  PlannedExercise? plan,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) =>
      ExercisePreviewSheet(exerciseId: exerciseId, plan: plan),
);

/// The next exercise to prepare during the rest: a compact countdown (still
/// running) with Skip, then the exercise sheet (images, name, muscles, form
/// cues, my setup note).
class UpNextSheet extends ConsumerStatefulWidget {
  const new({required this.workoutExerciseId, super.key});

  final String workoutExerciseId;

  @override
  ConsumerState<UpNextSheet> createState() => _UpNextSheetState();
}

class _UpNextSheetState extends ConsumerState<UpNextSheet> {
  bool _closing = false;

  /// Closes this sheet only, even when a dialog sits on top of it.
  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    final route = ModalRoute.of(context);
    if (route == null) return;
    if (route.isCurrent) {
      Navigator.of(context).pop();
    } else if (route.isActive) {
      Navigator.of(context).removeRoute(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(activeWorkoutProvider, (_, next) {
      final detail = next.value;
      if (next.isLoading) return;
      if (detail == null || !detail.workout.isResting) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _close());
      }
    });
    final detail = ref.watch(activeWorkoutProvider).value;
    final exercise = detail?.exercise(widget.workoutExerciseId);
    if (detail == null || exercise == null) return const SizedBox.shrink();
    final remaining = WorkoutClock.restRemainingSeconds(
      detail.workout,
      ref.watch(nowProvider),
    );
    return _SheetFrame(
      top: _CompactRest(
        remaining: remaining,
        onSkip: () => unawaited(
          ref.read(workoutControllerProvider).completeRest(detail.workout.id),
        ),
      ),
      child: ExerciseSheetBody(exerciseId: exercise.exerciseId),
    );
  }
}

/// The exercise sheet for a catalogue exercise, with its planned sets when
/// [plan] is given.
class ExercisePreviewSheet extends StatelessWidget {
  const new({required this.exerciseId, this.plan, super.key});

  final String exerciseId;
  final PlannedExercise? plan;

  @override
  Widget build(BuildContext context) => _SheetFrame(
    child: ExerciseSheetBody(exerciseId: exerciseId, plan: plan),
  );
}

/// At most 85 % of the screen height: an optional fixed [top] and the
/// scrolling [child].
class _SheetFrame extends StatelessWidget {
  const new({required this.child, this.top});

  final Widget? top;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.85,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?top,
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: child,
          ),
        ),
      ],
    ),
  );
}

/// What the sheet says about an exercise: name, muscles, the images
/// alternating (side by side with reduce motion, one image still), form
/// cues, the planned sets with the rest time (when [plan] is given) and my
/// setup note (editable).
class ExerciseSheetBody extends ConsumerWidget {
  const new({required this.exerciseId, this.plan, super.key});

  final String exerciseId;
  final PlannedExercise? plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final info = ref.watch(exerciseProvider(exerciseId));
    final muscles = ref.watch(exerciseMuscleNamesProvider(exerciseId));
    final cues = (info?.description ?? '').trim();
    final planned = plan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          info?.name ?? '',
          style: context.text.headlineSmall!.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (muscles.isNotEmpty) Text(muscles, style: context.text.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 200,
          child: AlternatingExerciseImages(exercise: info, labelSize: 12),
        ),
        const SizedBox(height: AppSpacing.md),
        if (cues.isNotEmpty) ...[
          Overline(Strings.formCues, color: colors.onSurfaceVariant),
          const SizedBox(height: AppSpacing.xs),
          Text(cues, style: context.text.bodyMedium),
          const SizedBox(height: AppSpacing.md),
        ],
        if (planned != null) ...[
          _PlannedSets(plan: planned),
          const SizedBox(height: AppSpacing.md),
        ],
        SetupNoteStrip(exerciseId: exerciseId),
      ],
    );
  }
}

/// "PLANNED SETS", one line per set ("Set 1 … 10 × 40 kg") and the rest.
class _PlannedSets extends ConsumerWidget {
  const new({required this.plan});

  final PlannedExercise plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final units = ref.watch(unitLookupProvider);
    final style = context.text.bodyLarge!.copyWith(
      fontFeatures: AppTheme.tabular,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Overline(Strings.plannedSets, color: colors.onSurfaceVariant),
        const SizedBox(height: AppSpacing.xs),
        for (final (i, target) in plan.sets.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    Strings.setLabel(i + 1),
                    style: context.text.bodyLarge!.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(
                  PlanFormat.set(
                    reps: target.reps,
                    seconds: target.seconds,
                    loadValue: target.load,
                    unitId: target.unitId,
                    units: units,
                    isMax: target.isMax,
                  ),
                  style: style.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          Strings.restBetweenSetsOf(PlanFormat.clock(plan.restSeconds)),
          style: context.text.bodyMedium!.copyWith(
            color: colors.onSurfaceVariant,
            fontFeatures: AppTheme.tabular,
          ),
        ),
      ],
    );
  }
}

/// The small coral eye that opens the exercise sheet (session editor rows,
/// exercise picker rows). 48 dp touch target.
class ExercisePreviewButton extends StatelessWidget {
  const new({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: Strings.previewExercise,
    onPressed: onPressed,
    icon: Icon(
      Symbols.visibility_rounded,
      size: 20,
      color: context.appColors.brand,
    ),
  );
}

/// "REST 1:23 · Skip" at the top of the sheet.
class _CompactRest extends StatelessWidget {
  const new({required this.remaining, required this.onSkip});

  final int remaining;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        children: [
          Icon(Symbols.timer_rounded, size: 20, color: context.appColors.brand),
          const SizedBox(width: AppSpacing.sm),
          Overline(Strings.restLabel, color: colors.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Text(
            PlanFormat.clock(remaining),
            semanticsLabel:
                '${Strings.restLabel} ${PlanFormat.clock(remaining)}',
            style: context.text.titleLarge!.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabular,
            ),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: onSkip,
            icon: const Icon(Symbols.skip_next_rounded),
            label: const Text(Strings.skip),
          ),
        ],
      ),
    );
  }
}
