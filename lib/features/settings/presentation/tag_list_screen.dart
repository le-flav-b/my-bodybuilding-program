import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/app/theme/app_colors.dart';
import 'package:my_bodybuilding_program/app/theme/app_tokens.dart';
import 'package:my_bodybuilding_program/app/widgets/dialogs.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';
import 'package:my_bodybuilding_program/features/catalogue/presentation/catalogue_controller.dart';
import 'package:my_bodybuilding_program/features/catalogue/presentation/catalogue_providers.dart';

/// The three user-managed lists of Settings › Library.
enum TagKind { muscle, equipment, movement }

/// One entry of a [TagKind] list.
typedef _Tag = ({String id, String name, bool hidden});

/// A list used to tag or group exercises (muscles, equipment or
/// movements): add, rename, hide; delete when no exercise uses it.
class TagListScreen extends ConsumerWidget {
  const new({required this.kind, super.key});

  final TagKind kind;

  String get _title => switch (kind) {
    TagKind.muscle => Strings.muscles,
    TagKind.equipment => Strings.equipment,
    TagKind.movement => Strings.movements,
  };

  String get _newTitle => switch (kind) {
    TagKind.muscle => Strings.newMuscle,
    TagKind.equipment => Strings.newEquipment,
    TagKind.movement => Strings.newMovement,
  };

  String get _renameTitle => switch (kind) {
    TagKind.muscle => Strings.renameMuscle,
    TagKind.equipment => Strings.renameEquipment,
    TagKind.movement => Strings.renameMovement,
  };

  String get _addLabel => switch (kind) {
    TagKind.muscle => Strings.addMuscle,
    TagKind.equipment => Strings.addEquipment,
    TagKind.movement => Strings.addMovement,
  };

  List<_Tag> _tags(WidgetRef ref) => switch (kind) {
    TagKind.muscle => [
      for (final m in ref.watch(musclesProvider).value ?? const <Muscle>[])
        (id: m.id, name: m.name, hidden: m.hidden),
    ],
    TagKind.equipment => [
      for (final q
          in ref.watch(equipmentProvider).value ?? const <EquipmentItem>[])
        (id: q.id, name: q.name, hidden: q.hidden),
    ],
    TagKind.movement => [
      for (final v in ref.watch(movementsProvider).value ?? const <Movement>[])
        (id: v.id, name: v.name, hidden: v.hidden),
    ],
  };

  Map<String, int> _counts(WidgetRef ref) =>
      switch (kind) {
        TagKind.muscle => ref.watch(muscleExerciseCountsProvider).value,
        TagKind.equipment => ref.watch(equipmentExerciseCountsProvider).value,
        TagKind.movement => ref.watch(movementExerciseCountsProvider).value,
      } ??
      const <String, int>{};

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final name = await showTextPrompt(
      context,
      title: _newTitle,
      label: Strings.muscleName,
      confirmLabel: Strings.add,
    );
    if (name == null) return;
    final controller = ref.read(catalogueControllerProvider);
    await switch (kind) {
      TagKind.muscle => controller.addMuscle(name),
      TagKind.equipment => controller.addEquipment(name),
      TagKind.movement => controller.addMovement(name),
    };
  }

  Future<void> _setHidden(WidgetRef ref, String id, {required bool hidden}) {
    final controller = ref.read(catalogueControllerProvider);
    return switch (kind) {
      TagKind.muscle => controller.setMuscleHidden(id, hidden: hidden),
      TagKind.equipment => controller.setEquipmentHidden(id, hidden: hidden),
      TagKind.movement => controller.setMovementHidden(id, hidden: hidden),
    };
  }

  Future<void> _delete(WidgetRef ref, String id) {
    final controller = ref.read(catalogueControllerProvider);
    return switch (kind) {
      TagKind.muscle => controller.deleteMuscle(id),
      TagKind.equipment => controller.deleteEquipment(id),
      TagKind.movement => controller.deleteMovement(id),
    };
  }

  Future<void> _rename(WidgetRef ref, String id, String name) {
    final controller = ref.read(catalogueControllerProvider);
    return switch (kind) {
      TagKind.muscle => controller.renameMuscle(id, name),
      TagKind.equipment => controller.renameEquipment(id, name),
      TagKind.movement => controller.renameMovement(id, name),
    };
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    _Tag tag,
    int count,
  ) async {
    final name = await showTextPrompt(
      context,
      title: _renameTitle,
      label: Strings.muscleName,
      initial: tag.name,
      extraActions: (dialogContext) => [
        if (count > 0)
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              unawaited(_setHidden(ref, tag.id, hidden: true));
            },
            child: const Text(Strings.hide),
          )
        else
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: dialogContext.colors.error,
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              unawaited(_delete(ref, tag.id));
            },
            child: const Text(Strings.delete),
          ),
      ],
    );
    if (name != null && name != tag.name) {
      await _rename(ref, tag.id, name);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = _tags(ref);
    final counts = _counts(ref);
    final visible = tags.where((t) => !t.hidden).toList();
    final hidden = tags.where((t) => t.hidden).toList();
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          for (final tag in visible)
            ListTile(
              title: Text(tag.name),
              subtitle: Text(Strings.exerciseCount(counts[tag.id] ?? 0)),
              trailing: IconButton(
                tooltip: _renameTitle,
                icon: const Icon(Symbols.edit_rounded),
                onPressed: () => _edit(context, ref, tag, counts[tag.id] ?? 0),
              ),
            ),
          if (hidden.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              child: Text(
                Strings.hidden,
                style: context.text.titleSmall!.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            for (final tag in hidden)
              ListTile(
                title: Text(
                  tag.name,
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                subtitle: const Text(Strings.hiddenFromFilters),
                trailing: IconButton(
                  tooltip: Strings.show,
                  icon: const Icon(Symbols.visibility_off_rounded),
                  onPressed: () => _setHidden(ref, tag.id, hidden: false),
                ),
              ),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context, ref),
        icon: const Icon(Symbols.add_rounded),
        label: Text(_addLabel),
      ),
    );
  }
}
