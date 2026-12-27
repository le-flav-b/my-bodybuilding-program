import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/app/theme/app_tokens.dart';
import 'package:my_bodybuilding_program/app/widgets/big_button.dart';
import 'package:my_bodybuilding_program/features/workout/domain/workout.dart';
import 'package:my_bodybuilding_program/features/workout/presentation/workout_controller.dart';
import 'package:my_bodybuilding_program/features/workout/presentation/workout_flows.dart';

/// What comes next in a free workout: another set of [exercise] or another
/// exercise, at any time. With nothing left to do, Add set becomes the big
/// action and Finish appears.
class FreeWorkoutActions extends ConsumerWidget {
  const new({required this.detail, required this.exercise, super.key});

  final WorkoutDetail detail;
  final WorkoutExercise exercise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void addSet() =>
        unawaited(ref.read(workoutControllerProvider).addSet(exercise.id));
    void addExercise() => unawaited(addExerciseFlow(context, ref, detail));

    final resting = detail.workout.isResting;
    if (resting || detail.hasSetsToDo || detail.doneSetCount == 0) {
      const addIcon = Icon(Symbols.add_rounded);
      const setLabel = Text(Strings.addSet);
      const exerciseLabel = Text(Strings.addExercise);
      return Wrap(
        alignment: resting ? WrapAlignment.center : WrapAlignment.start,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: resting
            ? [
                OutlinedButton.icon(
                  onPressed: addSet,
                  icon: addIcon,
                  label: setLabel,
                ),
                OutlinedButton.icon(
                  onPressed: addExercise,
                  icon: addIcon,
                  label: exerciseLabel,
                ),
              ]
            : [
                TextButton.icon(
                  onPressed: addSet,
                  icon: addIcon,
                  label: setLabel,
                ),
                TextButton.icon(
                  onPressed: addExercise,
                  icon: addIcon,
                  label: exerciseLabel,
                ),
              ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.sm),
        BigButton(
          expand: true,
          icon: Symbols.add_rounded,
          label: Strings.addSet,
          onPressed: addSet,
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: addExercise,
          icon: const Icon(Symbols.fitness_center_rounded),
          label: const Text(Strings.addExercise),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton.icon(
          onPressed: () =>
              unawaited(finishWorkoutFlow(context, ref, detail.workout.id)),
          icon: const Icon(Symbols.flag_rounded),
          label: const Text(Strings.finishWorkout),
        ),
      ],
    );
  }
}
