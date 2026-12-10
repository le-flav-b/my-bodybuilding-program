import 'package:drift/drift.dart';
import 'package:my_bodybuilding_program/core/db/tables/synced_table.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';

/// Catalogue layer: describes movements, holds none of the user's numbers.
@DataClassName('MuscleRow')
class Muscles extends Table with SyncedTable {
  TextColumn get name => text()();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  TextColumn get seedKey => text().nullable().unique()();
  BoolColumn get userModified => boolean().withDefault(const Constant(false))();

  /// Display order (seed order first, the user's own muscles after).
  IntColumn get position => integer().withDefault(const Constant(0))();
}

/// Equipment used by exercises (v1.0.5): seeded, managed like muscles.
@DataClassName('EquipmentRow')
class Equipment extends Table with SyncedTable {
  TextColumn get name => text()();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  TextColumn get seedKey => text().nullable().unique()();
  BoolColumn get userModified => boolean().withDefault(const Constant(false))();

  /// Display order (seed order first, the user's own after).
  IntColumn get position => integer().withDefault(const Constant(0))();
}

/// Base movements (v1.0.5): they group exercises in the catalogue and the
/// picker only (no combined progress). Shown A–Z.
@DataClassName('MovementRow')
class Movements extends Table with SyncedTable {
  TextColumn get name => text()();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  TextColumn get seedKey => text().nullable().unique()();
  BoolColumn get userModified => boolean().withDefault(const Constant(false))();
}

@DataClassName('ExerciseRow')
class Exercises extends Table with SyncedTable {
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();

  /// Start image: `seed:<file>` for a bundled illustration, `user:<file>`
  /// for a photo in private app storage, null for none (placeholder by
  /// primary muscle).
  TextColumn get image => text().nullable()();

  /// End image (v1.0.5), same format; null for one image only.
  TextColumn get imageEnd => text().nullable()();
  TextColumn get measure => textEnum<Measure>()();

  /// The movement the exercise is grouped under (v1.0.5).
  TextColumn get movementId => text().nullable().references(Movements, #id)();

  /// Other names, a JSON list of strings (v1.0.5); searched.
  TextColumn get aliases => text().withDefault(const Constant('[]'))();
  TextColumn get seedKey => text().nullable().unique()();
  BoolColumn get userModified => boolean().withDefault(const Constant(false))();
  DateTimeColumn get archivedAt => dateTime().nullable()();
}

@DataClassName('ExerciseMuscleRow')
@TableIndex(name: 'exercise_muscles_exercise', columns: {#exerciseId})
class ExerciseMuscles extends Table with SyncedTable {
  TextColumn get exerciseId => text().references(Exercises, #id)();
  TextColumn get muscleId => text().references(Muscles, #id)();
  TextColumn get role => textEnum<MuscleRole>()();

  /// Order within the role; the first primary muscle picks the placeholder.
  IntColumn get position => integer().withDefault(const Constant(0))();
}

/// The equipment of an exercise (v1.0.5); the first is the main one.
@DataClassName('ExerciseEquipmentRow')
@TableIndex(name: 'exercise_equipment_exercise', columns: {#exerciseId})
class ExerciseEquipment extends Table with SyncedTable {
  TextColumn get exerciseId => text().references(Exercises, #id)();
  TextColumn get equipmentId => text().references(Equipment, #id)();
  IntColumn get position => integer().withDefault(const Constant(0))();
}
