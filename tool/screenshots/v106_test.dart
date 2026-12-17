import 'package:flutter_test/flutter_test.dart';
import 'package:my_bodybuilding_program/app/router.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/features/settings/data/settings_repository.dart';
import 'package:my_bodybuilding_program/features/settings/domain/app_settings.dart';
import 'package:my_bodybuilding_program/features/workout/data/workout_repository.dart';

import '../../test/helpers/demo_data.dart';
import '../../test/helpers/reveal.dart';
import '../../test/helpers/test_app.dart';
import '../../test/helpers/workout_data.dart';
import 'harness.dart';

/// Renders the v1.0.6 workout screens (match load, setup note to add, the
/// "Up next" sheet opened from the rest view's NEXT card) in light and dark. Run with
/// `flutter test tool/screenshots`.
void main() {
  setUpAll(loadAppFonts);

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    final theme = mode.name;

    Future<(TestApp, WorkoutData, String)> start(
      WidgetTester tester, {
      bool history = true,
    }) async {
      usePhoneFrame(tester);
      final app = TestApp();
      await tester.runAsync(
        () => app.container.read(settingsRepositoryProvider).setThemeMode(mode),
      );
      await app.pump(tester);
      final demo = DemoData(app.container);
      await tester.runAsync(demo.create);
      await app.settle(tester);
      final data = WorkoutData(app, demo);
      if (history) {
        await tester.runAsync(data.pastWorkouts);
        await app.settle(tester);
      }
      final id = (await tester.runAsync(data.startPush))!;
      await app.settle(tester);
      app.container.read(routerProvider).push(Routes.workout).ignore();
      await app.settle(tester);
      return (app, data, id);
    }

    WorkoutRepository workouts(TestApp app) =>
        app.container.read(workoutRepositoryProvider);

    testWidgets('player match load ($theme)', (tester) async {
      final (app, data, id) = await start(tester);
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
      // Collapse the images so the card shows.
      await tester.tap(find.byTooltip(Strings.hideImages));
      await app.settle(tester);
      await capture(tester, 'v106_player_match-load_$theme');
    });

    testWidgets('player match load inline ($theme)', (tester) async {
      // No "Last …" on the Target line: the pill fits next to the target.
      final (app, data, id) = await start(tester, history: false);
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
      await tester.tap(find.byTooltip(Strings.hideImages));
      await app.settle(tester);
      await capture(tester, 'v106_player_match-load-inline_$theme');
    });

    testWidgets('player add setup note ($theme)', (tester) async {
      final (app, data, id) = await start(tester);
      await tester.runAsync(() async {
        final dips = (await data.detail(id)).exercises[1];
        await workouts(app).setCurrentExercise(id, dips.id);
      });
      await app.settle(tester);
      await capture(tester, 'v106_player_add-setup-note_$theme');
    });

    testWidgets('player up next ($theme)', (tester) async {
      final (app, data, id) = await start(tester);
      await tester.runAsync(() async {
        await data.logFirstSets(id, 3);
        await workouts(app).endRest(id);
      });
      await app.settle(tester);
      app.clock.advance(const Duration(minutes: 2));
      await reveal(tester, find.text(Strings.done));
      await tester.tap(find.text(Strings.done));
      await app.settle(tester);
      final next = find.text(Strings.nextUpExercise.toUpperCase());
      await reveal(tester, next);
      await tester.tap(next);
      await app.settle(tester);
      await capture(tester, 'v106_player_up-next_$theme');
    });
  }
}
