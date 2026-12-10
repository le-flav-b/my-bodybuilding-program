import 'package:flutter_test/flutter_test.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';

/// v1.0.5: equipment filter, search by alias and movement, movement groups,
/// start/end images (Notion > Technical > "Catalogue browsing").
void main() {
  const press = Movement(id: 'mv-press', name: 'Bench press');
  const curl = Movement(id: 'mv-curl', name: 'Biceps curl');
  const movements = {'mv-press': press, 'mv-curl': curl};
  final names = {for (final m in movements.values) m.id: m.name};

  const bench = Exercise(
    id: 'bench',
    name: 'Barbell bench press',
    measure: Measure.reps,
    movementId: 'mv-press',
    equipmentIds: ['barbell', 'bench'],
    aliases: ['Flat bench press'],
    primaryMuscleIds: ['chest'],
  );
  const dbBench = Exercise(
    id: 'db-bench',
    name: 'Dumbbell bench press',
    measure: Measure.reps,
    movementId: 'mv-press',
    equipmentIds: ['dumbbell', 'bench'],
    primaryMuscleIds: ['chest'],
  );
  const hammer = Exercise(
    id: 'hammer',
    name: 'Dumbbell hammer curl',
    measure: Measure.reps,
    movementId: 'mv-curl',
    equipmentIds: ['dumbbell'],
    primaryMuscleIds: ['biceps'],
    secondaryMuscleIds: ['forearms'],
  );
  const own = Exercise(
    id: 'own',
    name: 'My cable thing',
    measure: Measure.reps,
    equipmentIds: ['cable'],
    primaryMuscleIds: ['chest'],
  );
  const all = [bench, dbBench, hammer, own];

  List<String> ids(Iterable<Exercise> list) => [for (final e in list) e.id];

  group('filterExercises', () {
    test('filters by equipment: any selected entry matches', () {
      expect(ids(filterExercises(all, equipmentIds: {'dumbbell'})), [
        'db-bench',
        'hammer',
      ]);
      expect(ids(filterExercises(all, equipmentIds: {'barbell', 'cable'})), [
        'bench',
        'own',
      ]);
      // Any equipment of the list counts, not only the main one.
      expect(ids(filterExercises(all, equipmentIds: {'bench'})), [
        'bench',
        'db-bench',
      ]);
    });

    test('muscle and equipment filters must both match', () {
      expect(
        ids(
          filterExercises(
            all,
            muscleIds: {'chest'},
            equipmentIds: {'dumbbell'},
          ),
        ),
        ['db-bench'],
      );
      expect(
        filterExercises(all, muscleIds: {'biceps'}, equipmentIds: {'barbell'}),
        isEmpty,
      );
    });

    test('search matches the name, an alias or the movement', () {
      expect(ids(filterExercises(all, query: 'flat')), ['bench']);
      expect(ids(filterExercises(all, query: 'biceps', movementNames: names)), [
        'hammer',
      ]);
      expect(
        ids(filterExercises(all, query: 'BENCH PRESS', movementNames: names)),
        ['bench', 'db-bench'],
      );
      // Without the movement names, only names and aliases are searched.
      expect(filterExercises(all, query: 'biceps'), isEmpty);
    });
  });

  group('groupByMovement', () {
    test('movements A–Z, "Other" last, order kept inside a group', () {
      final groups = groupByMovement(
        filterExercises(all, movementNames: names),
        movements,
      );
      expect(
        [for (final g in groups) g.movement?.name],
        ['Bench press', 'Biceps curl', null],
      );
      expect(
        [for (final g in groups) ids(g.exercises)],
        [
          ['bench', 'db-bench'],
          ['hammer'],
          ['own'],
        ],
      );
    });

    test('an exercise whose movement is gone goes to "Other"', () {
      final groups = groupByMovement(all, const {'mv-curl': curl});
      expect(groups.first.movement, curl);
      expect(ids(groups.last.exercises), ['bench', 'db-bench', 'own']);
      expect(groups.last.movement, isNull);
    });

    test('no "Other" group when every exercise has a movement', () {
      final groups = groupByMovement([bench, hammer], movements);
      expect(groups.every((g) => g.movement != null), isTrue);
      expect(groupByMovement(const [], movements), isEmpty);
    });
  });

  group('images', () {
    test('start then end; one image; none', () {
      const start = SeedImage('a_start.webp');
      const end = SeedImage('a_end.webp');
      expect(bench.copyWith(image: start, endImage: end).images, [start, end]);
      expect(bench.copyWith(image: start).images, [start]);
      expect(bench.images, isEmpty);
    });

    test('a draft with only an end image moves it to the start', () {
      const end = UserImage('end.jpg');
      const draft = ExerciseDraft(
        name: 'x',
        measure: Measure.reps,
        endImage: end,
      );
      expect(draft.normalized.image, end);
      expect(draft.normalized.endImage, isNull);
      const both = ExerciseDraft(
        name: 'x',
        measure: Measure.reps,
        image: UserImage('start.jpg'),
        endImage: end,
      );
      expect(both.normalized, both);
    });
  });
}
