import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:my_bodybuilding_program/core/db/app_database.dart';
import 'package:my_bodybuilding_program/core/db/daos/exercise_links.dart';
import 'package:my_bodybuilding_program/core/utils/clock.dart';
import 'package:my_bodybuilding_program/core/utils/ids.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/seed_merge.dart';
import 'package:my_bodybuilding_program/features/settings/domain/app_settings.dart';

/// Imports the bundled catalogue (`assets/seed/catalogue.json`) on first
/// launch and after an app update that ships a new seed version.
///
/// The decision of what to insert or update is the pure rule
/// [planSeedMerge]; this class only reads and writes rows.
class SeedImporter {
  new(this._db, this._clock, this._newId);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _newId;

  static const String assetPath = 'assets/seed/catalogue.json';

  /// Imports [json]. Returns false when this seed version was already
  /// imported. [imageExists] validates image references (tests).
  Future<bool> importJson(
    String json, {
    bool Function(String file)? imageExists,
  }) async {
    final seed = SeedFile.fromJson(jsonDecode(json) as Map<String, dynamic>);
    validateSeed(seed, imageExists: imageExists);

    final stored = int.tryParse(
      await _db.personalDao.setting(SettingKeys.seedVersion) ?? '',
    );
    if (stored != null && stored >= seed.version) return false;

    await _db.transaction(() async {
      final now = _clock();
      final knownKeys = _decodeKeys(
        await _db.personalDao.setting(SettingKeys.seedKnownKeys),
      );
      final dao = _db.catalogueDao;
      final muscleRows = await dao.seededMuscles();
      final equipmentRows = await dao.seededEquipment();
      final movementRows = await dao.seededMovements();
      final exerciseRows = await dao.seededExercises();
      Map<String, SeededRowState> states(
        Iterable<({String key, bool modified, bool deleted})> rows,
      ) => {
        for (final r in rows)
          r.key: SeededRowState(
            seedKey: r.key,
            userModified: r.modified,
            deleted: r.deleted,
          ),
      };
      final plan = planSeedMerge(
        seed: seed,
        knownKeys: knownKeys,
        muscles: states([
          for (final m in muscleRows)
            (
              key: m.seedKey!,
              modified: m.userModified,
              deleted: m.deletedAt != null,
            ),
        ]),
        equipment: states([
          for (final q in equipmentRows)
            (
              key: q.seedKey!,
              modified: q.userModified,
              deleted: q.deletedAt != null,
            ),
        ]),
        movements: states([
          for (final v in movementRows)
            (
              key: v.seedKey!,
              modified: v.userModified,
              deleted: v.deletedAt != null,
            ),
        ]),
        exercises: states([
          for (final e in exerciseRows)
            (
              key: e.seedKey!,
              modified: e.userModified,
              deleted: e.deletedAt != null,
            ),
        ]),
      );

      // Muscles and equipment keep the seed order (then the user's own).
      final muscleOrder = {for (final (i, m) in seed.muscles.indexed) m.key: i};
      for (final m in plan.musclesToInsert) {
        await dao.insertSynced(
          _db.muscles,
          MusclesCompanion(
            id: Value(_newId()),
            name: Value(m.name),
            seedKey: Value(m.key),
            position: Value(muscleOrder[m.key]!),
          ),
          now,
        );
      }
      final muscleById = {for (final m in muscleRows) m.seedKey!: m};
      for (final m in plan.musclesToUpdate) {
        final row = muscleById[m.key]!;
        if (row.name == m.name) continue;
        await dao.patch(
          _db.muscles,
          row.id,
          MusclesCompanion(name: Value(m.name)),
          now,
        );
      }

      final equipmentOrder = {
        for (final (i, q) in seed.equipment.indexed) q.key: i,
      };
      for (final q in plan.equipmentToInsert) {
        await dao.insertSynced(
          _db.equipment,
          EquipmentCompanion(
            id: Value(_newId()),
            name: Value(q.name),
            seedKey: Value(q.key),
            position: Value(equipmentOrder[q.key]!),
          ),
          now,
        );
      }
      final equipmentByKey = {for (final q in equipmentRows) q.seedKey!: q};
      for (final q in plan.equipmentToUpdate) {
        final row = equipmentByKey[q.key]!;
        if (row.name == q.name) continue;
        await dao.patch(
          _db.equipment,
          row.id,
          EquipmentCompanion(name: Value(q.name)),
          now,
        );
      }

      for (final v in plan.movementsToInsert) {
        await dao.insertSynced(
          _db.movements,
          MovementsCompanion(
            id: Value(_newId()),
            name: Value(v.name),
            seedKey: Value(v.key),
          ),
          now,
        );
      }
      final movementByKey = {for (final v in movementRows) v.seedKey!: v};
      for (final v in plan.movementsToUpdate) {
        final row = movementByKey[v.key]!;
        if (row.name == v.name) continue;
        await dao.patch(
          _db.movements,
          row.id,
          MovementsCompanion(name: Value(v.name)),
          now,
        );
      }

      await _importExercises(plan, exerciseRows, now);

      await _db.personalDao.putSetting(
        SettingKeys.seedKnownKeys,
        jsonEncode({...knownKeys, ...seedKeysOf(seed)}.toList()..sort()),
        now,
      );
      await _db.personalDao.putSetting(
        SettingKeys.seedVersion,
        '${seed.version}',
        now,
      );
    });
    return true;
  }

  Future<void> _importExercises(
    SeedMergePlan plan,
    List<ExerciseRow> existing,
    DateTime now,
  ) async {
    final dao = _db.catalogueDao;
    final links = ExerciseLinks(_db, _newId);
    // Seed key → id of the rows that still exist.
    final muscleIds = {
      for (final m in await dao.seededMuscles())
        if (m.deletedAt == null) m.seedKey!: m.id,
    };
    final equipmentIds = {
      for (final q in await dao.seededEquipment())
        if (q.deletedAt == null) q.seedKey!: q.id,
    };
    final movementIds = {
      for (final v in await dao.seededMovements())
        if (v.deletedAt == null) v.seedKey!: v.id,
    };

    Future<void> writeLinks(String id, SeedExercise exercise) async {
      await links.setMuscles(
        id,
        [for (final k in exercise.primaryMuscles) ?muscleIds[k]],
        [for (final k in exercise.secondaryMuscles) ?muscleIds[k]],
        now,
      );
      await links.setEquipment(id, [
        for (final k in exercise.equipment) ?equipmentIds[k],
      ], now);
    }

    for (final exercise in plan.exercisesToInsert) {
      final id = _newId();
      await dao.insertSynced(
        _db.exercises,
        ExercisesCompanion(
          id: Value(id),
          name: Value(exercise.name),
          description: Value(exercise.description),
          image: Value(_image(exercise.images?.start)),
          imageEnd: Value(_image(exercise.images?.end)),
          measure: Value(exercise.measure),
          movementId: Value(movementIds[exercise.movement]),
          aliases: Value(jsonEncode(exercise.aliases)),
          seedKey: Value(exercise.key),
        ),
        now,
      );
      await writeLinks(id, exercise);
    }

    final rows = {for (final e in existing) e.seedKey!: e};
    for (final exercise in plan.exercisesToUpdate) {
      final row = rows[exercise.key]!;
      final image = _image(exercise.images?.start);
      final imageEnd = _image(exercise.images?.end);
      final movementId = movementIds[exercise.movement];
      final aliases = jsonEncode(exercise.aliases);
      final changed =
          row.name != exercise.name ||
          row.description != exercise.description ||
          row.measure != exercise.measure ||
          row.image != image ||
          row.imageEnd != imageEnd ||
          row.movementId != movementId ||
          row.aliases != aliases;
      if (changed) {
        await dao.patch(
          _db.exercises,
          row.id,
          ExercisesCompanion(
            name: Value(exercise.name),
            description: Value(exercise.description),
            image: Value(image),
            imageEnd: Value(imageEnd),
            measure: Value(exercise.measure),
            movementId: Value(movementId),
            aliases: Value(aliases),
          ),
          now,
        );
      }
      await writeLinks(row.id, exercise);
    }
  }

  String? _image(String? file) => file == null ? null : SeedImage(file).raw;

  Set<String> _decodeKeys(String? json) {
    if (json == null || json.isEmpty) return {};
    return {for (final key in jsonDecode(json) as List<dynamic>) key as String};
  }
}
