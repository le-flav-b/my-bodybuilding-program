import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_bodybuilding_program/core/db/app_database.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';
import 'package:my_bodybuilding_program/features/program/domain/set_target.dart';
import 'package:my_bodybuilding_program/features/settings/domain/app_settings.dart';

import '../../helpers/test_env.dart';

/// v1.0.8: the shipped seed (version 3) installed over a phone that imported
/// seed version 2 (v1.0.5 to v1.0.7). Seed v2 is kept as it shipped in
/// `test/fixtures/seed_v2_catalogue.json`.
///
/// Seed v3 changes images only (Notion > Data & Sync > Images): the 13
/// exercises that had none get a start and an end image, and 85 others get
/// new pictures under the same file names (the rows already reference them,
/// so only the bundled files change). Exercises I edited are left as I left
/// them.
void main() {
  final v2Json = File('test/fixtures/seed_v2_catalogue.json')
      .readAsStringSync();
  final shippedJson = File('assets/seed/catalogue.json').readAsStringSync();
  final v2 = jsonDecode(v2Json) as Map<String, dynamic>;
  final shipped = jsonDecode(shippedJson) as Map<String, dynamic>;

  Map<String, Map<String, dynamic>> byKey(Map<String, dynamic> seed) => {
    for (final e in seed['exercises'] as List<dynamic>)
      (e as Map<String, dynamic>)['key'] as String: e,
  };
  final v2Exercises = byKey(v2);
  final shippedExercises = byKey(shipped);

  /// Seed entries that differ between seed v2 and the shipped seed.
  final changedKeys = {
    for (final MapEntry(:key, :value) in shippedExercises.entries)
      if (jsonEncode(value) != jsonEncode(v2Exercises[key])) key,
  };

  bool imageExists(String file) =>
      File('assets/seed/images/$file').existsSync();

  test('seed v3 changes only the version and images of seed v2', () {
    expect(v2['version'], 2);
    expect(shipped['version'], 3);
    for (final kind in ['muscles', 'equipment', 'movements']) {
      expect(jsonEncode(shipped[kind]), jsonEncode(v2[kind]), reason: kind);
    }
    expect(shippedExercises.keys.toList(), v2Exercises.keys.toList());
    Map<String, dynamic> withoutImages(Map<String, dynamic> e) =>
        {...e}..remove('images');
    for (final key in changedKeys) {
      expect(
        jsonEncode(withoutImages(shippedExercises[key]!)),
        jsonEncode(withoutImages(v2Exercises[key]!)),
        reason: '$key: only its images may change',
      );
      // Every image reference that changed was missing in seed v2.
      expect(v2Exercises[key]!['images'], isNull, reason: key);
    }
    expect(changedKeys, hasLength(13));
    expect(
      shippedExercises.values.where((e) => e['images'] == null),
      isEmpty,
      reason: 'every exercise has an image from seed v3 on',
    );
  });

  group('installed over a seed v2 database', () {
    late TestEnv env;

    setUp(() async {
      env = TestEnv();
      expect(await env.seed.importJson(v2Json), isTrue);
      env.clock.advance(const Duration(days: 40));
    });
    tearDown(() => env.close());

    Future<ExerciseRow> row(String key) => (env.db.select(
      env.db.exercises,
    )..where((t) => t.seedKey.equals(key))).getSingle();

    /// Every row of the catalogue, my notes and my plan, by table and id.
    Future<Map<String, Map<String, Object>>> snapshot() async {
      final db = env.db;
      Map<String, Object> byId<T>(List<T> rows, String Function(T) id) => {
        for (final r in rows) id(r): r as Object,
      };
      return {
        'exercises': byId(await db.select(db.exercises).get(), (r) => r.id),
        'exercise_muscles': byId(
          await db.select(db.exerciseMuscles).get(),
          (r) => r.id,
        ),
        'exercise_equipment': byId(
          await db.select(db.exerciseEquipment).get(),
          (r) => r.id,
        ),
        'muscles': byId(await db.select(db.muscles).get(), (r) => r.id),
        'equipment': byId(await db.select(db.equipment).get(), (r) => r.id),
        'movements': byId(await db.select(db.movements).get(), (r) => r.id),
        'exercise_notes': byId(
          await db.select(db.exerciseNotes).get(),
          (r) => r.id,
        ),
        'sessions': byId(await db.select(db.sessions).get(), (r) => r.id),
        'session_exercises': byId(
          await db.select(db.sessionExercises).get(),
          (r) => r.id,
        ),
        'planned_sets': byId(
          await db.select(db.plannedSets).get(),
          (r) => r.id,
        ),
      };
    }

    test('unedited exercises take the new images, mine stay as I left '
        'them, nothing else changes', () async {
      // An exercise that had no image, edited by me with my own photo.
      final cambered = await row('squat_cambered_bar');
      expect(cambered.image, isNull);
      await env.catalogue.updateExercise(
        cambered.id,
        const ExerciseDraft(
          name: 'My cambered squat',
          measure: Measure.reps,
          description: 'Safety bar, low pins.',
          image: UserImage('mine_start.jpg'),
        ),
      );
      // One that had no image, edited without adding one: stays without.
      final frontRaise = await env.catalogue.getExercise(
        (await row('front_raise_ez_bar')).id,
      );
      await env.catalogue.updateExercise(
        frontRaise!.id,
        ExerciseDraft(
          name: frontRaise.name,
          measure: frontRaise.measure,
          description: 'Thumbs up, slow down.',
          movementId: frontRaise.movementId,
          equipmentIds: frontRaise.equipmentIds,
          primaryMuscleIds: frontRaise.primaryMuscleIds,
          secondaryMuscleIds: frontRaise.secondaryMuscleIds,
        ),
      );
      // One whose picture is replaced in seed v3, renamed by me: the row is
      // untouched and keeps the bundled file's name (the new picture).
      final dbRow = await env.catalogue.getExercise(
        (await row('row_dumbbell_bent_over')).id,
      );
      await env.catalogue.updateExercise(
        dbRow!.id,
        ExerciseDraft(
          name: 'My DB row',
          measure: dbRow.measure,
          description: dbRow.description,
          image: dbRow.image,
          endImage: dbRow.endImage,
          movementId: dbRow.movementId,
          equipmentIds: dbRow.equipmentIds,
          primaryMuscleIds: dbRow.primaryMuscleIds,
          secondaryMuscleIds: dbRow.secondaryMuscleIds,
        ),
      );
      // My own data around the catalogue.
      final tibialis = await row('calf_raise_bodyweight_tibialis');
      await env.catalogue.saveNote(tibialis.id, 'plate 2, toes on the edge');
      await env.session('Legs', [
        PlannedExercise(
          exerciseId: tibialis.id,
          restSeconds: 60,
          sets: const [SetTarget(reps: 15), SetTarget(reps: 15)],
        ),
      ]);
      final knownKeys = await env.db.personalDao.setting(
        SettingKeys.seedKnownKeys,
      );

      env.clock.advance(const Duration(days: 1));
      final before = await snapshot();
      expect(
        await env.seed.importJson(shippedJson, imageExists: imageExists),
        isTrue,
      );
      final after = await snapshot();

      final edited = {
        'squat_cambered_bar',
        'front_raise_ez_bar',
        'row_dumbbell_bent_over',
      };
      final updated = changedKeys.difference(edited);
      expect(updated, hasLength(11));

      // Every table other than exercises is exactly as it was.
      for (final table in before.keys.where((t) => t != 'exercises')) {
        expect(after[table], before[table], reason: table);
      }

      // Exercises: the same rows; only the unedited ones that had no image
      // change, and only their two image columns (and updated_at).
      final rowsBefore = before['exercises']!;
      final rowsAfter = after['exercises']!;
      expect(rowsAfter.keys, unorderedEquals(rowsBefore.keys));
      var changed = 0;
      for (final id in rowsBefore.keys) {
        final b = rowsBefore[id]! as ExerciseRow;
        final a = rowsAfter[id]! as ExerciseRow;
        if (!updated.contains(b.seedKey)) {
          expect(a, b, reason: '${b.seedKey} must not change');
          continue;
        }
        changed++;
        final images = shippedExercises[b.seedKey]!['images'] as Map;
        expect(b.image, isNull);
        expect(a.image, 'seed:${images['start']}');
        expect(a.imageEnd, 'seed:${images['end']}');
        expect(a.updatedAt, env.clock.now);
        expect(a.userModified, isFalse);
        expect(
          a.copyWith(
            image: Value(b.image),
            imageEnd: Value(b.imageEnd),
            updatedAt: b.updatedAt,
          ),
          b,
          reason: '${b.seedKey}: only its images change',
        );
      }
      expect(changed, 11);

      // Through the repository, as the app sees them.
      final tibialisAfter = await env.catalogue.getExercise(tibialis.id);
      expect(
        tibialisAfter!.image,
        const SeedImage('calf_raise_bodyweight_tibialis_start.webp'),
      );
      expect(
        tibialisAfter.endImage,
        const SeedImage('calf_raise_bodyweight_tibialis_end.webp'),
      );
      final camberedAfter = await env.catalogue.getExercise(cambered.id);
      expect(camberedAfter!.name, 'My cambered squat');
      expect(camberedAfter.image, const UserImage('mine_start.jpg'));
      expect(camberedAfter.endImage, isNull);
      expect(camberedAfter.userModified, isTrue);
      final frontRaiseAfter = await env.catalogue.getExercise(frontRaise.id);
      expect(frontRaiseAfter!.description, 'Thumbs up, slow down.');
      expect(frontRaiseAfter.image, isNull);
      final rowAfter = await env.catalogue.getExercise(dbRow.id);
      expect(rowAfter!.name, 'My DB row');
      expect(
        rowAfter.image,
        const SeedImage('row_dumbbell_bent_over_start.webp'),
      );

      // Every seed image a row points to is bundled.
      for (final e in await env.catalogue.getExercises()) {
        for (final image in e.images.whereType<SeedImage>()) {
          expect(File(image.assetPath).existsSync(), isTrue, reason: e.name);
        }
      }

      // The seed bookkeeping: new version, same known keys.
      expect(await env.db.personalDao.setting(SettingKeys.seedVersion), '3');
      expect(
        await env.db.personalDao.setting(SettingKeys.seedKnownKeys),
        knownKeys,
      );
    });

    test('a second launch with the same seed changes nothing', () async {
      await env.seed.importJson(shippedJson);
      env.clock.advance(const Duration(days: 1));
      final before = await snapshot();
      expect(await env.seed.importJson(shippedJson), isFalse);
      expect(await snapshot(), before);
    });
  });
}
