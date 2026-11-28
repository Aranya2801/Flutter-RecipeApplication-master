import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/meal_plan.dart';
import '../../../data/models/recipe_model.dart';
import '../../../data/repositories/recipe_repository.dart';
import '../../../engine/planner/meal_plan_generator.dart';
import '../../blocs/meal_plan_cubit.dart';
import '../../widgets/common/recipe_image.dart';
import '../../widgets/common/recipe_picker_sheet.dart';

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  int _day = DateTime.now().weekday - 1;

  Future<void> _pick(MealSlot slot) async {
    final repo = context.read<RecipeRepository>();
    final cubit = context.read<MealPlanCubit>();
    // Best-fitting recipes for this slot first.
    final recipes = [...repo.allRecipes]..sort((a, b) =>
        MealPlanGenerator.slotFit(a, slot).compareTo(MealPlanGenerator.slotFit(b, slot)));
    final picked = await RecipePickerSheet.show(
      context,
      recipes,
      title: '${slot.label} on ${weekDayNames[_day]}',
    );
    if (picked != null) await cubit.assign(_day, slot, picked);
  }

  Future<void> _confirmClear() async {
    final cubit = context.read<MealPlanCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear the whole week?'),
        content: const Text('Every planned meal will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Clear')),
        ],
      ),
    );
    if (ok ?? false) await cubit.clearWeek();
  }

  @override
  Widget build(BuildContext context) {
    final goal = context.read<RecipeRepository>().store.dailyCalorieGoal;
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<MealPlanCubit, MealPlanState>(
          builder: (context, state) {
            final cubit = context.read<MealPlanCubit>();
            final plan = state.plan;
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Meal plan', style: Theme.of(context).textTheme.headlineMedium),
                      ),
                      IconButton(
                        tooltip: 'Shopping list',
                        onPressed: plan.isEmpty ? null : () => context.push('/shopping-list'),
                        icon: const Icon(Icons.shopping_basket_outlined),
                      ),
                      IconButton(
                        tooltip: 'Clear week',
                        onPressed: plan.isEmpty ? null : _confirmClear,
                        icon: const Icon(Icons.delete_sweep_outlined),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Stat(Icons.restaurant_menu_rounded, '${plan.plannedCount} meals planned'),
                      _Stat(
                        Icons.local_fire_department_rounded,
                        '~${state.nutrition.averagePlannedDayCalories} kcal / day',
                      ),
                      _HouseholdStepper(
                        people: plan.householdSize,
                        onChanged: cubit.setHouseholdSize,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: FilledButton.tonalIcon(
                    onPressed: cubit.autoFill,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(plan.isEmpty ? 'Fill my week' : 'Fill empty slots'),
                  ),
                ),
                _DaySelector(
                  selected: _day,
                  dayCalories: [for (final d in state.nutrition.days) d.calories],
                  onSelect: (d) => setState(() => _day = d),
                ),
                _DayBudget(kcal: state.nutrition.days[_day].calories, goal: goal),
                for (final slot in MealSlot.values)
                  _MealSlotTile(
                    slot: slot,
                    recipe: cubit.recipeAt(_day, slot),
                    onAdd: () => _pick(slot),
                    onRemove: () => cubit.remove(_day, slot),
                    onOpen: (r) => context.push('/recipe/${r.id}'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.brandPrimary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: AppTheme.brandPrimary),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.brandPrimary)),
      ]),
    );
  }
}

class _HouseholdStepper extends StatelessWidget {
  const _HouseholdStepper({required this.people, required this.onChanged});

  final int people;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.brandSecondary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Fewer people',
            onPressed: people > 1 ? () => onChanged(people - 1) : null,
            icon: const Icon(Icons.remove_rounded, size: 16),
          ),
          Text(people == 1 ? 'Cooking for 1' : 'Cooking for $people',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'More people',
            onPressed: people < 12 ? () => onChanged(people + 1) : null,
            icon: const Icon(Icons.add_rounded, size: 16),
          ),
        ],
      ),
    );
  }
}

class _DaySelector extends StatelessWidget {
  const _DaySelector({
    required this.selected,
    required this.dayCalories,
    required this.onSelect,
  });

  final int selected;
  final List<int> dayCalories;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().weekday - 1;
    final theme = Theme.of(context);
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        itemCount: 7,
        itemBuilder: (_, i) {
          final isSelected = i == selected;
          final hasMeals = dayCalories[i] > 0;
          return GestureDetector(
            onTap: () => onSelect(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 56,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.brandPrimary : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
                border: i == today && !isSelected
                    ? Border.all(color: AppTheme.brandPrimary, width: 2)
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekDayNames[i].substring(0, 3),
                    style: TextStyle(
                      color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: hasMeals
                          ? (isSelected ? Colors.white : AppTheme.brandPrimary)
                          : Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DayBudget extends StatelessWidget {
  const _DayBudget({required this.kcal, required this.goal});

  final int kcal;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final ratio = goal == 0 ? 0.0 : kcal / goal;
    final over = ratio > 1.1;
    final color = over ? AppTheme.error : (ratio >= 0.8 ? AppTheme.success : AppTheme.brandSecondary);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            kcal == 0 ? 'Nothing planned for this day' : '$kcal of $goal kcal per person',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0).toDouble(),
              minHeight: 6,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
            ),
          ),
        ],
      ),
    );
  }
}

class _MealSlotTile extends StatelessWidget {
  const _MealSlotTile({
    required this.slot,
    required this.recipe,
    required this.onAdd,
    required this.onRemove,
    required this.onOpen,
  });

  final MealSlot slot;
  final RecipeModel? recipe;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final ValueChanged<RecipeModel> onOpen;

  static const _icons = {
    MealSlot.breakfast: Icons.free_breakfast_outlined,
    MealSlot.lunch: Icons.lunch_dining_outlined,
    MealSlot.dinner: Icons.dinner_dining_outlined,
    MealSlot.snack: Icons.cookie_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = recipe;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
      child: Material(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: r == null ? onAdd : () => onOpen(r),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: r == null ? theme.colorScheme.outline : AppTheme.brandPrimary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: r == null
                      ? Container(
                          width: 56,
                          height: 56,
                          color: AppTheme.brandPrimary.withValues(alpha: 0.06),
                          child: Icon(_icons[slot], color: AppTheme.brandPrimary),
                        )
                      : RecipeImage(r.imageUrl, width: 56, height: 56, iconSize: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slot.label.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                          color: AppTheme.brandPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        r?.title ?? 'Add a recipe',
                        style: theme.textTheme.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (r != null)
                        Text(
                          '${r.caloriesPerServing} kcal · ${r.totalTimeMin} min',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                if (r == null)
                  const Icon(Icons.add_circle_outline_rounded, color: AppTheme.brandPrimary)
                else
                  IconButton(
                    tooltip: 'Remove',
                    onPressed: onRemove,
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
