import 'package:flutter_test/flutter_test.dart';
import 'package:my_bodybuilding_program/features/program/domain/set_target.dart';
import 'package:my_bodybuilding_program/features/workout/domain/match_load.dart';
import 'package:my_bodybuilding_program/features/workout/domain/workout.dart';

void main() {
  final start = DateTime.utc(2026, 12, 17, 18);
  const kg = 'kg';
  const level = 'level';

  WorkoutSet planned(int position, {double? load = 40, String? unit = kg}) =>
      WorkoutSet(
        id: 's$position',
        workoutExerciseId: 'e',
        position: position,
        target: SetTarget(
          reps: 10,
          load: load,
          unitId: load == null ? null : unit,
        ),
      );

  WorkoutSet done(
    int position, {
    double? load = 40,
    String? unit = kg,
    double? plannedLoad = 40,
    String? plannedUnit = kg,
  }) => planned(position, load: plannedLoad, unit: plannedUnit).copyWith(
    reps: 10,
    load: load,
    unitId: load == null ? null : unit,
    completedAt: start.add(Duration(minutes: position)),
  );

  WorkoutExercise exercise(
    List<WorkoutSet> sets, {
    String id = 'e',
    WorkoutExerciseStatus status = WorkoutExerciseStatus.todo,
  }) => WorkoutExercise(
    id: id,
    workoutId: 'w',
    exerciseId: 'x-$id',
    position: 0,
    restSeconds: 90,
    status: status,
    sets: [for (final s in sets) s.copyWith(workoutExerciseId: id)],
  );

  group('MatchLoad', () {
    test('a changed load is offered to the next set with the old load', () {
      final offer = MatchLoad.suggestion(
        exercise([done(0, load: 42.5), planned(1), planned(2)]),
      );
      expect(offer, (setId: 's1', load: 42.5, unitId: kg));
    });

    test('nothing when the set was done as planned', () {
      expect(MatchLoad.suggestion(exercise([done(0), planned(1)])), isNull);
    });

    test('nothing when the next set already has another load (pyramid)', () {
      expect(
        MatchLoad.suggestion(
          exercise([done(0, load: 42.5), planned(1, load: 45)]),
        ),
        isNull,
      );
    });

    test('same unit only: never converted', () {
      // Logged in levels while the next set is planned in kg.
      expect(
        MatchLoad.suggestion(
          exercise([done(0, load: 6, unit: level), planned(1)]),
        ),
        isNull,
      );
      // Planned in levels, logged in kg.
      expect(
        MatchLoad.suggestion(
          exercise([
            done(0, load: 42.5, plannedLoad: 5, plannedUnit: level),
            planned(1, load: 5, unit: level),
          ]),
        ),
        isNull,
      );
    });

    test('nothing for bodyweight sets or when the next set has no load', () {
      expect(
        MatchLoad.suggestion(exercise([done(0, load: null), planned(1)])),
        isNull,
      );
      expect(
        MatchLoad.suggestion(
          exercise([done(0, load: 42.5), planned(1, load: null)]),
        ),
        isNull,
      );
    });

    test('only the next set, and only when the one before it is done', () {
      expect(MatchLoad.suggestion(exercise([planned(0), planned(1)])), isNull);
      expect(MatchLoad.suggestion(exercise([done(0, load: 42.5)])), isNull);
    });

    test('a declined set (load changed by me) gets no offer', () {
      expect(
        MatchLoad.suggestion(
          exercise([done(0, load: 42.5), planned(1)]),
          declined: {'s1'},
        ),
        isNull,
      );
    });

    test('a skipped exercise gets no offer', () {
      expect(
        MatchLoad.suggestion(
          exercise([
            done(0, load: 42.5),
            planned(1),
          ], status: WorkoutExerciseStatus.skipped),
        ),
        isNull,
      );
    });

    test('a straight-set series follows once the offer was used', () {
      // Set 2 took 42.5 through the shortcut (was 40) and was done.
      final sets = [
        done(0, load: 42.5),
        done(1, load: 42.5, plannedLoad: 42.5),
        planned(2),
      ];
      expect(MatchLoad.suggestion(exercise(sets), originalLoads: {'s1': 40}), (
        setId: 's2',
        load: 42.5,
        unitId: kg,
      ));
      // Without that memory, set 2 looks planned at 42.5: no offer.
      expect(MatchLoad.suggestion(exercise(sets)), isNull);
    });
  });

  group('Up next', () {
    WorkoutDetail detail(List<WorkoutExercise> exercises, {String? current}) =>
        WorkoutDetail(
          workout: Workout(
            id: 'w',
            sessionName: 'Push A',
            startedAt: start,
            status: WorkoutStatus.inProgress,
            lastActivityAt: start,
            currentExerciseId: current,
          ),
          exercises: exercises,
        );

    test('the next set is another exercise after the last set', () {
      final d = detail([
        exercise([done(0), done(1)], id: 'a'),
        exercise([planned(0)], id: 'b'),
      ], current: 'a');
      expect(d.nextSetIsOtherExercise, isTrue);
      expect(d.upNextExercise?.id, 'b');
    });

    test('same exercise: no auto-open, the button still shows the next', () {
      final d = detail([
        exercise([done(0), planned(1)], id: 'a'),
        exercise([planned(0)], id: 'b'),
      ], current: 'a');
      expect(d.nextSetIsOtherExercise, isFalse);
      expect(d.upNextExercise?.id, 'b');
    });

    test('nothing up next on the last exercise', () {
      final d = detail([
        exercise([done(0)], id: 'a'),
        exercise([done(0), planned(1)], id: 'b'),
      ], current: 'b');
      expect(d.nextSetIsOtherExercise, isFalse);
      expect(d.upNextExercise, isNull);
    });

    test('a skipped current exercise moves on to the next one', () {
      final d = detail([
        exercise([planned(0)], id: 'a', status: WorkoutExerciseStatus.skipped),
        exercise([planned(0)], id: 'b'),
      ], current: 'a');
      expect(d.nextSetIsOtherExercise, isTrue);
      expect(d.upNextExercise?.id, 'b');
    });
  });
}
