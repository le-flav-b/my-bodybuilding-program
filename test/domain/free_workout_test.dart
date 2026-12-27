import 'package:flutter_test/flutter_test.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';
import 'package:my_bodybuilding_program/features/program/domain/set_target.dart';
import 'package:my_bodybuilding_program/features/workout/domain/free_workout.dart';
import 'package:my_bodybuilding_program/features/workout/domain/workout.dart';

import '../helpers/fixtures.dart';

void main() {
  final start = DateTime.utc(2026, 11, 15, 18);

  WorkoutSet set(
    int position, {
    SetTarget target = const SetTarget(),
    bool done = true,
    int? reps,
    int? seconds,
    double? load,
    String? unitId,
  }) => WorkoutSet(
    id: 's$position',
    workoutExerciseId: 'we',
    position: position,
    target: target,
    reps: reps,
    seconds: seconds,
    load: load,
    unitId: unitId,
    completedAt: done ? start : null,
  );

  WorkoutExercise exercise(String id, List<WorkoutSet> sets, {int rest = 90}) =>
      WorkoutExercise(
        id: 'we-$id',
        workoutId: 'w',
        exerciseId: id,
        position: 0,
        restSeconds: rest,
        fromPlan: false,
        sets: sets,
      );

  WorkoutDetail detail(List<WorkoutExercise> exercises, {String? sessionId}) =>
      WorkoutDetail(
        workout: Workout(
          id: 'w',
          sessionId: sessionId,
          sessionName: 'Free workout',
          startedAt: start,
          status: WorkoutStatus.inProgress,
          lastActivityAt: start,
        ),
        exercises: exercises,
      );

  group('an added exercise', () {
    test('starts with the first set of last time, in its unit', () {
      final last = [
        logged('w1', 5, reps: 12, load: 6, unit: 'level'),
        logged('w1', 5, reps: 8, load: 7, unit: 'level', order: 1),
      ];
      expect(
        FreeWorkout.firstSet(Measure.reps, last),
        const SetTarget(reps: 12, load: 6, unitId: 'level'),
      );
    });

    test('timed: the time of last time', () {
      final last = [logged('w1', 5, measure: Measure.time, seconds: 50)];
      expect(
        FreeWorkout.firstSet(Measure.time, last),
        const SetTarget(seconds: 50),
      );
    });

    test('never done: no target', () {
      expect(FreeWorkout.firstSet(Measure.reps, const []), const SetTarget());
    });
  });

  group('Add set', () {
    const target = SetTarget(reps: 10, load: 40, unitId: 'kg');

    test('copies the previous set as done', () {
      expect(
        FreeWorkout.nextSet(
          set(0, target: target, reps: 8, load: 42.5, unitId: 'kg'),
        ),
        const SetTarget(reps: 8, load: 42.5, unitId: 'kg'),
      );
    });

    test('copies the target of a set not done yet', () {
      expect(FreeWorkout.nextSet(set(0, target: target, done: false)), target);
    });

    test('has no target without a previous set', () {
      expect(FreeWorkout.nextSet(null), const SetTarget());
    });
  });

  test('worked muscles: primary ones of the exercises done, each once', () {
    const exercises = {
      'bench': Exercise(
        id: 'bench',
        name: 'Bench',
        measure: Measure.reps,
        primaryMuscleIds: ['chest'],
        secondaryMuscleIds: ['shoulders'],
      ),
      'dip': Exercise(
        id: 'dip',
        name: 'Dip',
        measure: Measure.reps,
        primaryMuscleIds: ['triceps', 'chest'],
      ),
      'row': Exercise(
        id: 'row',
        name: 'Row',
        measure: Measure.reps,
        primaryMuscleIds: ['back'],
      ),
    };
    final d = detail([
      exercise('bench', [set(0, reps: 10)]),
      exercise('dip', [set(0, reps: 10)]),
      exercise('row', [set(0, done: false)]),
    ]);
    expect(FreeWorkout.workedMuscleIds(d, exercises), ['chest', 'triceps']);
  });

  test('the suggested name lists the muscles', () {
    expect(
      Strings.freeWorkoutName(['Chest', 'Triceps']),
      'Free workout · Chest, Triceps',
    );
    expect(Strings.freeWorkoutName(const []), 'Free workout');
  });

  test('Save as a new session: what was done becomes the plan', () {
    final d = detail([
      exercise('bench', [
        set(
          0,
          target: const SetTarget(reps: 10, load: 40, unitId: 'kg'),
          reps: 9,
          load: 42.5,
          unitId: 'kg',
        ),
        set(1, reps: 8, load: 45, unitId: 'kg'),
        set(2, target: const SetTarget(reps: 8), done: false),
      ], rest: 120),
      exercise('row', [set(0, done: false)]),
      exercise('plank', [set(0, seconds: 50)]),
    ]);
    expect(FreeWorkout.sessionPlan(d), const [
      PlannedExercise(
        exerciseId: 'bench',
        restSeconds: 120,
        sets: [
          SetTarget(reps: 9, load: 42.5, unitId: 'kg'),
          SetTarget(reps: 8, load: 45, unitId: 'kg'),
        ],
      ),
      PlannedExercise(
        exerciseId: 'plank',
        restSeconds: 90,
        sets: [SetTarget(seconds: 50)],
      ),
    ]);
  });

  test('a workout without a session is free', () {
    expect(detail(const []).workout.isFree, isTrue);
    expect(detail(const [], sessionId: 's').workout.isFree, isFalse);
  });

  test('sets to do: skipped exercises do not count', () {
    final todo = exercise('bench', [set(0, done: false)]);
    expect(detail([todo]).hasSetsToDo, isTrue);
    expect(
      detail([todo.copyWith(status: WorkoutExerciseStatus.skipped)])
          .hasSetsToDo,
      isFalse,
    );
    expect(
      detail([
        exercise('bench', [set(0, reps: 1)]),
      ]).hasSetsToDo,
      isFalse,
    );
  });
}
