import '../../data/models/meal_plan.dart';
import '../../data/models/recipe_model.dart';

/// Per-person nutrition for each day of a plan (one serving per meal).
class PlanNutrition {
  PlanNutrition._(this.days);

  factory PlanNutrition.of(
    WeekPlan plan,
    RecipeModel? Function(String id) lookup,
  ) {
    final days = <NutritionInfo>[];
    for (var d = 0; d < 7; d++) {
      var total = const NutritionInfo.zero();
      for (final id in plan.recipeIdsForDay(d)) {
        final r = lookup(id);
        if (r != null) total = total + r.nutrition;
      }
      days.add(total);
    }
    return PlanNutrition._(days);
  }

  /// Index 0 is Monday.
  final List<NutritionInfo> days;

  int get weekCalories => days.fold(0, (a, n) => a + n.calories);

  /// Average over days that have at least one meal planned.
  int get averagePlannedDayCalories {
    final planned = days.where((n) => n.calories > 0).toList();
    if (planned.isEmpty) return 0;
    return (planned.fold<int>(0, (a, n) => a + n.calories) / planned.length)
        .round();
  }
}
