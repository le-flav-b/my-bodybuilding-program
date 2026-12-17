import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_bodybuilding_program/app/router.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/core/db/app_database.dart';
import 'package:my_bodybuilding_program/features/catalogue/data/catalogue_repository.dart';
import 'package:my_bodybuilding_program/features/workout/data/workout_repository.dart';
import 'package:my_bodybuilding_program/features/workout/domain/workout.dart';
import 'package:my_bodybuilding_program/features/workout/presentation/up_next_sheet.dart';

import '../helpers/demo_data.dart';
import '../helpers/reveal.dart';
import '../helpers/test_app.dart';
import '../helpers/workout_data.dart';

/// v1.0.6 workout fixes: tap to type, match load, notes, up next.
void main() {
  late TestApp app;
  late DemoData demo;
  late WorkoutData data;

  Future<void> start(WidgetTester tester, {bool history = true}) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    app = TestApp();
    demo = DemoData(app.container);
    data = WorkoutData(app, demo);
    await app.pump(tester);
    await tester.runAsync(demo.create);
    await app.settle(tester);
    if (history) {
      await tester.runAsync(data.pastWorkouts);
      await app.settle(tester);
    }
  }

  Future<T> db<T>(WidgetTester tester, Future<T> Function() f) async {
    final result = (await tester.runAsync(f)) as T;
    await app.settle(tester);
    return result;
  }

  Future<void> go(WidgetTester tester, String location) async {
    app.container.read(routerProvider).push(location).ignore();
    await app.settle(tester);
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await reveal(tester, finder);
    await tester.tap(finder);
    await app.settle(tester);
  }

  WorkoutRepository workouts() => app.container.read(workoutRepositoryProvider);

  Future<WorkoutDetail> active(WidgetTester tester) async {
    final detail = await db(tester, () => workouts().getInProgress());
    return detail!;
  }

  Future<void> startPushFromToday(WidgetTester tester) async {
    await tapAndSettle(tester, find.text(Strings.start));
    await tapAndSettle(tester, find.text(Strings.startWorkout));
  }

  /// Push A started in the database, the player open.
  Future<String> openPush(WidgetTester tester) async {
    final id = await db(tester, data.startPush);
    await go(tester, Routes.workout);
    return id;
  }

  Future<void> skipRest(WidgetTester tester) =>
      tapAndSettle(tester, find.text(Strings.skip));

  group('Tap a value to type it', () {
    testWidgets('load and reps open their keypad on a tap', (tester) async {
      await start(tester);
      await startPushFromToday(tester);
      await tester.tap(find.text('40'));
      await app.settle(tester);
      expect(find.text(Strings.loadDialogTitle), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '42.5');
      await tapAndSettle(tester, find.text(Strings.ok));
      expect(find.text('42.5'), findsOneWidget);

      await tester.tap(find.text('10'));
      await app.settle(tester);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text(Strings.reps), findsWidgets);
    });

    testWidgets('the edit-set sheet types values on a tap too', (tester) async {
      await start(tester);
      final id = await openPush(tester);
      await db(tester, () => data.logFirstSets(id, 1));
      await db(tester, () => workouts().endRest(id));
      await tapAndSettle(tester, find.text('10 × 40 kg').first);
      expect(find.text(Strings.editSet), findsOneWidget);
      await tester.tap(find.text('40').last);
      await app.settle(tester);
      expect(find.text(Strings.loadDialogTitle), findsOneWidget);
    });
  });

  group('Match load', () {
    testWidgets('offered, applied, then follows the series; hidden by me', (
      tester,
    ) async {
      await start(tester);
      final id = await openPush(tester);
      // Set 1 at 40.5 kg instead of 40.
      await tester.tap(find.byTooltip('${Strings.load} +'));
      await tester.pump();
      await tapAndSettle(tester, find.text(Strings.done));
      if (find.text(Strings.nice).evaluate().isNotEmpty) {
        await tapAndSettle(tester, find.text(Strings.nice));
      }
      await skipRest(tester);

      final use = find.text(Strings.useLoad('40.5 kg'));
      expect(use, findsOneWidget);
      await tapAndSettle(tester, use);
      expect(use, findsNothing);
      var sets = (await active(tester)).exercises.first.sets;
      expect(sets[1].target.load, 40.5);
      expect(sets[2].target.load, 40, reason: 'only the next set changes');
      expect(find.text('40.5'), findsOneWidget);

      // Set 2 done at 40.5: set 3 gets the same offer.
      await tapAndSettle(tester, find.text(Strings.done));
      if (find.text(Strings.nice).evaluate().isNotEmpty) {
        await tapAndSettle(tester, find.text(Strings.nice));
      }
      await skipRest(tester);
      expect(use, findsOneWidget);

      // Changing set 3's load myself hides it.
      await tapAndSettle(tester, find.byTooltip('${Strings.load} −'));
      expect(use, findsNothing);
      sets = (await active(tester)).exercises.first.sets;
      expect(sets[2].target.load, 40);
      // The plan itself is untouched (the end prompt covers it).
      expect(
        (await active(tester)).workout.planSnapshot!.first.sets[1].load,
        40,
      );
      expect(id, isNotEmpty);
    });

    testWidgets('a bodyweight set done with a load offers it next', (
      tester,
    ) async {
      await start(tester);
      final id = await openPush(tester);
      final plank = (await active(tester)).exercises[2];
      await db(tester, () => workouts().setCurrentExercise(id, plank.id));
      await db(
        tester,
        () => workouts().logSet(
          plank.sets.first.id,
          seconds: 45,
          load: 10,
          unitId: WorkoutData.kgUnit,
          startRest: false,
        ),
      );
      final use = find.text(Strings.useLoad('10 kg'));
      expect(use, findsOneWidget);
      await tapAndSettle(tester, use);
      expect(use, findsNothing);
      final sets = (await active(tester)).exercises[2].sets;
      expect(sets[1].target.load, 10);
      expect(sets[1].target.seconds, 45);
      expect(sets[2].target.load, isNull);
    });

    testWidgets('on the Target line when it fits, above the load otherwise', (
      tester,
    ) async {
      Future<double> offset(bool history) async {
        await start(tester, history: history);
        // The test font (Ahem) is much wider than Inter: a wider screen
        // gives the Target line the room it has on the phone.
        tester.view.physicalSize = const Size(700 * 3, 915 * 3);
        await app.settle(tester);
        final id = await openPush(tester);
        final set = (await active(tester)).exercises.first.sets.first;
        await db(
          tester,
          () => workouts().logSet(
            set.id,
            reps: 10,
            load: 42.5,
            unitId: WorkoutData.kgUnit,
            startRest: false,
          ),
        );
        final use = find.text(Strings.useLoad('42.5 kg'));
        await reveal(tester, use);
        final dy =
            tester.getCenter(use).dy -
            tester.getCenter(find.text(Strings.target('10 × 40 kg'))).dy;
        expect(id, isNotEmpty);
        return dy;
      }

      // No "Last …" (no history): the pill sits on the Target line.
      expect((await offset(false)).abs(), lessThan(4));
    });

    testWidgets('a full Target line puts the pill above the load box', (
      tester,
    ) async {
      await start(tester);
      final id = await openPush(tester);
      final set = (await active(tester)).exercises.first.sets.first;
      await db(
        tester,
        () => workouts().logSet(
          set.id,
          reps: 10,
          load: 42.5,
          unitId: WorkoutData.kgUnit,
          startRest: false,
        ),
      );
      final use = find.text(Strings.useLoad('42.5 kg'));
      await reveal(tester, use);
      final target = find.text(Strings.target('10 × 40 kg'));
      expect(
        tester.getCenter(use).dy,
        greaterThan(tester.getCenter(target).dy + 16),
      );
      expect(
        tester.getCenter(use).dy,
        lessThan(tester.getCenter(find.text(Strings.load.toUpperCase())).dy),
      );
      expect(id, isNotEmpty);
    });

    testWidgets('never offered across units', (tester) async {
      await start(tester);
      final id = await openPush(tester);
      final bench = (await active(tester)).exercises.first;
      await db(
        tester,
        () => workouts().logSet(
          bench.sets.first.id,
          reps: 10,
          load: 6,
          unitId: demo.levelUnitId,
          startRest: false,
        ),
      );
      await app.settle(tester);
      expect(find.text(Strings.done), findsOneWidget);
      expect(find.textContaining('Use '), findsNothing);
      expect(id, isNotEmpty);
    });
  });

  group('Notes', () {
    testWidgets('no exercise note in the player; the setup note is editable', (
      tester,
    ) async {
      await start(tester);
      await openPush(tester);
      expect(find.text(Strings.note), findsNothing);
      expect(find.byIcon(Symbols.edit_note_rounded), findsNothing);

      await tapAndSettle(tester, find.textContaining('Bench 3rd hole'));
      expect(find.text(Strings.setupNote), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Bench 4th hole');
      await tapAndSettle(tester, find.text(Strings.save).last);
      expect(find.text('Bench 4th hole'), findsOneWidget);
      final notes = await db(
        tester,
        () => app.container.read(catalogueRepositoryProvider).getNotes(),
      );
      expect(notes[demo.ex('bench_press_barbell')], 'Bench 4th hole');
    });

    testWidgets('an exercise with no setup note offers to add one', (
      tester,
    ) async {
      await start(tester);
      final id = await openPush(tester);
      final dips = (await active(tester)).exercises[1];
      await db(tester, () => workouts().setCurrentExercise(id, dips.id));
      await tapAndSettle(tester, find.text(Strings.addSetupNote));
      await tester.enterText(find.byType(TextField).last, 'Bench by the door');
      await tapAndSettle(tester, find.text(Strings.save).last);
      expect(find.text('Bench by the door'), findsOneWidget);
      expect(find.text(Strings.addSetupNote), findsNothing);
    });

    testWidgets('workout detail: workout note kept, exercise note hidden', (
      tester,
    ) async {
      await start(tester);
      final id = await db(tester, data.startPush);
      await db(tester, () => data.logFirstSets(id, 2));
      await db(tester, () => workouts().setWorkoutNotes(id, 'Felt strong'));
      final first = (await active(tester)).exercises.first;
      final database = app.db;
      await db(
        tester,
        () =>
            (database.update(
              database.workoutExercises,
            )..where((t) => t.id.equals(first.id))).write(
              const WorkoutExercisesCompanion(notes: Value('Old note')),
            ),
      );
      await db(tester, () => workouts().finish(id));
      await go(tester, Routes.workoutDetail(id));
      expect(find.text('Felt strong'), findsOneWidget);
      expect(find.text('Old note'), findsNothing);
      await tapAndSettle(tester, find.byTooltip(Strings.more).first);
      expect(find.text(Strings.seeProgress), findsOneWidget);
      expect(find.byIcon(Symbols.edit_note_rounded), findsNothing);
    });
  });

  group('Up next', () {
    Finder inSheet(Finder f) =>
        find.descendant(of: find.byType(UpNextSheet), matching: f);

    testWidgets('never opens by itself; the NEXT card opens it; it closes '
        'at the end of the rest', (tester) async {
      await start(tester);
      final id = await openPush(tester);
      await db(tester, () => data.logFirstSets(id, 3));
      await db(tester, () => workouts().endRest(id));
      await tapAndSettle(tester, find.text(Strings.done));
      expect((await active(tester)).workout.isResting, isTrue);
      expect(find.byType(UpNextSheet), findsNothing);

      await tapAndSettle(
        tester,
        find.text(Strings.nextUpExercise.toUpperCase()),
      );
      expect(find.byType(UpNextSheet), findsOneWidget);
      expect(inSheet(find.text('Bench dip')), findsOneWidget);
      expect(inSheet(find.textContaining('Hands on a bench')), findsOneWidget);
      expect(inSheet(find.text(Strings.addSetupNote)), findsOneWidget);
      // No title, no planned sets.
      expect(inSheet(find.text('UP NEXT')), findsNothing);
      expect(inSheet(find.text('PLANNED SETS')), findsNothing);
      // The compact countdown runs.
      expect(inSheet(find.text('2:00')), findsOneWidget);
      app.clock.advance(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      expect(inSheet(find.text('1:55')), findsOneWidget);

      // The rest ends: the sheet closes, the player moves on.
      app.clock.advance(const Duration(seconds: 120));
      await tester.pump(const Duration(seconds: 120));
      await app.settle(tester);
      expect(find.byType(UpNextSheet), findsNothing);
      expect((await active(tester)).workout.isResting, isFalse);
      expect(find.text('Bench dip'), findsWidgets);
    });

    testWidgets('same exercise: the sheet shows it; a swipe closes it', (
      tester,
    ) async {
      await start(tester);
      await openPush(tester);
      await tapAndSettle(tester, find.text(Strings.done));
      expect(find.byType(UpNextSheet), findsNothing);
      await tapAndSettle(
        tester,
        find.text(Strings.nextSetOf(2, 4).toUpperCase()),
      );
      expect(inSheet(find.text('Barbell bench press')), findsOneWidget);
      expect(inSheet(find.textContaining('Bench 3rd hole')), findsOneWidget);
      await tester.drag(
        find.text(Strings.restLabel.toUpperCase()).last,
        const Offset(0, 800),
      );
      await app.settle(tester);
      expect(find.byType(UpNextSheet), findsNothing);
      expect((await active(tester)).workout.isResting, isTrue);
    });

    testWidgets('Skip in the sheet ends the rest and closes it', (
      tester,
    ) async {
      await start(tester);
      await openPush(tester);
      await tapAndSettle(tester, find.text(Strings.done));
      await tapAndSettle(
        tester,
        find.text(Strings.nextSetOf(2, 4).toUpperCase()),
      );
      await tapAndSettle(tester, inSheet(find.text(Strings.skip)));
      expect(find.byType(UpNextSheet), findsNothing);
      expect((await active(tester)).workout.isResting, isFalse);
    });

    testWidgets('an emptied setup note goes back to "Add setup note"', (
      tester,
    ) async {
      await start(tester);
      await openPush(tester);
      await tapAndSettle(tester, find.text(Strings.done));
      await tapAndSettle(
        tester,
        find.text(Strings.nextSetOf(2, 4).toUpperCase()),
      );
      await tapAndSettle(tester, inSheet(find.textContaining('Bench 3rd')));
      await tester.enterText(find.byType(TextField).last, '');
      await tapAndSettle(tester, find.text(Strings.save).last);
      expect(inSheet(find.text(Strings.addSetupNote)), findsOneWidget);
      final notes = await db(
        tester,
        () => app.container.read(catalogueRepositoryProvider).getNotes(),
      );
      expect(notes.containsKey(demo.ex('bench_press_barbell')), isFalse);
    });
  });
}
