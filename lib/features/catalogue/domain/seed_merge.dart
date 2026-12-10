import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';

part 'seed_merge.freezed.dart';
part 'seed_merge.g.dart';

/// The bundled catalogue file (`assets/seed/catalogue.json`).
@freezed
abstract class SeedFile with _$SeedFile {
  const factory({
    required int version,
    required List<SeedEntry> muscles,
    required List<SeedEntry> equipment,
    required List<SeedEntry> movements,
    required List<SeedExercise> exercises,
  }) = _SeedFile;

  factory fromJson(Map<String, dynamic> json) => _$SeedFileFromJson(json);
}

/// A muscle, an equipment or a movement of the seed.
@freezed
abstract class SeedEntry with _$SeedEntry {
  const factory({required String key, required String name}) = _SeedEntry;

  factory fromJson(Map<String, dynamic> json) => _$SeedEntryFromJson(json);
}

/// The bundled images of an exercise: start, and end unless it is a static
/// hold.
@freezed
abstract class SeedImages with _$SeedImages {
  const factory({required String start, String? end}) = _SeedImages;

  factory fromJson(Map<String, dynamic> json) => _$SeedImagesFromJson(json);
}

@freezed
abstract class SeedExercise with _$SeedExercise {
  const factory({
    required String key,
    required String name,
    required String description,
    required Measure measure,
    required String movement,
    required List<String> equipment,
    @JsonKey(name: 'primary_muscles') required List<String> primaryMuscles,
    @JsonKey(name: 'secondary_muscles')
    @Default(<String>[])
    List<String> secondaryMuscles,
    @Default(<String>[]) List<String> aliases,
    SeedImages? images,
  }) = _SeedExercise;

  factory fromJson(Map<String, dynamic> json) => _$SeedExerciseFromJson(json);
}

/// What the database already knows about a seeded row.
@freezed
abstract class SeededRowState with _$SeededRowState {
  const factory({
    required String seedKey,
    required bool userModified,
    required bool deleted,
  }) = _SeededRowState;
}

/// What an import has to do.
@freezed
abstract class SeedMergePlan with _$SeedMergePlan {
  const factory({
    required List<SeedEntry> musclesToInsert,
    required List<SeedEntry> musclesToUpdate,
    required List<SeedEntry> equipmentToInsert,
    required List<SeedEntry> equipmentToUpdate,
    required List<SeedEntry> movementsToInsert,
    required List<SeedEntry> movementsToUpdate,
    required List<SeedExercise> exercisesToInsert,
    required List<SeedExercise> exercisesToUpdate,
  }) = _SeedMergePlan;
  const new _();

  bool get isEmpty =>
      musclesToInsert.isEmpty &&
      musclesToUpdate.isEmpty &&
      equipmentToInsert.isEmpty &&
      equipmentToUpdate.isEmpty &&
      movementsToInsert.isEmpty &&
      movementsToUpdate.isEmpty &&
      exercisesToInsert.isEmpty &&
      exercisesToUpdate.isEmpty;
}

/// Thrown when the seed file is inconsistent.
class SeedFormatException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => 'SeedFormatException: $message';
}

/// Checks keys and references of [seed]. [imageExists] tells whether a
/// bundled image file is present.
void validateSeed(SeedFile seed, {bool Function(String file)? imageExists}) {
  Set<String> entries(List<SeedEntry> list, String kind) {
    final keys = <String>{};
    for (final m in list) {
      if (!keys.add(m.key)) {
        throw SeedFormatException('Duplicate $kind key "${m.key}"');
      }
      if (m.name.trim().isEmpty) {
        throw SeedFormatException('$kind "${m.key}" has no name');
      }
    }
    return keys;
  }

  final muscleKeys = entries(seed.muscles, 'muscle');
  final equipmentKeys = entries(seed.equipment, 'equipment');
  final movementKeys = entries(seed.movements, 'movement');
  final exerciseKeys = <String>{};
  for (final e in seed.exercises) {
    if (!exerciseKeys.add(e.key)) {
      throw SeedFormatException('Duplicate exercise key "${e.key}"');
    }
    if (e.name.trim().isEmpty) {
      throw SeedFormatException('Exercise "${e.key}" has no name');
    }
    if (e.primaryMuscles.isEmpty) {
      throw SeedFormatException('Exercise "${e.key}" has no primary muscle');
    }
    for (final m in [...e.primaryMuscles, ...e.secondaryMuscles]) {
      if (!muscleKeys.contains(m)) {
        throw SeedFormatException(
          'Exercise "${e.key}" references unknown muscle "$m"',
        );
      }
    }
    if (e.primaryMuscles.toSet().intersection(e.secondaryMuscles.toSet())
        case final both when both.isNotEmpty) {
      throw SeedFormatException(
        'Exercise "${e.key}" has ${both.join(', ')} as primary and secondary',
      );
    }
    if (!movementKeys.contains(e.movement)) {
      throw SeedFormatException(
        'Exercise "${e.key}" references unknown movement "${e.movement}"',
      );
    }
    if (e.equipment.isEmpty) {
      throw SeedFormatException('Exercise "${e.key}" has no equipment');
    }
    for (final q in e.equipment) {
      if (!equipmentKeys.contains(q)) {
        throw SeedFormatException(
          'Exercise "${e.key}" references unknown equipment "$q"',
        );
      }
    }
    for (final image in [?e.images?.start, ?e.images?.end]) {
      if (imageExists != null && !imageExists(image)) {
        throw SeedFormatException(
          'Exercise "${e.key}" references missing image "$image"',
        );
      }
    }
  }
}

/// The seed import rule (Notion > Data & Sync > Pre-filled catalogue):
///
/// - a seed_key never seen before is inserted;
/// - an existing seeded row is updated only if the user never edited it;
/// - a row the user deleted is never re-created ([knownKeys] remembers every
///   key ever imported, even after the deleted row is purged).
SeedMergePlan planSeedMerge({
  required SeedFile seed,
  required Map<String, SeededRowState> muscles,
  required Map<String, SeededRowState> exercises,
  required Set<String> knownKeys,
  Map<String, SeededRowState> equipment = const {},
  Map<String, SeededRowState> movements = const {},
}) {
  List<T> toInsert<T>(
    Iterable<T> items,
    String Function(T) key,
    Map<String, SeededRowState> existing,
    String prefix,
  ) => [
    for (final item in items)
      if (!existing.containsKey(key(item)) &&
          !knownKeys.contains('$prefix${key(item)}'))
        item,
  ];

  List<T> toUpdate<T>(
    Iterable<T> items,
    String Function(T) key,
    Map<String, SeededRowState> existing,
  ) => [
    for (final item in items)
      if (existing[key(item)] case final row?
          when !row.deleted && !row.userModified)
        item,
  ];

  return SeedMergePlan(
    musclesToInsert: toInsert(
      seed.muscles,
      (m) => m.key,
      muscles,
      muscleKeyPrefix,
    ),
    musclesToUpdate: toUpdate(seed.muscles, (m) => m.key, muscles),
    equipmentToInsert: toInsert(
      seed.equipment,
      (q) => q.key,
      equipment,
      equipmentKeyPrefix,
    ),
    equipmentToUpdate: toUpdate(seed.equipment, (q) => q.key, equipment),
    movementsToInsert: toInsert(
      seed.movements,
      (v) => v.key,
      movements,
      movementKeyPrefix,
    ),
    movementsToUpdate: toUpdate(seed.movements, (v) => v.key, movements),
    exercisesToInsert: toInsert(
      seed.exercises,
      (e) => e.key,
      exercises,
      exerciseKeyPrefix,
    ),
    exercisesToUpdate: toUpdate(seed.exercises, (e) => e.key, exercises),
  );
}

/// Prefixes used in the "known keys" set, since muscles, equipment,
/// movements and exercises have separate key spaces.
const String muscleKeyPrefix = 'm:';
const String equipmentKeyPrefix = 'q:';
const String movementKeyPrefix = 'v:';
const String exerciseKeyPrefix = 'e:';

/// Every key of [seed], prefixed, to add to the known keys after an import.
Set<String> seedKeysOf(SeedFile seed) => {
  for (final m in seed.muscles) '$muscleKeyPrefix${m.key}',
  for (final q in seed.equipment) '$equipmentKeyPrefix${q.key}',
  for (final v in seed.movements) '$movementKeyPrefix${v.key}',
  for (final e in seed.exercises) '$exerciseKeyPrefix${e.key}',
};
