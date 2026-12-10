import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:my_bodybuilding_program/core/db/app_database.dart';
import 'package:my_bodybuilding_program/core/db/daos/exercise_links.dart';
import 'package:my_bodybuilding_program/core/db/database_provider.dart';
import 'package:my_bodybuilding_program/core/utils/clock.dart';
import 'package:my_bodybuilding_program/core/utils/ids.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'catalogue_repository.g.dart';

/// Thrown when an exercise, muscle or unit that is in use is deleted.
class InUseException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Catalogue layer (exercises, muscles) and the personal exercise notes.
class CatalogueRepository {
  new(this._db, this._clock, this._newId) : _links = ExerciseLinks(_db, _newId);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _newId;
  final ExerciseLinks _links;

  // ---------------------------------------------------------------- muscles

  /// Every muscle (hidden ones included), in display order.
  Stream<List<Muscle>> watchMuscles() =>
      _db.catalogueDao.watching([_db.muscles], getMuscles);

  Future<List<Muscle>> getMuscles() async => [
    for (final row in await _db.catalogueDao.allMuscles()) _muscle(row),
  ];

  Future<String> addMuscle(String name) async {
    final id = _newId();
    await _db.catalogueDao.insertSynced(
      _db.muscles,
      MusclesCompanion(
        id: Value(id),
        name: Value(name.trim()),
        position: Value(await _db.catalogueDao.nextMusclePosition()),
      ),
      _clock(),
    );
    return id;
  }

  /// Renames a muscle. Its id is stable, so filters and charts keep working.
  Future<void> renameMuscle(String id, String name) => _db.catalogueDao.patch(
    _db.muscles,
    id,
    MusclesCompanion(name: Value(name.trim()), userModified: const Value(true)),
    _clock(),
  );

  Future<void> setMuscleHidden(String id, {required bool hidden}) =>
      _db.catalogueDao.patch(
        _db.muscles,
        id,
        MusclesCompanion(
          hidden: Value(hidden),
          userModified: const Value(true),
        ),
        _clock(),
      );

  /// Deletes a muscle no exercise uses. One in use can only be hidden.
  Future<void> deleteMuscle(String id) async {
    final counts = await exerciseCountByMuscle();
    if ((counts[id] ?? 0) > 0) {
      throw const InUseException(
        'This muscle is used by exercises; hide it instead.',
      );
    }
    await _db.catalogueDao.softDelete(_db.muscles, id, _clock());
  }

  /// Number of exercises (archived ones included) tagged with each muscle.
  Future<Map<String, int>> exerciseCountByMuscle() async {
    final exerciseIds = {
      for (final e in await _db.catalogueDao.allExercises()) e.id,
    };
    final counts = <String, int>{};
    for (final link in await _db.catalogueDao.muscleLinks()) {
      if (!exerciseIds.contains(link.exerciseId)) continue;
      counts.update(link.muscleId, (c) => c + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  Stream<Map<String, int>> watchExerciseCountByMuscle() => _db.catalogueDao
      .watching([_db.exercises, _db.exerciseMuscles], exerciseCountByMuscle);

  // -------------------------------------------------------------- equipment

  /// Every equipment entry (hidden ones included), in display order.
  Stream<List<EquipmentItem>> watchEquipment() =>
      _db.catalogueDao.watching([_db.equipment], getEquipment);

  Future<List<EquipmentItem>> getEquipment() async => [
    for (final row in await _db.catalogueDao.allEquipment())
      EquipmentItem(
        id: row.id,
        name: row.name,
        hidden: row.hidden,
        seedKey: row.seedKey,
        userModified: row.userModified,
        position: row.position,
      ),
  ];

  Future<String> addEquipment(String name) async {
    final id = _newId();
    await _db.catalogueDao.insertSynced(
      _db.equipment,
      EquipmentCompanion(
        id: Value(id),
        name: Value(name.trim()),
        position: Value(await _db.catalogueDao.nextEquipmentPosition()),
      ),
      _clock(),
    );
    return id;
  }

  Future<void> renameEquipment(String id, String name) =>
      _db.catalogueDao.patch(
        _db.equipment,
        id,
        EquipmentCompanion(
          name: Value(name.trim()),
          userModified: const Value(true),
        ),
        _clock(),
      );

  Future<void> setEquipmentHidden(String id, {required bool hidden}) =>
      _db.catalogueDao.patch(
        _db.equipment,
        id,
        EquipmentCompanion(
          hidden: Value(hidden),
          userModified: const Value(true),
        ),
        _clock(),
      );

  /// Deletes an equipment entry no exercise uses; one in use can only be
  /// hidden.
  Future<void> deleteEquipment(String id) async {
    if (((await exerciseCountByEquipment())[id] ?? 0) > 0) {
      throw const InUseException(
        'This equipment is used by exercises; hide it instead.',
      );
    }
    await _db.catalogueDao.softDelete(_db.equipment, id, _clock());
  }

  /// Number of exercises (archived ones included) using each equipment.
  Future<Map<String, int>> exerciseCountByEquipment() async {
    final exerciseIds = {
      for (final e in await _db.catalogueDao.allExercises()) e.id,
    };
    final counts = <String, int>{};
    for (final link in await _db.catalogueDao.equipmentLinks()) {
      if (!exerciseIds.contains(link.exerciseId)) continue;
      counts.update(link.equipmentId, (c) => c + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  Stream<Map<String, int>> watchExerciseCountByEquipment() =>
      _db.catalogueDao.watching([
        _db.exercises,
        _db.exerciseEquipment,
      ], exerciseCountByEquipment);

  // -------------------------------------------------------------- movements

  /// Every movement (hidden ones included), A–Z.
  Stream<List<Movement>> watchMovements() =>
      _db.catalogueDao.watching([_db.movements], getMovements);

  Future<List<Movement>> getMovements() async => [
    for (final row in await _db.catalogueDao.allMovements())
      Movement(
        id: row.id,
        name: row.name,
        hidden: row.hidden,
        seedKey: row.seedKey,
        userModified: row.userModified,
      ),
  ];

  Future<String> addMovement(String name) async {
    final id = _newId();
    await _db.catalogueDao.insertSynced(
      _db.movements,
      MovementsCompanion(id: Value(id), name: Value(name.trim())),
      _clock(),
    );
    return id;
  }

  Future<void> renameMovement(String id, String name) => _db.catalogueDao.patch(
    _db.movements,
    id,
    MovementsCompanion(
      name: Value(name.trim()),
      userModified: const Value(true),
    ),
    _clock(),
  );

  Future<void> setMovementHidden(String id, {required bool hidden}) =>
      _db.catalogueDao.patch(
        _db.movements,
        id,
        MovementsCompanion(
          hidden: Value(hidden),
          userModified: const Value(true),
        ),
        _clock(),
      );

  /// Deletes a movement no exercise uses; one in use can only be hidden.
  Future<void> deleteMovement(String id) async {
    if (((await exerciseCountByMovement())[id] ?? 0) > 0) {
      throw const InUseException(
        'This movement is used by exercises; hide it instead.',
      );
    }
    await _db.catalogueDao.softDelete(_db.movements, id, _clock());
  }

  /// Number of exercises (archived ones included) under each movement.
  Future<Map<String, int>> exerciseCountByMovement() async {
    final counts = <String, int>{};
    for (final e in await _db.catalogueDao.allExercises()) {
      final id = e.movementId;
      if (id == null) continue;
      counts.update(id, (c) => c + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  Stream<Map<String, int>> watchExerciseCountByMovement() =>
      _db.catalogueDao.watching([_db.exercises], exerciseCountByMovement);

  // -------------------------------------------------------------- exercises

  /// Every exercise, archived ones included.
  Stream<List<Exercise>> watchExercises() => _db.catalogueDao.watching([
    _db.exercises,
    _db.exerciseMuscles,
    _db.exerciseEquipment,
  ], getExercises);

  Future<List<Exercise>> getExercises() async {
    final muscles = <String, List<ExerciseMuscleRow>>{};
    for (final link in await _db.catalogueDao.muscleLinks()) {
      muscles.putIfAbsent(link.exerciseId, () => []).add(link);
    }
    final equipment = <String, List<String>>{};
    for (final link in await _db.catalogueDao.equipmentLinks()) {
      equipment.putIfAbsent(link.exerciseId, () => []).add(link.equipmentId);
    }
    return [
      for (final row in await _db.catalogueDao.allExercises())
        _exercise(row, muscles[row.id] ?? const [], equipment[row.id]),
    ];
  }

  Stream<Exercise?> watchExercise(String id) => _db.catalogueDao.watching([
    _db.exercises,
    _db.exerciseMuscles,
    _db.exerciseEquipment,
  ], () => getExercise(id));

  Future<Exercise?> getExercise(String id) async {
    final row = await _db.catalogueDao.exerciseById(id);
    if (row == null) return null;
    return _exercise(row, await _db.catalogueDao.muscleLinks(exerciseId: id), [
      for (final link in await _db.catalogueDao.equipmentLinks(exerciseId: id))
        link.equipmentId,
    ]);
  }

  /// Adds one of the user's own exercises.
  Future<String> createExercise(ExerciseDraft input) async {
    final draft = input.normalized;
    final id = _newId();
    await _db.transaction(() async {
      final now = _clock();
      await _db.catalogueDao.insertSynced(
        _db.exercises,
        ExercisesCompanion(
          id: Value(id),
          name: Value(draft.name.trim()),
          description: Value(draft.description.trim()),
          image: Value(draft.image?.raw),
          imageEnd: Value(draft.endImage?.raw),
          movementId: Value(draft.movementId),
          measure: Value(draft.measure),
        ),
        now,
      );
      await _setLinks(id, draft, now);
    });
    return id;
  }

  /// Edits an exercise. A pre-filled one becomes user-modified, so a seed
  /// update never overwrites it. History follows the id, not the name.
  Future<void> updateExercise(String id, ExerciseDraft input) {
    final draft = input.normalized;
    return _db.transaction(() async {
      final now = _clock();
      await _db.catalogueDao.patch(
        _db.exercises,
        id,
        ExercisesCompanion(
          name: Value(draft.name.trim()),
          description: Value(draft.description.trim()),
          image: Value(draft.image?.raw),
          imageEnd: Value(draft.endImage?.raw),
          movementId: Value(draft.movementId),
          measure: Value(draft.measure),
          userModified: const Value(true),
        ),
        now,
      );
      await _setLinks(id, draft, now);
    });
  }

  /// Hides an exercise from pickers and the list; history and charts keep it.
  Future<void> archiveExercise(String id) => _db.catalogueDao.patch(
    _db.exercises,
    id,
    ExercisesCompanion(archivedAt: Value(_clock())),
    _clock(),
  );

  Future<void> restoreExercise(String id) => _db.catalogueDao.patch(
    _db.exercises,
    id,
    const ExercisesCompanion(archivedAt: Value(null)),
    _clock(),
  );

  /// Workouts or personal records: either one means the exercise can only
  /// be archived and its measure can't change.
  Future<bool> exerciseHasHistory(String id) async =>
      await _db.historyDao.exerciseHasHistory(id) ||
      await _db.personalDao.exerciseHasPersonalRecords(id);

  /// Deletes an exercise that has never been done (it is also removed from
  /// the sessions that planned it). One with history can only be archived.
  Future<void> deleteExercise(String id) async {
    if (await exerciseHasHistory(id)) {
      throw const InUseException(
        'This exercise has history; archive it instead.',
      );
    }
    final now = _clock();
    await _db.transaction(() async {
      final planned = await (_db.select(
        _db.sessionExercises,
      )..where((t) => t.exerciseId.equals(id) & t.deletedAt.isNull())).get();
      for (final row in planned) {
        await _db.planDao.softDeleteWhere(
          _db.plannedSets,
          (t) => t.sessionExerciseId.equals(row.id),
          now,
        );
        await _db.planDao.softDelete(_db.sessionExercises, row.id, now);
      }
      await _db.catalogueDao.softDeleteWhere(
        _db.exerciseMuscles,
        (t) => t.exerciseId.equals(id),
        now,
      );
      await _db.catalogueDao.softDeleteWhere(
        _db.exerciseEquipment,
        (t) => t.exerciseId.equals(id),
        now,
      );
      await _db.catalogueDao.softDeleteWhere(
        _db.exerciseNotes,
        (t) => t.exerciseId.equals(id),
        now,
      );
      await _db.catalogueDao.softDelete(_db.exercises, id, now);
    });
  }

  Future<void> _setLinks(String id, ExerciseDraft draft, DateTime now) async {
    await _links.setMuscles(
      id,
      draft.primaryMuscleIds,
      draft.secondaryMuscleIds,
      now,
    );
    await _links.setEquipment(id, draft.equipmentIds, now);
  }

  // ------------------------------------------------------------------ notes

  /// The user's notes/setup per exercise id (exercises without notes are
  /// absent). Editing the catalogue never touches them.
  Stream<Map<String, String>> watchNotes() =>
      _db.catalogueDao.watching([_db.exerciseNotes], getNotes);

  Future<Map<String, String>> getNotes() async => {
    for (final row in await _db.catalogueDao.allNotes())
      if (row.notes.trim().isNotEmpty) row.exerciseId: row.notes,
  };

  Future<void> saveNote(String exerciseId, String notes) async {
    final now = _clock();
    final existing = await _db.catalogueDao.noteOf(exerciseId);
    if (existing == null) {
      await _db.catalogueDao.insertSynced(
        _db.exerciseNotes,
        ExerciseNotesCompanion(
          id: Value(_newId()),
          exerciseId: Value(exerciseId),
          notes: Value(notes.trim()),
        ),
        now,
      );
    } else {
      await _db.catalogueDao.patch(
        _db.exerciseNotes,
        existing.id,
        ExerciseNotesCompanion(
          notes: Value(notes.trim()),
          deletedAt: const Value(null),
        ),
        now,
      );
    }
  }

  // ---------------------------------------------------------------- mappers

  Muscle _muscle(MuscleRow row) => Muscle(
    id: row.id,
    name: row.name,
    hidden: row.hidden,
    seedKey: row.seedKey,
    userModified: row.userModified,
    position: row.position,
  );

  Exercise _exercise(
    ExerciseRow row,
    List<ExerciseMuscleRow> links,
    List<String>? equipmentIds,
  ) => Exercise(
    id: row.id,
    name: row.name,
    description: row.description,
    image: ExerciseImage.parse(row.image),
    endImage: ExerciseImage.parse(row.imageEnd),
    movementId: row.movementId,
    equipmentIds: equipmentIds ?? const [],
    aliases: _aliases(row.aliases),
    measure: row.measure,
    primaryMuscleIds: [
      for (final l in links)
        if (l.role == MuscleRole.primary) l.muscleId,
    ],
    secondaryMuscleIds: [
      for (final l in links)
        if (l.role == MuscleRole.secondary) l.muscleId,
    ],
    seedKey: row.seedKey,
    userModified: row.userModified,
    archivedAt: row.archivedAt,
  );
}

List<String> _aliases(String json) {
  try {
    return [
      for (final a in jsonDecode(json) as List<dynamic>)
        if (a is String) a,
    ];
  } on FormatException {
    return const [];
  }
}

@Riverpod(keepAlive: true)
CatalogueRepository catalogueRepository(Ref ref) => CatalogueRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
);
