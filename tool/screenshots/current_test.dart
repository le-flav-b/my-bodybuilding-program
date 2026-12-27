import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_bodybuilding_program/app/router.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/features/catalogue/data/catalogue_repository.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';
import 'package:my_bodybuilding_program/features/catalogue/presentation/catalogue_list.dart';
import 'package:my_bodybuilding_program/features/profile/presentation/profile_screen.dart';
import 'package:my_bodybuilding_program/features/program/data/program_repository.dart';
import 'package:my_bodybuilding_program/features/progress/data/history_repository.dart';
import 'package:my_bodybuilding_program/features/settings/data/settings_repository.dart';
import 'package:my_bodybuilding_program/features/settings/domain/app_settings.dart';
import 'package:my_bodybuilding_program/features/workout/data/workout_repository.dart';
import 'package:my_bodybuilding_program/features/workout/presentation/up_next_sheet.dart';

import '../../test/helpers/demo_data.dart';
import '../../test/helpers/reveal.dart';
import '../../test/helpers/test_app.dart';
import '../../test/helpers/workout_data.dart';
import 'harness.dart';

/// Where this suite writes: `build/screenshots/current/`. Copy the PNGs to
/// `design/screens/` (and Figma) to refresh the design mirror.
const String _dir = 'current';

/// How much demo data a render starts from.
enum _Data {
  /// First launch: no program, no history.
  none,

  /// The sample program only (Pull A → Push A (next) → Legs).
  program,

  /// The program plus Push A a week ago and Pull A yesterday.
  recent,

  /// The program plus 8 weeks of training, weigh-ins and personal records.
  rich,
}

/// Renders every screen of the current app (v1.0.9) and its main states in
/// light and dark, named `<screen>_<state>_<theme>.png` as in
/// `design/screens/`. Run with
/// `flutter test tool/screenshots/current_test.dart`.
void main() {
  setUpAll(loadAppFonts);

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    final theme = mode.name;

    Future<void> shot(WidgetTester tester, String name) =>
        capture(tester, '$_dir/${name}_$theme');

    Future<(TestApp, DemoData, WorkoutData)> start(
      WidgetTester tester,
      _Data level,
    ) async {
      usePhoneFrame(tester);
      final app = TestApp();
      await tester.runAsync(
        () => app.container.read(settingsRepositoryProvider).setThemeMode(mode),
      );
      await app.pump(tester);
      final demo = DemoData(app.container);
      final data = WorkoutData(app, demo);
      if (level == _Data.none) return (app, demo, data);
      await tester.runAsync(demo.create);
      await app.settle(tester);
      switch (level) {
        case _Data.recent:
          await tester.runAsync(data.pastWorkouts);
        case _Data.rich:
          await tester.runAsync(() async {
            await data.richHistory(weeks: 8);
            await data.bodyWeights();
            await data.personalRecords();
          });
        case _Data.none || _Data.program:
          break;
      }
      await app.settle(tester);
      return (app, demo, data);
    }

    Future<void> go(WidgetTester tester, TestApp app, String location) async {
      app.container.read(routerProvider).push(location).ignore();
      await app.settle(tester);
    }

    Future<void> tab(WidgetTester tester, TestApp app, String label) async {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await app.settle(tester);
    }

    WorkoutRepository workouts(TestApp app) =>
        app.container.read(workoutRepositoryProvider);

    /// Push A started 12:40 ago with two bench sets logged.
    Future<String> pushInProgress(
      WidgetTester tester,
      TestApp app,
      WorkoutData data,
    ) async {
      final id = (await tester.runAsync(() async {
        final id = await data.startPush();
        await data.logFirstSets(id, 2);
        app.clock.advance(const Duration(minutes: 10));
        await workouts(app).endRest(id);
        return id;
      }))!;
      await app.settle(tester);
      return id;
    }

    // ---------------------------------------------------------------- Today

    testWidgets('today normal, pick session ($theme)', (tester) async {
      final (app, _, _) = await start(tester, _Data.recent);
      await shot(tester, 'today_normal');
      await tester.tap(find.text(Strings.otherSession));
      await app.settle(tester);
      await shot(tester, 'today_pick-session');
    });

    testWidgets('session preview ($theme)', (tester) async {
      final (app, demo, _) = await start(tester, _Data.recent);
      await go(tester, app, Routes.sessionPreview(demo.pushId));
      await shot(tester, 'preview_default');
    });

    testWidgets('today in progress, player reps ($theme)', (tester) async {
      final (app, _, data) = await start(tester, _Data.recent);
      await pushInProgress(tester, app, data);
      await shot(tester, 'today_in-progress');
      await go(tester, app, Routes.workout);
      await shot(tester, 'player_reps');
    });

    testWidgets('player new best, resting ($theme)', (tester) async {
      final (app, _, data) = await start(tester, _Data.recent);
      await pushInProgress(tester, app, data);
      await go(tester, app, Routes.workout);
      // 42.5 kg beats the 40 kg best.
      await tester.tap(find.byTooltip('${Strings.load} +'));
      await tester.pump();
      await reveal(tester, find.text(Strings.done));
      await tester.tap(find.text(Strings.done));
      await app.settle(tester);
      await shot(tester, 'player_new-best');
      await tester.tap(find.text(Strings.nice));
      app.clock.advance(const Duration(seconds: 48));
      await tester.pump(const Duration(seconds: 1));
      await app.settle(tester);
      await shot(tester, 'player_resting');
    });

    testWidgets('player up next ($theme)', (tester) async {
      final (app, _, data) = await start(tester, _Data.recent);
      final id = (await tester.runAsync(data.startPush))!;
      await app.settle(tester);
      await tester.runAsync(() async {
        await data.logFirstSets(id, 3);
        await workouts(app).endRest(id);
      });
      await app.settle(tester);
      await go(tester, app, Routes.workout);
      app.clock.advance(const Duration(minutes: 2));
      await reveal(tester, find.text(Strings.done));
      await tester.tap(find.text(Strings.done));
      await app.settle(tester);
      final next = find.text(Strings.nextUpExercise.toUpperCase());
      await reveal(tester, next);
      await tester.tap(next);
      await app.settle(tester);
      await shot(tester, 'player_up-next');
    });

    testWidgets('player match load ($theme)', (tester) async {
      final (app, _, data) = await start(tester, _Data.recent);
      final id = (await tester.runAsync(data.startPush))!;
      await app.settle(tester);
      await tester.runAsync(() async {
        final set = (await data.detail(id)).exercises.first.sets.first;
        await workouts(app).logSet(
          set.id,
          reps: 10,
          load: 42.5,
          unitId: WorkoutData.kgUnit,
          startRest: false,
        );
      });
      await app.settle(tester);
      await go(tester, app, Routes.workout);
      await tester.tap(find.byTooltip(Strings.hideImages));
      await app.settle(tester);
      await shot(tester, 'player_match-load');
    });

    testWidgets('player match load inline ($theme)', (tester) async {
      // No history, so no "Last …" on the Target line: the pill fits there.
      final (app, _, data) = await start(tester, _Data.program);
      final id = (await tester.runAsync(data.startPush))!;
      await app.settle(tester);
      await tester.runAsync(() async {
        final set = (await data.detail(id)).exercises.first.sets.first;
        await workouts(app).logSet(
          set.id,
          reps: 10,
          load: 42.5,
          unitId: WorkoutData.kgUnit,
          startRest: false,
        );
      });
      await app.settle(tester);
      await go(tester, app, Routes.workout);
      await tester.tap(find.byTooltip(Strings.hideImages));
      await app.settle(tester);
      await shot(tester, 'player_match-load-inline');
    });

    testWidgets('player timed ($theme)', (tester) async {
      final (app, _, data) = await start(tester, _Data.recent);
      final id = await pushInProgress(tester, app, data);
      await tester.runAsync(() => data.goToPlank(id));
      await app.settle(tester);
      await go(tester, app, Routes.workout);
      await shot(tester, 'player_timed-ready');
      await tester.tap(find.text(Strings.start));
      app.clock.advance(const Duration(seconds: 21));
      await tester.pump(const Duration(milliseconds: 200));
      await shot(tester, 'player_timed');
      await tester.tap(find.text(Strings.stop));
      await app.settle(tester);
    });

    testWidgets('player paused ($theme)', (tester) async {
      final (app, _, data) = await start(tester, _Data.recent);
      await pushInProgress(tester, app, data);
      await go(tester, app, Routes.workout);
      await tester.tap(find.byTooltip(Strings.pause));
      await app.settle(tester);
      await shot(tester, 'player_paused');
    });

    testWidgets('workout list, menu, swap ($theme)', (tester) async {
      final (app, _, data) = await start(tester, _Data.recent);
      final id = await pushInProgress(tester, app, data);
      await tester.runAsync(() => data.listState(id));
      await app.settle(tester);
      await go(tester, app, Routes.workout);
      await go(tester, app, Routes.workoutList);
      await shot(tester, 'workout-list_default');
      await tester.tap(find.byIcon(Symbols.more_vert_rounded));
      await app.settle(tester);
      await shot(tester, 'workout-list_menu');
      await tester.tap(find.text(Strings.swap).last);
      await app.settle(tester);
      await shot(tester, 'workout-list_swap');
    });

    testWidgets('summary ($theme)', (tester) async {
      final (app, _, data) = await start(tester, _Data.recent);
      final id = await pushInProgress(tester, app, data);
      await tester.runAsync(() => data.finishState(id));
      await app.settle(tester);
      await go(tester, app, Routes.workout);
      await go(tester, app, Routes.workoutList);
      await tester.tap(find.text(Strings.finishWorkout));
      await app.settle(tester);
      await shot(tester, 'summary_update-prompt');
      await tester.tap(find.text(Strings.keepProgram));
      await app.settle(tester);
      await shot(tester, 'summary_default');
      await tester.tap(find.text(Strings.done));
      await app.settle(tester);
      await shot(tester, 'today_after-workout');
    });

    testWidgets('free workout ($theme)', (tester) async {
      final (app, _, _) = await start(tester, _Data.recent);
      Future<void> tap(Finder finder) async {
        await reveal(tester, finder);
        await tester.tap(finder);
        await app.settle(tester);
      }

      Future<void> add(String name) async {
        await tap(find.text(Strings.addExercise));
        await tester.enterText(find.byType(TextField).last, name);
        await app.settle(tester);
        await tap(find.text(name).last);
      }

      await tap(find.text(Strings.freeWorkout));
      await shot(tester, 'player_free-empty');
      await add('Barbell bench press');
      app.clock.advance(const Duration(minutes: 2));
      await tester.pump(const Duration(seconds: 1));
      await reveal(tester, find.text(Strings.addExercise));
      await app.settle(tester);
      await shot(tester, 'player_free');
      await tap(find.text(Strings.done));
      app.clock.advance(const Duration(seconds: 25));
      await tester.pump(const Duration(seconds: 1));
      await app.settle(tester);
      await shot(tester, 'player_free-resting');
      await tap(find.text(Strings.skip));
      await reveal(tester, find.text(Strings.finishWorkout));
      await app.settle(tester);
      await shot(tester, 'player_free-next');
      await add('EZ-bar skull crusher');
      await tap(find.text(Strings.done));
      app.clock.advance(const Duration(minutes: 9));
      await tap(find.text(Strings.skip));
      await tap(find.text(Strings.finishWorkout));
      await shot(tester, 'summary_free');
    });

    // -------------------------------------------------------------- Program

    testWidgets('program ($theme)', (tester) async {
      final (app, _, _) = await start(tester, _Data.program);
      await tab(tester, app, Strings.tabProgram);
      await shot(tester, 'program_default');
    });

    testWidgets('session editor, picker ($theme)', (tester) async {
      final (app, demo, _) = await start(tester, _Data.program);
      await go(tester, app, Routes.session(demo.pushId));
      await tester.tap(find.byIcon(Symbols.keyboard_arrow_down_rounded).at(1));
      await app.settle(tester);
      await shot(tester, 'session-editor_default');
      await tester.tap(find.byTooltip(Strings.previewExercise).first);
      await app.settle(tester);
      await shot(tester, 'session-editor_preview');
      Navigator.of(tester.element(find.byType(ExercisePreviewSheet))).pop();
      await app.settle(tester);
      app.container.read(routerProvider).pop();
      await app.settle(tester);
      await go(tester, app, Routes.session(demo.legsId));
      await reveal(tester, find.text(Strings.addExercise));
      await tester.tap(find.text(Strings.addExercise));
      await app.settle(tester);
      await shot(tester, 'exercise-picker_default');
      await tester.enterText(
        find.descendant(
          of: find.byType(CatalogueList),
          matching: find.byType(TextField),
        ),
        'hip thrust',
      );
      await app.settle(tester);
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(CatalogueRow, 'Hip thrust'),
          matching: find.byTooltip(Strings.previewExercise),
        ),
      );
      await app.settle(tester);
      await shot(tester, 'exercise-picker_preview');
    });

    testWidgets('session editor menu ($theme)', (tester) async {
      final (app, demo, _) = await start(tester, _Data.program);
      await go(tester, app, Routes.session(demo.pushId));
      await tester.tap(find.byTooltip(Strings.more));
      await app.settle(tester);
      await shot(tester, 'session-editor_menu');
      await tester.tap(find.text(Strings.duplicateSession));
      await app.settle(tester);
      await shot(tester, 'session-editor_duplicated');
    });

    testWidgets('catalogue grouped, filtered, no match ($theme)', (
      tester,
    ) async {
      final (app, _, _) = await start(tester, _Data.program);
      await go(tester, app, Routes.exercises);
      await shot(tester, 'catalogue_default');
      await tester.tap(find.widgetWithText(FilterChip, 'Chest').first);
      await app.settle(tester);
      await tester.tap(find.widgetWithText(FilterChip, 'Dumbbell').first);
      await app.settle(tester);
      await shot(tester, 'catalogue_filtered');
      await tester.tap(find.widgetWithText(FilterChip, 'Dumbbell').first);
      await tester.tap(find.widgetWithText(FilterChip, 'Chest').first);
      await app.settle(tester);
      await tester.enterText(find.byType(TextField).first, 'skipping rope');
      await app.settle(tester);
      await shot(tester, 'catalogue_no-match');
    });

    testWidgets('exercise detail ($theme)', (tester) async {
      final (app, demo, _) = await start(tester, _Data.rich);
      await go(tester, app, Routes.exercise(demo.ex('bench_press_barbell')));
      await shot(tester, 'exercise-detail_default');
    });

    testWidgets('exercise edit ($theme)', (tester) async {
      final (app, _, _) = await start(tester, _Data.program);
      final repository = app.container.read(catalogueRepositoryProvider);
      final muscles = (await tester.runAsync(repository.getMuscles))!;
      final id = await tester.runAsync(
        () => repository.createExercise(
          ExerciseDraft(
            name: 'Cable crossover',
            measure: Measure.reps,
            primaryMuscleIds: [muscles[0].id],
            secondaryMuscleIds: [muscles[2].id],
          ),
        ),
      );
      await app.settle(tester);
      await go(tester, app, Routes.editExercise(id!));
      await shot(tester, 'exercise-edit_default');
    });

    testWidgets('personal records ($theme)', (tester) async {
      final (app, demo, _) = await start(tester, _Data.rich);
      await go(
        tester,
        app,
        Routes.exerciseRecords(demo.ex('bench_press_barbell')),
      );
      await shot(tester, 'personal-records_default');
      await tester.tap(find.text(Strings.addPr));
      await app.settle(tester);
      await shot(tester, 'personal-records_add');
      await tester.tap(find.text(Strings.cancel));
      await app.settle(tester);
      app.container.read(routerProvider).pop();
      await app.settle(tester);
      await go(
        tester,
        app,
        Routes.exerciseRecords(demo.ex('lat_pulldown_cable')),
      );
      await shot(tester, 'personal-records_empty');
    });

    // ------------------------------------------------------------- Progress

    testWidgets('progress tabs ($theme)', (tester) async {
      final (app, _, _) = await start(tester, _Data.rich);
      await tab(tester, app, Strings.tabProgress);
      await shot(tester, 'progress_calendar');
      await tester.tap(find.text(Strings.exercisesTab).last);
      await app.settle(tester);
      await shot(tester, 'progress_exercises');
      await tester.tap(find.text(Strings.historyTab).last);
      await app.settle(tester);
      await shot(tester, 'progress_history');
    });

    testWidgets('exercise progress ($theme)', (tester) async {
      final (app, demo, _) = await start(tester, _Data.rich);
      await go(
        tester,
        app,
        Routes.exerciseProgress(demo.ex('bench_press_barbell')),
      );
      await shot(tester, 'exercise-progress_default');
      app.container.read(routerProvider).pop();
      await app.settle(tester);
      await go(
        tester,
        app,
        Routes.exerciseProgress(demo.ex('leg_curl_machine_lying')),
      );
      await shot(tester, 'exercise-progress_two-units');
    });

    testWidgets('workout detail ($theme)', (tester) async {
      final (app, _, _) = await start(tester, _Data.rich);
      final summaries = (await tester.runAsync(
        () =>
            app.container.read(historyRepositoryProvider).getWorkoutSummaries(),
      ))!;
      await go(tester, app, Routes.workoutDetail(summaries[1].id));
      await shot(tester, 'workout-detail_default');
    });

    // -------------------------------------------------------------- Profile

    testWidgets('profile ($theme)', (tester) async {
      final (app, _, _) = await start(tester, _Data.rich);
      await tab(tester, app, Strings.tabProfile);
      await shot(tester, 'profile_default');
      await tester.drag(
        find
            .descendant(
              of: find.byType(ProfileScreen),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, -800),
      );
      await app.settle(tester);
      await shot(tester, 'profile_latest-prs');
    });

    testWidgets('bodyweight ($theme)', (tester) async {
      final (app, _, _) = await start(tester, _Data.rich);
      await go(tester, app, Routes.bodyweight);
      await shot(tester, 'bodyweight_default');
    });

    testWidgets('settings ($theme)', (tester) async {
      final (app, _, _) = await start(tester, _Data.rich);
      await tester.runAsync(() async {
        final settings = app.container.read(settingsRepositoryProvider);
        await settings.setTrainingReminder(enabled: true);
        await settings.setWeighInReminder(enabled: true);
      });
      await app.settle(tester);
      await go(tester, app, Routes.settings);
      await shot(tester, 'settings_default');
      await tester.scrollUntilVisible(
        find.text(Strings.version),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await app.settle(tester);
      await shot(tester, 'settings_reminders');
    });

    testWidgets('load units, muscles, equipment, movements ($theme)', (
      tester,
    ) async {
      final (app, _, _) = await start(tester, _Data.program);
      await go(tester, app, Routes.loadUnits);
      await shot(tester, 'load-units_default');
      await tester.tap(find.byIcon(Symbols.edit_rounded).first);
      await app.settle(tester);
      await shot(tester, 'load-units_editor');
      await tester.tap(find.text(Strings.cancel));
      await app.settle(tester);
      for (final (route, name) in [
        (Routes.muscles, 'muscles'),
        (Routes.equipment, 'equipment'),
        (Routes.movements, 'movements'),
      ]) {
        app.container.read(routerProvider).pop();
        await app.settle(tester);
        await go(tester, app, route);
        await shot(tester, '${name}_default');
      }
    });

    // --------------------------------------------------------- Empty states

    testWidgets('empty states ($theme)', (tester) async {
      final (app, _, _) = await start(tester, _Data.none);
      await shot(tester, 'today_empty');
      for (final (label, name) in [
        (Strings.tabProgram, 'program'),
        (Strings.tabProgress, 'progress'),
        (Strings.tabProfile, 'profile'),
      ]) {
        await tab(tester, app, label);
        await shot(tester, '${name}_empty');
      }
      await go(tester, app, Routes.bodyweight);
      await shot(tester, 'bodyweight_empty');
      app.container.read(routerProvider).pop();
      await app.settle(tester);
      final id = (await tester.runAsync(
        () =>
            app.container.read(programRepositoryProvider).createSession('Arms'),
      ))!;
      await app.settle(tester);
      await go(tester, app, Routes.session(id));
      await shot(tester, 'session-editor_empty');
    });
  }
}
