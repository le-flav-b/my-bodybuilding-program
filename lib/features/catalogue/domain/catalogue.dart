import 'package:freezed_annotation/freezed_annotation.dart';

part 'catalogue.freezed.dart';

/// How an exercise is measured.
enum Measure { reps, time }

/// How much a muscle is involved in an exercise.
enum MuscleRole { primary, secondary }

/// An entry of the muscle list used to tag exercises.
@freezed
abstract class Muscle with _$Muscle {
  const factory({
    required String id,
    required String name,
    @Default(false) bool hidden,
    String? seedKey,
    @Default(false) bool userModified,
    @Default(0) int position,
  }) = _Muscle;
}

/// An entry of the equipment list (v1.0.5): seeded, managed like muscles.
@freezed
abstract class EquipmentItem with _$EquipmentItem {
  const factory({
    required String id,
    required String name,
    @Default(false) bool hidden,
    String? seedKey,
    @Default(false) bool userModified,
    @Default(0) int position,
  }) = _EquipmentItem;
}

/// A base movement (v1.0.5): groups exercises in the catalogue and the
/// picker. Grouping only: nothing is combined across a movement.
@freezed
abstract class Movement with _$Movement {
  const factory({
    required String id,
    required String name,
    @Default(false) bool hidden,
    String? seedKey,
    @Default(false) bool userModified,
  }) = _Movement;
}

/// Where an exercise picture comes from.
@immutable
sealed class ExerciseImage {
  const new(this.file);

  /// Parses the stored form (`seed:<file>` or `user:<file>`).
  static ExerciseImage? parse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith(_seedPrefix)) {
      return SeedImage(raw.substring(_seedPrefix.length));
    }
    if (raw.startsWith(_userPrefix)) {
      return UserImage(raw.substring(_userPrefix.length));
    }
    return null;
  }

  static const String _seedPrefix = 'seed:';
  static const String _userPrefix = 'user:';

  final String file;

  /// The stored form.
  String get raw => switch (this) {
    SeedImage() => '$_seedPrefix$file',
    UserImage() => '$_userPrefix$file',
  };

  @override
  bool operator ==(Object other) =>
      other is ExerciseImage &&
      other.runtimeType == runtimeType &&
      other.file == file;

  @override
  int get hashCode => Object.hash(runtimeType, file);

  @override
  String toString() => raw;
}

/// An illustration bundled with the app (`assets/seed/images/<file>`).
final class SeedImage extends ExerciseImage {
  const new(super.file);

  String get assetPath => 'assets/seed/images/$file';
}

/// A photo taken or picked by the user, in private app storage.
final class UserImage extends ExerciseImage {
  const new(super.file);
}

/// A movement of the catalogue. Holds none of the user's numbers.
@freezed
abstract class Exercise with _$Exercise {
  const factory({
    required String id,
    required String name,
    required Measure measure,
    @Default('') String description,

    /// Start image (the thumbnail).
    ExerciseImage? image,

    /// End image; null when there is one image only.
    ExerciseImage? endImage,
    String? movementId,

    /// The first one is the main equipment.
    @Default(<String>[]) List<String> equipmentIds,
    @Default(<String>[]) List<String> aliases,
    @Default(<String>[]) List<String> primaryMuscleIds,
    @Default(<String>[]) List<String> secondaryMuscleIds,
    String? seedKey,
    @Default(false) bool userModified,
    DateTime? archivedAt,
  }) = _Exercise;
  const new _();

  bool get isArchived => archivedAt != null;
  bool get isSeeded => seedKey != null;

  /// The muscle that picks the placeholder image, if any.
  String? get mainMuscleId =>
      primaryMuscleIds.isEmpty ? null : primaryMuscleIds.first;

  /// The images to show: start then end, none, one or two.
  List<ExerciseImage> get images => [?image, ?endImage];

  /// Whether [muscleId] is tagged on this exercise (any role).
  bool targets(String muscleId) =>
      primaryMuscleIds.contains(muscleId) ||
      secondaryMuscleIds.contains(muscleId);
}

/// The fields of an exercise the user edits (create or update).
@freezed
abstract class ExerciseDraft with _$ExerciseDraft {
  const factory({
    required String name,
    required Measure measure,
    @Default('') String description,
    ExerciseImage? image,
    ExerciseImage? endImage,
    String? movementId,
    @Default(<String>[]) List<String> equipmentIds,
    @Default(<String>[]) List<String> primaryMuscleIds,
    @Default(<String>[]) List<String> secondaryMuscleIds,
  }) = _ExerciseDraft;
  const new _();

  /// An end image never exists without a start image: a lone end image
  /// becomes the start image.
  ExerciseDraft get normalized => image == null && endImage != null
      ? copyWith(image: endImage, endImage: null)
      : this;
}

/// Filters the catalogue: search (name, aliases, movement name), muscle and
/// equipment filters, archived toggle. Within a filter any selected entry
/// matches; both filters must match. Sorted by name.
List<Exercise> filterExercises(
  Iterable<Exercise> exercises, {
  String query = '',
  Set<String> muscleIds = const {},
  Set<String> equipmentIds = const {},
  bool archived = false,
  Map<String, String> movementNames = const {},
}) {
  final needle = query.trim().toLowerCase();
  bool matches(Exercise e) {
    if (needle.isEmpty) return true;
    if (e.name.toLowerCase().contains(needle)) return true;
    if (e.aliases.any((a) => a.toLowerCase().contains(needle))) return true;
    final movement = movementNames[e.movementId];
    return movement != null && movement.toLowerCase().contains(needle);
  }

  final result =
      exercises.where((e) {
          if (e.isArchived != archived) return false;
          if (!matches(e)) return false;
          if (muscleIds.isNotEmpty && !muscleIds.any(e.targets)) return false;
          if (equipmentIds.isNotEmpty &&
              !equipmentIds.any(e.equipmentIds.contains)) {
            return false;
          }
          return true;
        }).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return result;
}

/// A movement header and its exercises. The movement is null for "Other"
/// (exercises without a movement, or whose movement is gone).
typedef MovementGroup = ({Movement? movement, List<Exercise> exercises});

/// Groups [exercises] under their movement: movements A–Z, "Other" last;
/// the order of [exercises] is kept inside a group.
List<MovementGroup> groupByMovement(
  Iterable<Exercise> exercises,
  Map<String, Movement> movements,
) {
  final byId = <String?, List<Exercise>>{};
  for (final e in exercises) {
    final key = movements.containsKey(e.movementId) ? e.movementId : null;
    byId.putIfAbsent(key, () => []).add(e);
  }
  final named =
      [
        for (final MapEntry(:key, :value) in byId.entries)
          if (key != null) (movement: movements[key], exercises: value),
      ]..sort(
        (a, b) => a.movement!.name.toLowerCase().compareTo(
          b.movement!.name.toLowerCase(),
        ),
      );
  return [
    ...named,
    if (byId[null] case final other?) (movement: null, exercises: other),
  ];
}
