import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_bodybuilding_program/app/router.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/app/widgets/common.dart';
import 'package:my_bodybuilding_program/features/catalogue/presentation/catalogue_list.dart';
import 'package:my_bodybuilding_program/features/program/data/program_repository.dart';
import 'package:my_bodybuilding_program/features/program/domain/program.dart';
import 'package:my_bodybuilding_program/features/program/domain/set_target.dart';
import 'package:my_bodybuilding_program/features/program/presentation/session_editor_screen.dart';
import 'package:my_bodybuilding_program/features/workout/presentation/up_next_sheet.dart';

import '../helpers/demo_data.dart';
import '../helpers/reveal.dart';
import '../helpers/test_app.dart';

/// v1.0.7: duplicate session, exercise preview in the session editor and
/// the exercise picker.
void main() {
  late TestApp app;
  late DemoData demo;

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    app = TestApp();
    await app.pump(tester);
    demo = DemoData(app.container);
    await tester.runAsync(demo.create);
    await app.settle(tester);
  }

  Future<void> go(WidgetTester tester, String location) async {
    app.container.read(routerProvider).push(location).ignore();
    await app.settle(tester);
  }

  Future<T> db<T>(WidgetTester tester, Future<T> Function() f) async {
    final result = (await tester.runAsync(f)) as T;
    await app.settle(tester);
    return result;
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await reveal(tester, finder);
    await tester.tap(finder);
    await app.settle(tester);
  }

  ProgramRepository program() => app.container.read(programRepositoryProvider);

  Finder inPreview(Finder f) =>
      find.descendant(of: find.byType(ExercisePreviewSheet), matching: f);

  Finder inPicker(Finder f) =>
      find.descendant(of: find.byType(CatalogueList), matching: f);

  group('Duplicate session', () {
    testWidgets('copies the session after the original and opens the copy', (
      tester,
    ) async {
      await start(tester);
      await go(tester, Routes.session(demo.pushId));
      await tapAndSettle(tester, find.byTooltip(Strings.more));
      // Same menu as Delete session.
      expect(find.text(Strings.deleteSession), findsOneWidget);
      await tapAndSettle(tester, find.text(Strings.duplicateSession));

      expect(find.text(Strings.sessionDuplicated), findsOneWidget);
      final overview = await db(tester, program().getOverview);
      expect(overview.sessions.map((s) => s.session.name), [
        'Pull A',
        'Push A',
        'Push A (copy)',
        'Legs',
      ]);
      // The pointer doesn't move.
      expect(overview.nextSessionId, demo.pushId);
      final copy = overview.sessions[2];
      final original = overview.sessions[1];
      expect(copy.toPlan(), original.toPlan());

      // The copy is open in the editor, in place of the original's.
      final editor = tester.widget<SessionEditorScreen>(
        find.byType(SessionEditorScreen),
      );
      expect(editor.sessionId, copy.session.id);
      expect(find.widgetWithText(TextField, 'Push A (copy)'), findsOneWidget);
      expect(find.text('4 × 10 · 40 kg · rest 2:00'), findsOneWidget);

      // Back returns to the screen below, not to the original's editor.
      app.container.read(routerProvider).pop();
      await app.settle(tester);
      expect(find.byType(SessionEditorScreen), findsNothing);
    });

    testWidgets('uses the name being typed', (tester) async {
      await start(tester);
      await go(tester, Routes.session(demo.legsId));
      await tester.enterText(find.byType(TextField).first, 'Legs B');
      await tester.pump();
      await tapAndSettle(tester, find.byTooltip(Strings.more));
      await tapAndSettle(tester, find.text(Strings.duplicateSession));
      final overview = await db(tester, program().getOverview);
      expect(overview.sessions.map((s) => s.session.name), [
        'Pull A',
        'Push A',
        'Legs B',
        'Legs B (copy)',
      ]);
    });
  });

  group('Exercise preview', () {
    testWidgets('the eye in the session editor opens the sheet with the '
        'planned sets', (tester) async {
      await start(tester);
      await go(tester, Routes.session(demo.pushId));
      final eyes = find.byTooltip(Strings.previewExercise);
      expect(eyes, findsNWidgets(6));
      final icon = tester.widget<Icon>(
        find.descendant(of: eyes.first, matching: find.byType(Icon)),
      );
      expect(icon.icon, Symbols.visibility_rounded);

      await tapAndSettle(tester, eyes.first);
      expect(find.byType(ExercisePreviewSheet), findsOneWidget);
      expect(inPreview(find.text('Barbell bench press')), findsOneWidget);
      expect(
        inPreview(find.text(Strings.formCues.toUpperCase())),
        findsOneWidget,
      );
      expect(
        inPreview(find.text(Strings.plannedSets.toUpperCase())),
        findsOneWidget,
      );
      expect(inPreview(find.text(Strings.setLabel(4))), findsOneWidget);
      expect(inPreview(find.text('10 × 40 kg')), findsNWidgets(4));
      expect(
        inPreview(find.text(Strings.restBetweenSetsOf('2:00'))),
        findsOneWidget,
      );
      expect(
        inPreview(find.text('Bench 3rd hole, feet flat, grip on the rings.')),
        findsOneWidget,
      );
      // No rest timer outside a workout.
      expect(inPreview(find.text(Strings.skip)), findsNothing);

      // A pyramid in a custom unit.
      Navigator.of(tester.element(find.byType(ExercisePreviewSheet))).pop();
      await app.settle(tester);
      await tapAndSettle(tester, eyes.at(3));
      expect(inPreview(find.text('Lying leg curl')), findsOneWidget);
      expect(inPreview(find.text('12 × 5 level')), findsOneWidget);
      expect(inPreview(find.text('8 × 7 level')), findsOneWidget);
    });

    testWidgets('the eye in the picker opens the sheet over it; the picker '
        'keeps its search and filters', (tester) async {
      await start(tester);
      await go(tester, Routes.session(demo.legsId));
      await tapAndSettle(tester, find.text(Strings.addExercise));
      await tester.enterText(inPicker(find.byType(TextField)), 'hip thrust');
      await tester.pump();
      await tapAndSettle(
        tester,
        inPicker(find.widgetWithText(AppFilterChip, 'Barbell')),
      );
      final row = find.widgetWithText(CatalogueRow, 'Hip thrust');
      expect(row, findsOneWidget);

      await tapAndSettle(
        tester,
        find.descendant(
          of: row,
          matching: find.byTooltip(Strings.previewExercise),
        ),
      );
      expect(find.byType(ExercisePreviewSheet), findsOneWidget);
      expect(inPreview(find.text('Hip thrust')), findsOneWidget);
      expect(inPreview(find.textContaining('Upper back on a bench')), findsOne);
      expect(inPreview(find.text(Strings.addSetupNote)), findsOneWidget);
      expect(
        inPreview(find.text(Strings.plannedSets.toUpperCase())),
        findsNothing,
      );
      // Nothing was picked: the picker is still open below the sheet.
      expect(find.byType(CatalogueList), findsOneWidget);
      expect(
        await db(tester, () => program().getSessionPlan(demo.legsId)),
        isA<SessionPlan>().having((p) => p.exercises.length, 'exercises', 5),
      );

      // Swipe the sheet down: back to the picker as it was.
      await tester.drag(
        find.byType(ExercisePreviewSheet),
        const Offset(0, 800),
      );
      await app.settle(tester);
      expect(find.byType(ExercisePreviewSheet), findsNothing);
      expect(find.byType(CatalogueList), findsOneWidget);
      final field = tester.widget<TextField>(inPicker(find.byType(TextField)));
      expect(field.controller!.text, 'hip thrust');
      final chip = tester.widget<AppFilterChip>(
        inPicker(find.widgetWithText(AppFilterChip, 'Barbell')),
      );
      expect(chip.selected, isTrue);
      expect(row, findsOneWidget);

      // Tapping the row itself still picks the exercise.
      await tapAndSettle(
        tester,
        find.descendant(of: row, matching: find.text('Hip thrust')),
      );
      expect(find.byType(ExercisePreviewSheet), findsNothing);
      expect(find.byType(CatalogueList), findsNothing);
      final plan = (await db(
        tester,
        () => program().getSessionPlan(demo.legsId),
      ))!.toPlan();
      expect(plan, hasLength(6));
      expect(plan.last.exerciseId, demo.ex('hip_thrust_barbell'));
      expect(plan.last.sets, List.filled(3, SetTarget.defaultReps));
    });
  });
}
