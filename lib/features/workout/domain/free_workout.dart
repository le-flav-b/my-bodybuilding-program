import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';
import 'package:my_bodybuilding_program/features/program/domain/set_target.dart';
import 'package:my_bodybuilding_program/features/progress/domain/logged_set.dart';
import 'package:my_bodybuilding_program/features/workout/domain/workout.dart';

/// Rules of a free workout: training without a plan, choosing exercises as
/// I go (see `Workout.isFree`).
abstract final class FreeWorkout {
  /// What an added exercise starts with: the first set of [lastSets] (what
  /// was done last time, in order), or no target when it was never done.
  static SetTarget firstSet(Measure measure, List<LoggedSet> lastSets) {
    if (lastSets.isEmpty) return const SetTarget();
    final last = lastSets.first;
    return SetTarget(
      reps: measure == Measure.reps ? last.reps : null,
      seconds: measure == Measure.time ? last.seconds : null,
      load: last.load,
      unitId: last.load == null ? null : last.unitId,
    );
  }

  /// "Add set" copies the previous set as it was done; its target when it
  /// is not done yet. No previous set: no target.
  static SetTarget nextSet(WorkoutSet? previous) {
    if (previous == null) return const SetTarget();
    return previous.isDone ? _asDone(previous) : previous.target;
  }

  /// The primary muscles of the exercises with a logged set, in the
  /// workout's order, each once.
  static List<String> workedMuscleIds(
    WorkoutDetail detail,
    Map<String, Exercise> exercises,
  ) => {
    for (final e in detail.exercises)
      if (e.hasDoneSets) ...?exercises[e.exerciseId]?.primaryMuscleIds,
  }.toList();

  /// "Save as a new session": the exercises in order with the sets as done
  /// (what was done becomes the target) and their rest. Sets and exercises
  /// with nothing logged are left out.
  static List<PlannedExercise> sessionPlan(WorkoutDetail detail) => [
    for (final e in detail.exercises)
      if (e.hasDoneSets)
        PlannedExercise(
          exerciseId: e.exerciseId,
          restSeconds: e.restSeconds,
          sets: [for (final s in e.doneSets) _asDone(s)],
        ),
  ];

  static SetTarget _asDone(WorkoutSet set) => SetTarget(
    reps: set.reps,
    seconds: set.seconds,
    load: set.load,
    unitId: set.load == null ? null : set.unitId,
  );
}
