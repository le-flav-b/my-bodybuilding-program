import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_bodybuilding_program/app/router.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/app/widgets/big_button.dart';
import 'package:my_bodybuilding_program/features/catalogue/data/catalogue_repository.dart';
import 'package:my_bodybuilding_program/features/program/data/program_repository.dart';
import 'package:my_bodybuilding_program/features/program/domain/program.dart';
import 'package:my_bodybuilding_program/features/program/domain/set_target.dart';
import 'package:my_bodybuilding_program/features/progress/data/history_repository.dart';
import 'package:my_bodybuilding_program/features/progress/domain/stats.dart';
import 'package:my_bodybuilding_program/features/settings/data/settings_repository.dart';
import 'package:my_bodybuilding_program/features/workout/data/workout_repository.dart';
import 'package:my_bodybuilding_program/features/workout/domain/workout.dart';
import 'package:my_bodybuilding_program/features/workout/presentation/workout_controller.dart';

import '../helpers/demo_data.dart';
import '../helpers/reveal.dart';
import '../helpers/test_app.dart';
import '../helpers/workout_data.dart';

/// v1.0.9: the free workout, from Today to the summary.
void main() {
  late TestApp app;
  late DemoData demo;
  late WorkoutData data;

  Future<void> start(
    WidgetTester tester, {
    bool program = true,
    bool history = true,
  }) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    app = TestApp();
    demo = DemoData(app.container);
    data = WorkoutData(app, demo);
    await app.pump(tester);
    if (!program) return;
    await tester.runAsync(demo.create);
    await app.settle(tester);
    if (!history) return;
    await tester.runAsync(data.pastWorkouts);
    await app.settle(tester);
  }

  /// Runs database work for real, then lets the UI catch up.
  Future<T> db<T>(WidgetTester tester, Future<T> Function() f) async {
    final result = (await tester.runAsync(f)) as T;
    await app.settle(tester);
    return result;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await reveal(tester, finder);
    await tester.tap(finder);
    await app.settle(tester);
  }

  /// "Add exercise" → search → tap the row.
  Future<void> addExercise(WidgetTester tester, String name) async {
    await tap(tester, find.text(Strings.addExercise));
    await tester.enterText(find.byType(TextField).last, name);
    await app.settle(tester);
    await tester.tap(find.text(name).last);
    await app.settle(tester);
  }

  Future<WorkoutDetail> active(WidgetTester tester) => db(
    tester,
    () async =>
        (await app.container.read(workoutRepositoryProvider).getInProgress())!,
  );

  Future<ProgramOverview> overview(WidgetTester tester) => db(
    tester,
    () => app.container.read(programRepositoryProvider).getOverview(),
  );

  Future<WorkoutSummary> lastWorkout(WidgetTester tester) async => (await db(
    tester,
    () => app.container.read(historyRepositoryProvider).getWorkoutSummaries(),
  )).first;

  Finder nameField() => find.widgetWithText(TextField, Strings.workoutName);

  String nameText(WidgetTester tester) =>
      tester.widget<TextField>(nameField()).controller!.text;

  group('Today', () {
    testWidgets('with a program: below the next session', (tester) async {
      await start(tester);
      expect(find.text(Strings.freeWorkout), findsOneWidget);
      expect(find.text(Strings.start), findsOneWidget);
      expect(find.text('Empty'), findsNothing);
      expect(
        tester.getTopLeft(find.text(Strings.freeWorkout)).dy,
        greaterThan(tester.getBottomLeft(find.text(Strings.start)).dy),
      );
    });

    testWidgets('without a program: next to Create your first session', (
      tester,
    ) async {
      await start(tester, program: false);
      expect(find.text(Strings.todayCreateFirstSession), findsOneWidget);
      await tap(tester, find.text(Strings.freeWorkout));
      expect(find.byTooltip(Strings.leaveWorkout), findsOneWidget);
      expect((await active(tester)).workout.isFree, isTrue);
    });

    testWidgets('while a workout runs: Resume replaces it', (tester) async {
      await start(tester);
      await db(tester, data.startPush);
      expect(find.text(Strings.freeWorkout), findsNothing);
      expect(find.text(Strings.start), findsNothing);
      expect(find.text('Push A'), findsWidgets);
    });
  });

  testWidgets('start → add exercise → add set → log → finish → saved as a '
      'new session', (tester) async {
    await start(tester);
    await db(
      tester,
      () => app.container
          .read(settingsRepositoryProvider)
          .setDefaultRestSeconds(75),
    );
    final before = await overview(tester);

    // Start: the player, on an empty state with a big Add exercise.
    await tap(tester, find.text(Strings.freeWorkout));
    expect(find.byTooltip(Strings.leaveWorkout), findsOneWidget);
    expect(find.widgetWithText(BigButton, Strings.addExercise), findsOneWidget);
    expect((await active(tester)).workout.sessionName, Strings.freeWorkout);

    // One set, pre-filled from last time (10 × 40 kg), default rest.
    await addExercise(tester, 'Barbell bench press');
    final bench = (await active(tester)).exercises.single;
    const lastTime = SetTarget(reps: 10, load: 40, unitId: WorkoutData.kgUnit);
    expect(bench.sets.map((s) => s.target), [lastTime]);
    expect(bench.restSeconds, 75);
    expect(bench.fromPlan, isFalse);
    expect(find.text(Strings.target('10 × 40 kg')), findsOneWidget);
    expect(find.text(Strings.lastExercise), findsNothing);

    // Log 40.5 kg: the rest starts though nothing is left to do.
    await tap(tester, find.byTooltip('${Strings.load} +'));
    await tap(tester, find.text(Strings.done));
    await tap(tester, find.text(Strings.nice));
    expect((await active(tester)).workout.isResting, isTrue);

    // Add set while resting: a copy of the set as done.
    await tap(tester, find.text(Strings.addSet));
    var sets = (await active(tester)).exercises.single.sets;
    expect(sets, hasLength(2));
    expect(sets.last.target, lastTime.copyWith(load: 40.5));
    await tap(tester, find.text(Strings.skip));
    expect(find.text(Strings.target('10 × 40.5 kg')), findsOneWidget);
    await tap(tester, find.text(Strings.done));
    await tap(tester, find.text(Strings.skip));

    // Nothing left: still on the exercise, with the ways to go on.
    expect(find.text(Strings.allDoneTitle), findsNothing);
    expect(find.widgetWithText(BigButton, Strings.addSet), findsOneWidget);
    expect(find.text(Strings.finishWorkout), findsOneWidget);

    // A second exercise is shown at once.
    await addExercise(tester, 'EZ-bar skull crusher');
    var detail = await active(tester);
    expect(detail.exercises, hasLength(2));
    expect(detail.currentExercise!.id, detail.exercises.last.id);
    await tap(tester, find.text(Strings.done));
    await tap(tester, find.text(Strings.skip));

    // Finish: no "Update the program?", a suggested name.
    await tap(tester, find.text(Strings.finishWorkout));
    expect(find.text(Strings.updateProgramTitle), findsNothing);
    expect(find.text(Strings.workoutComplete.toUpperCase()), findsOneWidget);
    await reveal(tester, nameField());
    expect(nameText(tester), 'Free workout · Chest, Triceps');

    // Save as a new session, under the name I typed.
    await tester.enterText(nameField(), 'Chest pump');
    await tap(tester, find.text(Strings.saveAsSession));
    expect(find.text(Strings.addedToProgram('Chest pump')), findsOneWidget);
    expect(find.text(Strings.savedAsSession), findsOneWidget);
    await tap(tester, find.text(Strings.savedAsSession));

    await tap(tester, find.text(Strings.done));
    final after = await overview(tester);
    expect(after.sessionIds, hasLength(before.sessionIds.length + 1));
    expect(after.nextSessionId, before.nextSessionId);
    final saved = (await db(
      tester,
      () => app.container
          .read(programRepositoryProvider)
          .getSessionPlan(after.sessionIds.last),
    ))!;
    expect(saved.session.name, 'Chest pump');
    detail = await db(tester, () => data.detail(detail.workout.id));
    expect(
      saved.exercises.map((e) => e.exerciseId),
      detail.exercises.map((e) => e.exerciseId),
    );
    sets = detail.exercises.first.sets;
    expect(saved.exercises.first.restSeconds, 75);
    expect(
      saved.exercises.first.sets.map((s) => s.target),
      List.filled(2, lastTime.copyWith(load: 40.5)),
    );
    expect(saved.exercises.last.sets, hasLength(1));

    // History has the name; Today offers the same next session again.
    final summary = await lastWorkout(tester);
    expect(summary.id, detail.workout.id);
    expect(summary.sessionName, 'Chest pump');
    expect(summary.sessionId, isNull);
    expect(find.text(Strings.freeWorkout), findsOneWidget);
  });

  testWidgets('an exercise never done has no target', (tester) async {
    await start(tester, history: false);
    await tap(tester, find.text(Strings.freeWorkout));
    await addExercise(tester, 'Barbell bench press');
    final set = (await active(tester)).exercises.single.sets.single;
    expect(set.target, const SetTarget());
    expect(find.text(Strings.noTarget), findsOneWidget);
    await tap(tester, find.text(Strings.done));
    final done = (await active(tester)).exercises.single.sets.single;
    expect(done.isDone, isTrue);
    expect(done.reps, isNotNull);
  });

  testWidgets('a timed exercise offers the same actions', (tester) async {
    await start(tester);
    await tap(tester, find.text(Strings.freeWorkout));
    final plank = demo.ex('core_hold_bodyweight_plank');
    final id = (await active(tester)).workout.id;
    await db(tester, () async {
      final exercise = (await app.container
          .read(catalogueRepositoryProvider)
          .getExercise(plank))!;
      await app.container
          .read(workoutControllerProvider)
          .addExercise(id, exercise);
    });
    final set = (await active(tester)).exercises.single.sets.single;
    expect(set.target, const SetTarget(seconds: 40));
    await reveal(tester, find.text(Strings.addSet));
    expect(find.text(Strings.addExercise), findsOneWidget);
  });

  testWidgets('the suggested name is kept with Done; an empty one is "Free '
      'workout"', (tester) async {
    await start(tester);
    Future<void> run(String? typed) async {
      await tap(tester, find.text(Strings.freeWorkout));
      await addExercise(tester, 'Barbell bench press');
      await tap(tester, find.text(Strings.done));
      await tap(tester, find.text(Strings.skip));
      await tap(tester, find.text(Strings.finishWorkout));
      await reveal(tester, nameField());
      if (typed != null) await tester.enterText(nameField(), typed);
      await tap(tester, find.text(Strings.done));
    }

    await run(null);
    expect((await lastWorkout(tester)).sessionName, 'Free workout · Chest');
    app.clock.advance(const Duration(hours: 1));
    await run('  ');
    expect((await lastWorkout(tester)).sessionName, Strings.freeWorkout);
    // The first run only: nothing was added to the program.
    expect((await overview(tester)).sessionIds, hasLength(3));
  });

  testWidgets('while resting, an added exercise waits for the rest to end', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text(Strings.freeWorkout));
    await addExercise(tester, 'Barbell bench press');
    await tap(tester, find.text(Strings.done));
    await addExercise(tester, 'EZ-bar skull crusher');
    var detail = await active(tester);
    expect(detail.workout.isResting, isTrue);
    expect(detail.currentExercise!.id, detail.exercises.first.id);
    await tap(tester, find.text(Strings.skip));
    detail = await active(tester);
    expect(detail.currentExercise!.id, detail.exercises.last.id);
  });

  testWidgets('a session workout still adds 3 default sets and keeps its '
      'screens', (tester) async {
    await start(tester);
    final id = await db(tester, data.startPush);
    app.container.read(routerProvider).push(Routes.workout).ignore();
    await app.settle(tester);
    // One text button, no free-workout actions.
    await reveal(tester, find.text(Strings.addSet));
    expect(find.text(Strings.addExercise), findsNothing);

    app.container.read(routerProvider).push(Routes.workoutList).ignore();
    await app.settle(tester);
    await addExercise(tester, 'EZ-bar skull crusher');
    final added = (await db(tester, () => data.detail(id))).exercises.last;
    expect(added.sets, hasLength(3));
    expect(added.sets.every((s) => s.target.reps == 10), isTrue);

    // The added exercise is a change to the plan once a set is logged.
    await db(tester, () async {
      await data.logFirstSets(id, 1);
      await app.container
          .read(workoutRepositoryProvider)
          .logSet(added.sets.first.id, reps: 10, startRest: false);
    });
    await tap(tester, find.text(Strings.finishWorkout));
    // Asked although the change was made in the list view, over the player.
    expect(find.text(Strings.updateProgramTitle), findsOneWidget);
    await tap(tester, find.text(Strings.keepProgram));
    // Neither a name field nor "Save as a new session".
    expect(nameField(), findsNothing);
    expect(find.text(Strings.saveAsSession), findsNothing);
  });
}
