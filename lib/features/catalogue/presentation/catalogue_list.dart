import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_bodybuilding_program/app/strings.dart';
import 'package:my_bodybuilding_program/app/theme/app_colors.dart';
import 'package:my_bodybuilding_program/app/theme/app_tokens.dart';
import 'package:my_bodybuilding_program/app/widgets/common.dart';
import 'package:my_bodybuilding_program/app/widgets/empty_state.dart';
import 'package:my_bodybuilding_program/app/widgets/exercise_image.dart';
import 'package:my_bodybuilding_program/features/catalogue/domain/catalogue.dart';
import 'package:my_bodybuilding_program/features/catalogue/presentation/catalogue_providers.dart';
import 'package:my_bodybuilding_program/features/workout/presentation/up_next_sheet.dart';

/// Search field, muscle and equipment filter chips and the matching
/// exercises grouped by movement: the body shared by the catalogue screen
/// and the exercise picker.
class CatalogueList extends ConsumerStatefulWidget {
  const new({
    required this.onExerciseTap,
    required this.onCreate,
    this.onExercisePreview,
    this.showArchivedToggle = true,
    this.initialMuscleIds = const {},
    this.excludeExerciseIds = const {},
    this.thumbSize = 64,
    this.trailingChevron = true,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    this.bottomSpace = 96,
    super.key,
  });

  final ValueChanged<Exercise> onExerciseTap;

  /// Opens the create screen, with the search text as a suggested name.
  final ValueChanged<String> onCreate;

  /// When set, each row ends with the eye that previews the exercise.
  final ValueChanged<Exercise>? onExercisePreview;
  final bool showArchivedToggle;
  final Set<String> initialMuscleIds;
  final Set<String> excludeExerciseIds;
  final double thumbSize;
  final bool trailingChevron;
  final EdgeInsets padding;

  /// Room left under the list (for a FAB).
  final double bottomSpace;

  @override
  ConsumerState<CatalogueList> createState() => _CatalogueListState();
}

class _CatalogueListState extends ConsumerState<CatalogueList> {
  final _search = TextEditingController();
  late Set<String> _muscleIds = {...widget.initialMuscleIds};
  Set<String> _equipmentIds = const {};
  bool _archived = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(exercisesProvider).value ?? const <Exercise>[];
    final muscles = ref.watch(visibleMusclesProvider);
    final equipment = ref.watch(visibleEquipmentProvider);
    final movements = ref.watch(movementsByIdProvider);
    final activeCount = all.where((e) => !e.isArchived).length;
    final query = _search.text.trim();
    final results = [
      for (final e in filterExercises(
        all,
        query: query,
        muscleIds: _muscleIds,
        equipmentIds: _equipmentIds,
        archived: _archived,
        movementNames: {for (final m in movements.values) m.id: m.name},
      ))
        if (!widget.excludeExerciseIds.contains(e.id)) e,
    ];
    final items = <Object>[
      for (final group in groupByMovement(results, movements)) ...[
        group.movement?.name ?? Strings.otherMovement,
        ...group.exercises,
      ],
    ];

    return Column(
      children: [
        Padding(
          padding: widget.padding,
          child: SearchField(
            controller: _search,
            hint: widget.showArchivedToggle
                ? Strings.searchExercises(activeCount)
                : Strings.searchExercisesShort,
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _ChipRow(
          padding: widget.padding,
          children: [
            if (widget.showArchivedToggle)
              AppFilterChip(
                label: Strings.archived,
                icon: Symbols.inventory_2_rounded,
                selected: _archived,
                onSelected: (v) => setState(() => _archived = v),
              ),
            for (final muscle in muscles)
              AppFilterChip(
                label: muscle.name,
                selected: _muscleIds.contains(muscle.id),
                onSelected: (selected) => setState(
                  () => _muscleIds = _toggle(_muscleIds, muscle.id, selected),
                ),
              ),
          ],
        ),
        if (equipment.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          _ChipRow(
            padding: widget.padding,
            children: [
              for (final item in equipment)
                AppFilterChip(
                  label: item.name,
                  selected: _equipmentIds.contains(item.id),
                  onSelected: (selected) => setState(
                    () => _equipmentIds = _toggle(
                      _equipmentIds,
                      item.id,
                      selected,
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Expanded(
          child: results.isEmpty
              ? _empty(query)
              : ListView.builder(
                  padding: widget.padding.copyWith(
                    top: AppSpacing.xs,
                    bottom: widget.bottomSpace,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) => switch (items[index]) {
                    final Exercise exercise => CatalogueRow(
                      exercise: exercise,
                      thumbSize: widget.thumbSize,
                      trailingChevron: widget.trailingChevron,
                      onTap: () => widget.onExerciseTap(exercise),
                      onPreview: widget.onExercisePreview == null
                          ? null
                          : () => widget.onExercisePreview!(exercise),
                    ),
                    final Object title => _GroupHeader(
                      '$title',
                      first: index == 0,
                    ),
                  },
                ),
        ),
      ],
    );
  }

  static Set<String> _toggle(Set<String> ids, String id, bool selected) => {
    for (final other in ids)
      if (other != id) other,
    if (selected) id,
  };

  Widget _empty(String query) {
    if (_archived &&
        query.isEmpty &&
        _muscleIds.isEmpty &&
        _equipmentIds.isEmpty) {
      return const EmptyState(
        icon: Symbols.inventory_2_rounded,
        title: Strings.noArchivedExercises,
        body: Strings.noArchivedExercisesBody,
      );
    }
    return EmptyState(
      icon: Symbols.search_off_rounded,
      title: query.isEmpty
          ? Strings.noExercises
          : Strings.noExerciseMatches(query),
      body: Strings.noExercisesBody,
      action: TextButton.icon(
        onPressed: () => widget.onCreate(query),
        icon: const Icon(Symbols.add_rounded),
        label: Text(
          query.isEmpty ? Strings.newExercise : Strings.createNamed(query),
        ),
      ),
    );
  }
}

/// A horizontally scrolling row of filter chips.
class _ChipRow extends StatelessWidget {
  const new({required this.padding, required this.children});

  final EdgeInsets padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 32,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: padding,
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
      itemBuilder: (_, index) => children[index],
    ),
  );
}

/// The name of a movement above its exercises.
class _GroupHeader extends StatelessWidget {
  const new(this.title, {required this.first});

  final String title;
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      top: first ? AppSpacing.xs : AppSpacing.lg,
      bottom: AppSpacing.xxs,
    ),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: context.text.titleSmall!.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
    ),
  );
}

/// A catalogue row: start image, name and muscles.
class CatalogueRow extends ConsumerWidget {
  const new({
    required this.exercise,
    required this.onTap,
    this.onPreview,
    this.thumbSize = 64,
    this.trailingChevron = true,
    super.key,
  });

  final Exercise exercise;
  final VoidCallback onTap;

  /// Opens the exercise sheet (the eye at the end of the row).
  final VoidCallback? onPreview;
  final double thumbSize;
  final bool trailingChevron;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final muscles = ref.watch(exerciseMuscleNamesProvider(exercise.id));
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: thumbSize + 16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              ExerciseThumb(exerciseId: exercise.id, size: thumbSize),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      exercise.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium,
                    ),
                    if (muscles.isNotEmpty)
                      Text(
                        muscles,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodyMedium!.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (onPreview case final preview?)
                ExercisePreviewButton(onPressed: preview),
              if (trailingChevron)
                Icon(
                  Symbols.chevron_right_rounded,
                  color: colors.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
