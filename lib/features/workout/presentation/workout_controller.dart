import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/core/notifications/workout_notifier.dart';
import 'package:my_bodybuilding_program/features/catalogue/data/catalogue_repository.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';
import 'package:my_bodybuilding_program/features/program/domain/program.dart';
import 'package:my_bodybuilding_program/features/program/domain/set_target.dart';
import 'package:my_bodybuilding_program/features/program/presentation/program_controller.dart';
import 'package:my_bodybuilding_program/features/progress/data/history_repository.dart';
import 'package:my_bodybuilding_program/features/progress/domain/bests.dart';
import 'package:my_bodybuilding_program/features/progress/domain/last_time.dart';
import 'package:my_bodybuilding_program/features/progress/domain/logged_set.dart';
import 'package:my_bodybuilding_program/features/settings/data/settings_repository.dart';
import 'package:my_bodybuilding_program/features/workout/data/workout_repository.dart';
import 'package:my_bodybuilding_program/features/workout/domain/free_workout.dart';
import 'package:my_bodybuilding_program/features/workout/domain/match_load.dart';
import 'package:my_bodybuilding_program/features/workout/domain/plan_diff.dart';
import 'package:my_bodybuilding_program/features/workout/domain/workout.dart';
import 'package:my_bodybuilding_program/features/workout/domain/workout_draft.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'workout_controller.g.dart';

/// Actions of the workout flow: start, log, deviate, rest, pause, end.
class WorkoutController {
  new(this._ref);

  final Ref _ref;

  WorkoutRepository get _workouts => _ref.read(workoutRepositoryProvider);
  HistoryRepository get _history => _ref.read(historyRepositoryProvider);

  // ------------------------------------------------------------------ start

  /// Starts a workout from [session] with the (possibly edited) [draft].
  Future<String> start(
    SessionPlan session,
    List<WorkoutDraftExercise> draft,
  ) async {
    await _ref.read(workoutNotificationsProvider).requestPermission();
    return await _workouts.startWorkout(
      sessionId: session.session.id,
      sessionName: session.session.name,
      planSnapshot: session.toPlan(),
      exercises: draft,
    );
  }

  /// Starts a free workout: no session, no exercises yet. It never moves
  /// the program pointer.
  Future<String> startFree() async {
    await _ref.read(workoutNotificationsProvider).requestPermission();
    return await _workouts.startWorkout(
      sessionName: Strings.freeWorkout,
      exercises: const [],
    );
  }

  // ---------------------------------------------------------------- logging

  /// Logs [set] as done. Returns the record it beat, if any (trophy).
  Future<BestEvent?> logSet(
    WorkoutDetail detail,
    WorkoutExercise exercise,
    WorkoutSet set, {
    int? reps,
    int? seconds,
    double? load,
    String? unitId,
  }) async {
    await _workouts.logSet(
      set.id,
      reps: reps,
      seconds: seconds,
      load: load,
      unitId: unitId,
    );
    await _advanceIfIdle(detail.workout.id);
    final sets = await _history.getLoggedSets(
      exerciseId: exercise.exerciseId,
      includeWorkoutId: detail.workout.id,
    );
    for (final event in Bests.events(sets)) {
      if (event.setId == set.id) return event;
    }
    return null;
  }

  Future<void> editSet(
    String setId, {
    int? reps,
    int? seconds,
    double? load,
    String? unitId,
  }) => _workouts.editLoggedSet(
    setId,
    reps: reps,
    seconds: seconds,
    load: load,
    unitId: unitId,
  );

  Future<void> unlogSet(String setId) => _workouts.unlogSet(setId);

  Future<void> addSet(String workoutExerciseId) =>
      _workouts.addSet(workoutExerciseId);

  Future<void> removeSet(String setId) => _workouts.removeSet(setId);

  Future<void> restoreSet(String setId) => _workouts.restoreSet(setId);

  Future<void> deleteLoggedSet(String setId) => _workouts.deleteSet(setId);

  /// Deletes a completed workout from the history.
  Future<void> deleteWorkout(String workoutId) =>
      _workouts.deleteWorkout(workoutId);

  // -------------------------------------------------------------- deviating

  Future<void> goTo(String workoutId, String workoutExerciseId) async {
    await _workouts.endRest(workoutId);
    await _workouts.setCurrentExercise(workoutId, workoutExerciseId);
  }

  Future<void> skip(WorkoutDetail detail, WorkoutExercise exercise) async {
    await _workouts.skipExercise(exercise.id);
    if (detail.currentExercise?.id == exercise.id) {
      await _advance(detail.workout.id);
    }
  }

  Future<void> unskip(String workoutExerciseId) =>
      _workouts.unskipExercise(workoutExerciseId);

  Future<void> remove(String workoutExerciseId) =>
      _workouts.removeExercise(workoutExerciseId);

  Future<void> reorder(String workoutId, List<String> orderedIds) =>
      _workouts.reorderExercises(workoutId, orderedIds);

  /// Adds [exercise] at the end and shows it when nothing else is left to
  /// do. Returns its row id.
  ///
  /// In a session workout it starts with the default plan; in a free one
  /// with a single set, as done last time.
  Future<String> addExercise(String workoutId, Exercise exercise) async {
    final before = await _workouts.getWorkout(workoutId);
    final isFree = before?.workout.isFree ?? false;
    final id = await _workouts.addExercise(
      workoutId,
      isFree ? await _freePlanFor(exercise) : await _sessionPlanFor(exercise),
    );
    // The rest of a free workout goes on; the player moves when it ends.
    final keepRest = isFree && (before?.workout.isResting ?? false);
    if (before?.firstUnfinished == null && !keepRest) {
      await goTo(workoutId, id);
    }
    return id;
  }

  Future<PlannedExercise> _freePlanFor(Exercise exercise) async {
    final settings = await _ref.read(settingsRepositoryProvider).getSettings();
    final last = LastTime.sets(
      await _history.getLoggedSets(exerciseId: exercise.id),
    );
    return PlannedExercise(
      exerciseId: exercise.id,
      restSeconds: settings.defaultRestSeconds,
      sets: [FreeWorkout.firstSet(exercise.measure, last)],
    );
  }

  Future<PlannedExercise> _sessionPlanFor(Exercise exercise) async {
    final plan = await _ref
        .read(programControllerProvider)
        .defaultPlanFor(exercise);
    final sets = await _targetsFor(plan.sets, exercise, exercise.measure);
    return plan.copyWith(sets: sets);
  }

  /// Swaps [current] for [replacement]; logged sets stay on [current].
  Future<void> swap(WorkoutExercise current, Exercise replacement) async {
    final from = await _ref
        .read(catalogueRepositoryProvider)
        .getExercise(current.exerciseId);
    final targets = await _targetsFor(
      [for (final s in current.sets) s.target],
      replacement,
      from?.measure ?? replacement.measure,
    );
    await _workouts.swapExercise(current.id, replacement.id, targets);
  }

  /// Targets for [exercise] with the loads last done on it.
  Future<List<SetTarget>> _targetsFor(
    List<SetTarget> current,
    Exercise exercise,
    Measure from,
  ) async {
    final last = LastTime.sets(
      await _history.getLoggedSets(exerciseId: exercise.id),
    );
    return SwapRule.targets(
      current: current,
      from: from,
      to: exercise.measure,
      lastLoads: [for (final s in last) (load: s.load, unitId: s.unitId)],
    );
  }

  /// "This machine uses levels": the remaining sets switch to [unitId], with
  /// the load last done in that unit on this exercise (never converted).
  Future<void> changeUnit(WorkoutExercise exercise, String unitId) async {
    final sets = await _history.getLoggedSets(exerciseId: exercise.exerciseId);
    LoggedSet? lastInUnit;
    for (final s in sets) {
      if (s.unitId == unitId && s.load != null) lastInUnit = s;
    }
    await _workouts.setUnitForRemainingSets(
      exercise.id,
      unitId,
      load: lastInUnit?.load,
    );
  }

  /// "Use 42.5 kg": the next set aims for the load I just did (this
  /// workout only; the end-of-workout prompt covers the program).
  Future<void> applyMatchLoad(WorkoutSet set, MatchLoadOffer offer) =>
      _workouts.setTarget(
        set.id,
        set.target.copyWith(load: offer.load, unitId: offer.unitId),
      );

  /// Names a free workout; an empty [name] is back to "Free workout".
  Future<void> setWorkoutName(String workoutId, String name) =>
      _workouts.setWorkoutName(workoutId, _nameOr(name));

  /// "Save as a new session": the sets as done, at the end of the program.
  /// Returns the session's name.
  Future<String> saveAsSession(WorkoutDetail detail, String name) async {
    final sessionName = _nameOr(name);
    await _ref
        .read(programControllerProvider)
        .createSession(sessionName, plan: FreeWorkout.sessionPlan(detail));
    return sessionName;
  }

  String _nameOr(String name) =>
      name.trim().isEmpty ? Strings.freeWorkout : name.trim();

  Future<void> setWorkoutNotes(String workoutId, String notes) =>
      _workouts.setWorkoutNotes(workoutId, notes);

  // ---------------------------------------------------------- pause & rest

  Future<void> pause(String workoutId) => _workouts.pause(workoutId);

  Future<void> resume(String workoutId) => _workouts.resume(workoutId);

  Future<void> adjustRest(String workoutId, int deltaSeconds) async {
    await _workouts.adjustRest(workoutId, deltaSeconds);
    await _advanceIfIdle(workoutId);
  }

  /// Skip, or the rest ran out: back to the sets, on the next exercise when
  /// the current one is finished.
  Future<void> completeRest(String workoutId) async {
    await _workouts.endRest(workoutId);
    await _advanceIfIdle(workoutId);
  }

  Future<void> _advanceIfIdle(String workoutId) async {
    final detail = await _workouts.getWorkout(workoutId);
    if (detail == null || detail.workout.isResting) return;
    if (detail.currentExercise?.isFinished ?? false) await _advance(workoutId);
  }

  Future<void> _advance(String workoutId) async {
    final detail = await _workouts.getWorkout(workoutId);
    final current = detail?.currentExercise;
    if (detail == null || current == null) return;
    final next = detail.nextUnfinishedAfter(current.id);
    if (next != null) await _workouts.setCurrentExercise(workoutId, next.id);
  }

  // ----------------------------------------------------------------- ending

  /// Finishes with what is logged. False when nothing was logged (the
  /// workout is discarded instead).
  Future<bool> finish(String workoutId) => _workouts.finish(workoutId);

  Future<void> discard(String workoutId) => _workouts.discard(workoutId);

  /// What the workout changed compared with the session's plan.
  List<PlanChange> planChanges(WorkoutDetail detail) {
    final snapshot = detail.workout.planSnapshot;
    if (snapshot == null || detail.workout.sessionId == null) return const [];
    return PlanDiff.diff(snapshot, PlanDiff.effectivePlan(detail));
  }

  /// "Update the program?" → Update.
  Future<void> applyChangesToProgram(String workoutId) =>
      _workouts.applyChangesToProgram(workoutId);
}

@Riverpod(keepAlive: true)
WorkoutController workoutController(Ref ref) => WorkoutController(ref);
