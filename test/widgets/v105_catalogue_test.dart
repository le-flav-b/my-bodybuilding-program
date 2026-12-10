import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_bodybuilding_program/app/router.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/app/widgets/alternating_exercise_images.dart';
import 'package:my_bodybuilding_program/app/widgets/exercise_image.dart';
import 'package:my_bodybuilding_program/features/catalogue/data/catalogue_repository.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';
import 'package:my_bodybuilding_program/features/catalogue/presentation/catalogue_list.dart';

import '../helpers/reveal.dart';
import '../helpers/test_app.dart';

/// v1.0.5: catalogue grouped by movement, equipment filter, alias search,
/// alternating start/end images, equipment and movement fields.
void main() {
  late TestApp app;
  late Map<String, Exercise> bySeedKey;

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    app = TestApp();
    await app.pump(tester);
    final exercises = await tester.runAsync(
      app.container.read(catalogueRepositoryProvider).getExercises,
    );
    bySeedKey = {for (final e in exercises!) e.seedKey!: e};
  }

  Future<void> go(WidgetTester tester, String location) async {
    app.container.read(routerProvider).push(location).ignore();
    await app.settle(tester);
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().length <= 1) await reveal(tester, finder);
    await tester.tap(finder);
    await app.settle(tester);
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(CatalogueList),
        matching: find.byType(TextField),
      ),
      text,
    );
    await tester.pump();
    await app.settle(tester);
  }

  /// Taps the chip [label] of the filter row [row] (0 muscles,
  /// 1 equipment), scrolling it into view.
  Future<void> chip(WidgetTester tester, int row, String label) async {
    final rows = find.descendant(
      of: find.byType(CatalogueList),
      matching: find.byWidgetPredicate(
        (w) => w is ListView && w.scrollDirection == Axis.horizontal,
      ),
    );
    final chips = find
        .descendant(of: rows.at(row), matching: find.byType(Scrollable))
        .first;
    final target = find.descendant(of: chips, matching: find.text(label));
    await tester.scrollUntilVisible(target, 100, scrollable: chips);
    await tester.pump();
    await tester.tap(target);
    await app.settle(tester);
  }

  Finder rowOf(String name) =>
      find.descendant(of: find.byType(CatalogueRow), matching: find.text(name));

  /// The opacity of each image of the alternating block, in order.
  List<double> opacities(WidgetTester tester) => [
    for (final w in tester.widgetList<AnimatedOpacity>(
      find.descendant(
        of: find.byType(AlternatingExerciseImages),
        matching: find.byType(AnimatedOpacity),
      ),
    ))
      w.opacity,
  ];

  group('Catalogue', () {
    testWidgets('groups by movement, A–Z', (tester) async {
      await start(tester);
      await go(tester, Routes.exercises);
      await search(tester, 'barbell bench');
      final header = find.descendant(
        of: find.byType(CatalogueList),
        matching: find.text('Bench press'),
      );
      expect(header, findsOneWidget);
      expect(rowOf('Barbell bench press'), findsOneWidget);
      // The header sits above its exercises.
      expect(
        tester.getTopLeft(header).dy,
        lessThan(tester.getTopLeft(rowOf('Barbell bench press')).dy),
      );
    });

    testWidgets('search finds aliases and movement names', (tester) async {
      await start(tester);
      await go(tester, Routes.exercises);
      await search(tester, 'pause bench');
      expect(rowOf('Barbell bench press'), findsOneWidget);
      await search(tester, 'clean & snatch');
      expect(rowOf('Kettlebell snatch'), findsOneWidget);
    });

    testWidgets('equipment AND muscle filters', (tester) async {
      await start(tester);
      await go(tester, Routes.exercises);
      await search(tester, 'row');
      expect(rowOf('Barbell row'), findsOneWidget);

      await chip(tester, 1, 'Kettlebell');
      expect(rowOf('Barbell row'), findsNothing);
      expect(rowOf('Kettlebell row'), findsOneWidget);

      // A muscle the kettlebell rows don't train: nothing left.
      await chip(tester, 0, 'Calves');
      expect(rowOf('Kettlebell row'), findsNothing);
    });
  });

  group('Alternating images', () {
    testWidgets('alternate every second; tap pauses; swipe switches', (
      tester,
    ) async {
      await start(tester);
      await go(tester, Routes.exercise(bySeedKey['bench_press_barbell']!.id));
      final shown = opacities(tester);
      expect([...shown]..sort(), [0, 1]);

      // Exactly one switch in any one-second window (target opacities).
      Future<void> tick() => tester.pump(const Duration(seconds: 1));

      await tick();
      final flipped = shown.reversed.toList();
      expect(opacities(tester), flipped);
      await tick();
      expect(opacities(tester), shown);

      // Tap: paused, with the pause glyph; the image holds.
      await tester.tap(find.byType(AlternatingExerciseImages));
      await tester.pump();
      expect(find.byIcon(Symbols.pause_rounded), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(opacities(tester), shown);

      // Tap again: plays.
      await tester.tap(find.byType(AlternatingExerciseImages));
      await tester.pump();
      expect(find.byIcon(Symbols.pause_rounded), findsNothing);
      await tick();
      expect(opacities(tester), flipped);

      // Swipe: the other image, paused.
      await tester.drag(
        find.byType(AlternatingExerciseImages),
        const Offset(-200, 0),
      );
      await tester.pump();
      expect(opacities(tester), shown);
      expect(find.byIcon(Symbols.pause_rounded), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(opacities(tester), shown);
    });

    testWidgets('reduce motion: side by side, still', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await start(tester);
      await go(tester, Routes.exercise(bySeedKey['bench_press_barbell']!.id));
      final images = find.descendant(
        of: find.byType(AlternatingExerciseImages),
        matching: find.byType(ExerciseImageView),
      );
      expect(images, findsNWidgets(2));
      expect(opacities(tester), isEmpty);
      final (a, b) = (
        tester.getTopLeft(images.first),
        tester.getTopLeft(images.last),
      );
      expect(a.dy, b.dy);
      expect(a.dx, lessThan(b.dx));
    });

    testWidgets('one image (static hold) is shown still', (tester) async {
      await start(tester);
      final plank = bySeedKey['core_hold_bodyweight_plank']!;
      expect(plank.endImage, isNull);
      await go(tester, Routes.exercise(plank.id));
      expect(
        find.descendant(
          of: find.byType(AlternatingExerciseImages),
          matching: find.byType(ExerciseImageView),
        ),
        findsOneWidget,
      );
      expect(opacities(tester), isEmpty);
    });

    testWidgets('detail shows movement, equipment and aliases', (tester) async {
      await start(tester);
      await go(tester, Routes.exercise(bySeedKey['bench_press_barbell']!.id));
      expect(find.text('Bench press · Barbell · Bench'), findsOneWidget);
      expect(
        find.text(
          Strings.alsoCalled(
            bySeedKey['bench_press_barbell']!.aliases.join(', '),
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('Edit', () {
    testWidgets('picks a movement and equipment for a new exercise', (
      tester,
    ) async {
      await start(tester);
      await go(tester, Routes.newExercise());
      await tester.enterText(
        find.widgetWithText(TextField, Strings.exerciseName),
        'Landmine twist',
      );
      await tester.pump();

      await tapAndSettle(tester, find.text(Strings.noMovement));
      await tapAndSettle(tester, find.text(Strings.newMovementEllipsis));
      await tester.enterText(find.byType(TextField).last, 'Twist station');
      await tester.pump();
      await tapAndSettle(tester, find.text(Strings.add));
      expect(find.text('Twist station'), findsOneWidget);

      await tapAndSettle(tester, find.text('Plate-loaded machine'));
      await tapAndSettle(tester, find.text('Barbell'));
      await tapAndSettle(tester, find.text(Strings.save));

      final repository = app.container.read(catalogueRepositoryProvider);
      final created = (await tester.runAsync(repository.getExercises))!
          .firstWhere((e) => e.name == 'Landmine twist');
      final movements = (await tester.runAsync(repository.getMovements))!;
      final equipment = {
        for (final q in (await tester.runAsync(repository.getEquipment))!)
          q.id: q.name,
      };
      expect(
        movements.singleWhere((m) => m.id == created.movementId).name,
        'Twist station',
      );
      // Pick order: the first one is the main one.
      expect(created.equipmentIds.map((id) => equipment[id]), [
        'Plate-loaded machine',
        'Barbell',
      ]);
    });
  });

  group('Settings › Library', () {
    testWidgets('adds equipment and lists movements', (tester) async {
      await start(tester);
      await go(tester, Routes.settings);
      await tapAndSettle(tester, find.text(Strings.equipment));
      await tapAndSettle(tester, find.text(Strings.addEquipment));
      await tester.enterText(find.byType(TextField), 'Sandbag');
      await tester.pump();
      await tapAndSettle(tester, find.text(Strings.add));
      await reveal(tester, find.text('Sandbag'));
      expect(find.text(Strings.exerciseCount(0)), findsOneWidget);

      await go(tester, Routes.movements);
      expect(find.text(Strings.movements), findsOneWidget);
      expect(find.text('Back extension'), findsOneWidget);
    });
  });
}
