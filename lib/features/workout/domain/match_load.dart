import 'package:my_bodybuilding_program/features/workout/domain/workout.dart';

/// "Use 42.5 kg" on the next set: offered when the set just before it was
/// done with a load different from what it was planned at, and the next set
/// still has that planned load (a load in the same unit, never converted,
/// or bodyweight).
typedef MatchLoadOffer = ({String setId, double load, String unitId});

abstract final class MatchLoad {
  /// The offer for [exercise], if any. It applies to the first set still to
  /// do (S); the set just before it (P) must be done with a load L in unit
  /// u, and S's target load must equal P's original target load and differ
  /// from L: both bodyweight (no load), or both a load in u.
  ///
  /// [originalLoads] holds the target load a set had before the shortcut
  /// changed it (so a straight-set series keeps following, one set at a
  /// time). [declined] holds the sets whose load I changed myself: they
  /// never get the offer.
  static MatchLoadOffer? suggestion(
    WorkoutExercise exercise, {
    Map<String, double?> originalLoads = const {},
    Set<String> declined = const {},
  }) {
    if (exercise.isSkipped) return null;
    final sets = exercise.sets;
    final index = sets.indexWhere((s) => !s.isDone);
    if (index <= 0) return null;
    final next = sets[index];
    final previous = sets[index - 1];
    if (declined.contains(next.id)) return null;
    final logged = previous.load;
    final unitId = previous.unitId;
    if (logged == null || unitId == null) return null;
    final target = next.target;
    final planned = previous.target;
    final original = originalLoads.containsKey(previous.id)
        ? originalLoads[previous.id]
        : planned.load;
    if (original == logged || target.load != original) return null;
    // A planned load must be in the unit the set was done in.
    if (original != null &&
        (planned.unitId != unitId || target.unitId != unitId)) {
      return null;
    }
    return (setId: next.id, load: logged, unitId: unitId);
  }
}
