import 'package:drift/drift.dart';
import 'package:my_bodybuilding_program/core/db/app_database.dart';
import 'package:my_bodybuilding_program/core/utils/ids.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';

/// Writes the muscle and equipment links of an exercise, reusing existing
/// rows (deleted ones too) so a rewrite doesn't pile up rows. Shared by the
/// catalogue repository and the seed import.
class ExerciseLinks {
  new(this._db, this._newId);

  final AppDatabase _db;
  final IdGenerator _newId;

  /// Muscles: [primary] then [secondary] (a muscle in both stays primary).
  Future<void> setMuscles(
    String exerciseId,
    List<String> primary,
    List<String> secondary,
    DateTime now,
  ) async {
    final dao = _db.catalogueDao;
    final wanted = <(String, MuscleRole, int)>[
      for (final (i, m) in primary.indexed) (m, MuscleRole.primary, i),
      for (final (i, m) in secondary.indexed)
        if (!primary.contains(m)) (m, MuscleRole.secondary, i),
    ];
    final slots = await dao.muscleLinkSlots(exerciseId);
    for (final (i, (muscleId, role, position)) in wanted.indexed) {
      if (i < slots.length) {
        final slot = slots[i];
        final same =
            slot.deletedAt == null &&
            slot.muscleId == muscleId &&
            slot.role == role &&
            slot.position == position;
        if (same) continue;
        await dao.patch(
          _db.exerciseMuscles,
          slot.id,
          ExerciseMusclesCompanion(
            muscleId: Value(muscleId),
            role: Value(role),
            position: Value(position),
            deletedAt: const Value(null),
          ),
          now,
        );
      } else {
        await dao.insertSynced(
          _db.exerciseMuscles,
          ExerciseMusclesCompanion(
            id: Value(_newId()),
            exerciseId: Value(exerciseId),
            muscleId: Value(muscleId),
            role: Value(role),
            position: Value(position),
          ),
          now,
        );
      }
    }
    for (final slot in slots.skip(wanted.length)) {
      if (slot.deletedAt == null) {
        await dao.softDelete(_db.exerciseMuscles, slot.id, now);
      }
    }
  }

  /// Equipment in order; the first is the main one.
  Future<void> setEquipment(
    String exerciseId,
    List<String> equipmentIds,
    DateTime now,
  ) async {
    final dao = _db.catalogueDao;
    final wanted = equipmentIds.toSet().toList();
    final slots = await dao.equipmentLinkSlots(exerciseId);
    for (final (i, equipmentId) in wanted.indexed) {
      if (i < slots.length) {
        final slot = slots[i];
        final same =
            slot.deletedAt == null &&
            slot.equipmentId == equipmentId &&
            slot.position == i;
        if (same) continue;
        await dao.patch(
          _db.exerciseEquipment,
          slot.id,
          ExerciseEquipmentCompanion(
            equipmentId: Value(equipmentId),
            position: Value(i),
            deletedAt: const Value(null),
          ),
          now,
        );
      } else {
        await dao.insertSynced(
          _db.exerciseEquipment,
          ExerciseEquipmentCompanion(
            id: Value(_newId()),
            exerciseId: Value(exerciseId),
            equipmentId: Value(equipmentId),
            position: Value(i),
          ),
          now,
        );
      }
    }
    for (final slot in slots.skip(wanted.length)) {
      if (slot.deletedAt == null) {
        await dao.softDelete(_db.exerciseEquipment, slot.id, now);
      }
    }
  }
}
