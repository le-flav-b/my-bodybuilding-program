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

/// The next exercise to prepare during the rest: a compact countdown (still
/// running) with Skip, the images alternating, name, form cues, my setup
/// note (editable) and the sets still planned.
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
    final colors = context.colors;
    final info = ref.watch(exerciseProvider(exercise.exerciseId));
    final muscles = ref.watch(exerciseMuscleNamesProvider(exercise.exerciseId));
    final units = ref.watch(loadUnitsByIdProvider);
    final cues = (info?.description ?? '').trim();
    final remaining = WorkoutClock.restRemainingSeconds(
      detail.workout,
      ref.watch(nowProvider),
    );
    final planned = [
      for (final (i, s) in exercise.sets.indexed)
        if (!s.isDone) (i + 1, s),
    ];
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CompactRest(
            remaining: remaining,
            onSkip: () => unawaited(
              ref
                  .read(workoutControllerProvider)
                  .completeRest(detail.workout.id),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Overline(Strings.upNext, color: colors.primary),
                  Text(
                    info?.name ?? '',
                    style: context.text.headlineSmall!.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (muscles.isNotEmpty)
                    Text(muscles, style: context.text.bodyMedium),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 200,
                    child: AlternatingExerciseImages(
                      exercise: info,
                      labelSize: 12,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (cues.isNotEmpty) ...[
                    Overline(Strings.formCues, color: colors.onSurfaceVariant),
                    const SizedBox(height: AppSpacing.xs),
                    Text(cues, style: context.text.bodyMedium),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  SetupNoteStrip(exerciseId: exercise.exerciseId),
                  if (planned.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Overline(
                      Strings.plannedSets,
                      color: colors.onSurfaceVariant,
                    ),
                    for (final (number, set) in planned)
                      SizedBox(
                        height: 44,
                        child: Row(
                          children: [
                            SetNumberBadge(number: number),
                            const SizedBox(width: AppSpacing.md),
                            Flexible(
                              child: SetValueText(
                                reps: set.target.reps,
                                seconds: set.target.seconds,
                                isMax: set.target.isMax,
                                load: set.target.load,
                                unit: units[set.target.unitId],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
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
