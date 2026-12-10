import 'package:flutter_test/flutter_test.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/seed_merge.dart';

void main() {
  SeedExercise exercise(String key, {List<String> primary = const ['chest']}) =>
      SeedExercise(
        key: key,
        name: 'Name of $key',
        description: 'How to do $key',
        measure: Measure.reps,
        movement: 'press',
        equipment: const ['barbell'],
        primaryMuscles: primary,
      );

  SeedFile seed({int version = 1, List<SeedExercise>? exercises}) => SeedFile(
    version: version,
    muscles: const [
      SeedEntry(key: 'chest', name: 'Chest'),
      SeedEntry(key: 'back', name: 'Back'),
    ],
    equipment: const [
      SeedEntry(key: 'barbell', name: 'Barbell'),
      SeedEntry(key: 'bench', name: 'Bench'),
    ],
    movements: const [SeedEntry(key: 'press', name: 'Press')],
    exercises: exercises ?? [exercise('bench'), exercise('row')],
  );

  SeededRowState row(
    String key, {
    bool userModified = false,
    bool deleted = false,
  }) => SeededRowState(
    seedKey: key,
    userModified: userModified,
    deleted: deleted,
  );

  group('planSeedMerge', () {
    test('first launch imports everything', () {
      final plan = planSeedMerge(
        seed: seed(),
        muscles: const {},
        exercises: const {},
        knownKeys: const {},
      );
      expect(plan.musclesToInsert.map((m) => m.key), ['chest', 'back']);
      expect(plan.exercisesToInsert.map((e) => e.key), ['bench', 'row']);
      expect(plan.musclesToUpdate, isEmpty);
      expect(plan.exercisesToUpdate, isEmpty);
    });

    test('an update adds only the new seed keys', () {
      final plan = planSeedMerge(
        seed: seed(
          version: 2,
          exercises: [exercise('bench'), exercise('row'), exercise('dip')],
        ),
        muscles: {'chest': row('chest'), 'back': row('back')},
        exercises: {'bench': row('bench'), 'row': row('row')},
        knownKeys: const {'m:chest', 'm:back', 'e:bench', 'e:row'},
      );
      expect(plan.exercisesToInsert.map((e) => e.key), ['dip']);
      expect(plan.musclesToInsert, isEmpty);
    });

    test('rows the user never edited are updated', () {
      final plan = planSeedMerge(
        seed: seed(version: 2),
        muscles: {'chest': row('chest'), 'back': row('back')},
        exercises: {'bench': row('bench'), 'row': row('row')},
        knownKeys: const {},
      );
      expect(plan.exercisesToUpdate.map((e) => e.key), ['bench', 'row']);
      expect(plan.musclesToUpdate.map((m) => m.key), ['chest', 'back']);
    });

    test('rows the user edited are never overwritten', () {
      final plan = planSeedMerge(
        seed: seed(version: 2),
        muscles: {
          'chest': row('chest', userModified: true),
          'back': row('back'),
        },
        exercises: {
          'bench': row('bench', userModified: true),
          'row': row('row'),
        },
        knownKeys: const {},
      );
      expect(plan.exercisesToUpdate.map((e) => e.key), ['row']);
      expect(plan.musclesToUpdate.map((m) => m.key), ['back']);
    });

    test('rows the user deleted are neither re-created nor updated', () {
      final plan = planSeedMerge(
        seed: seed(version: 2),
        muscles: {'chest': row('chest'), 'back': row('back', deleted: true)},
        exercises: {'bench': row('bench', deleted: true), 'row': row('row')},
        knownKeys: const {},
      );
      expect(plan.exercisesToInsert, isEmpty);
      expect(plan.exercisesToUpdate.map((e) => e.key), ['row']);
      expect(plan.musclesToInsert, isEmpty);
      expect(plan.musclesToUpdate.map((m) => m.key), ['chest']);
    });

    test('a purged deleted row is still not re-created (known keys)', () {
      final plan = planSeedMerge(
        seed: seed(version: 2),
        muscles: {'chest': row('chest'), 'back': row('back')},
        // "bench" was deleted and its row purged: only the key remembers it.
        exercises: {'row': row('row')},
        knownKeys: const {'e:bench', 'e:row', 'm:chest', 'm:back'},
      );
      expect(plan.exercisesToInsert, isEmpty);
    });

    test('equipment and movements follow the same rules', () {
      final plan = planSeedMerge(
        seed: seed(version: 2),
        muscles: const {},
        exercises: const {},
        equipment: {
          'barbell': row('barbell', userModified: true),
          // "bench" was deleted and purged: only the known key remembers it.
        },
        movements: {'press': row('press')},
        knownKeys: const {'q:barbell', 'q:bench', 'v:press'},
      );
      expect(plan.equipmentToInsert, isEmpty);
      expect(plan.equipmentToUpdate, isEmpty);
      expect(plan.movementsToInsert, isEmpty);
      expect(plan.movementsToUpdate.map((v) => v.key), ['press']);

      final fresh = planSeedMerge(
        seed: seed(),
        muscles: const {},
        exercises: const {},
        knownKeys: const {},
      );
      expect(fresh.equipmentToInsert.map((q) => q.key), ['barbell', 'bench']);
      expect(fresh.movementsToInsert.map((v) => v.key), ['press']);
    });

    test('muscle and exercise keys do not collide in the known keys', () {
      final plan = planSeedMerge(
        seed: seed(exercises: [exercise('chest')]),
        muscles: {'chest': row('chest'), 'back': row('back')},
        exercises: const {},
        knownKeys: const {'m:chest', 'm:back'},
      );
      expect(plan.exercisesToInsert.map((e) => e.key), ['chest']);
    });

    test('seedKeysOf lists every key with its prefix', () {
      expect(seedKeysOf(seed()), {
        'm:chest',
        'm:back',
        'q:barbell',
        'q:bench',
        'v:press',
        'e:bench',
        'e:row',
      });
    });
  });

  group('validateSeed', () {
    test('accepts a consistent file', () {
      expect(() => validateSeed(seed()), returnsNormally);
    });

    test('rejects duplicate keys', () {
      expect(
        () => validateSeed(
          seed(exercises: [exercise('bench'), exercise('bench')]),
        ),
        throwsA(isA<SeedFormatException>()),
      );
    });

    test('rejects an unknown muscle', () {
      expect(
        () => validateSeed(
          seed(
            exercises: [
              exercise('curl', primary: ['biceps']),
            ],
          ),
        ),
        throwsA(isA<SeedFormatException>()),
      );
    });

    test('rejects an exercise without primary muscle', () {
      expect(
        () => validateSeed(seed(exercises: [exercise('x', primary: [])])),
        throwsA(isA<SeedFormatException>()),
      );
    });

    test('rejects a muscle that is both primary and secondary', () {
      expect(
        () => validateSeed(
          seed(
            exercises: [
              exercise('bench').copyWith(secondaryMuscles: ['chest']),
            ],
          ),
        ),
        throwsA(isA<SeedFormatException>()),
      );
    });

    test('rejects an unknown movement or equipment', () {
      expect(
        () => validateSeed(
          seed(exercises: [exercise('bench').copyWith(movement: 'fly')]),
        ),
        throwsA(isA<SeedFormatException>()),
      );
      expect(
        () => validateSeed(
          seed(
            exercises: [
              exercise('bench').copyWith(equipment: ['barbell', 'cable']),
            ],
          ),
        ),
        throwsA(isA<SeedFormatException>()),
      );
      expect(
        () => validateSeed(
          seed(exercises: [exercise('bench').copyWith(equipment: [])]),
        ),
        throwsA(isA<SeedFormatException>()),
      );
    });

    test('rejects a missing image file', () {
      final withImage = seed(
        exercises: [
          exercise('bench').copyWith(
            images: const SeedImages(
              start: 'bench_start.webp',
              end: 'bench_end.webp',
            ),
          ),
        ],
      );
      expect(
        () => validateSeed(
          withImage,
          imageExists: (file) => file == 'bench_start.webp',
        ),
        throwsA(isA<SeedFormatException>()),
      );
      expect(
        () => validateSeed(withImage, imageExists: (_) => false),
        throwsA(isA<SeedFormatException>()),
      );
      expect(
        () => validateSeed(withImage, imageExists: (_) => true),
        returnsNormally,
      );
    });
  });

  test('parses the seed file format', () {
    final file = SeedFile.fromJson({
      'version': 3,
      'muscles': [
        {'key': 'abs', 'name': 'Abs'},
      ],
      'equipment': [
        {'key': 'bodyweight', 'name': 'Bodyweight'},
      ],
      'movements': [
        {'key': 'core_hold', 'name': 'Core hold'},
      ],
      'exercises': [
        {
          'key': 'core_hold_bodyweight_plank',
          'name': 'Plank',
          'movement': 'core_hold',
          'equipment': ['bodyweight'],
          'aliases': ['Front plank'],
          'description': 'Hold.',
          'measure': 'time',
          'primary_muscles': ['abs'],
          'secondary_muscles': <String>[],
          'images': {
            'start': 'core_hold_bodyweight_plank_start.webp',
            'end': null,
          },
        },
        {
          'key': 'core_hold_bodyweight_hollow',
          'name': 'Hollow hold',
          'movement': 'core_hold',
          'equipment': ['bodyweight'],
          'aliases': <String>[],
          'description': 'Hold.',
          'measure': 'time',
          'primary_muscles': ['abs'],
          'secondary_muscles': <String>[],
          'images': null,
        },
      ],
    });
    expect(file.version, 3);
    final plank = file.exercises.first;
    expect(plank.measure, Measure.time);
    expect(plank.movement, 'core_hold');
    expect(plank.equipment, ['bodyweight']);
    expect(plank.aliases, ['Front plank']);
    expect(plank.images!.start, 'core_hold_bodyweight_plank_start.webp');
    expect(plank.images!.end, isNull);
    expect(file.exercises.last.images, isNull);
    expect(() => validateSeed(file), returnsNormally);
  });
}
