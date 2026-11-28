import 'package:flutter_recipe_app/data/models/meal_plan.dart';
import 'package:flutter_recipe_app/engine/planner/meal_plan_generator.dart';
import 'package:flutter_recipe_app/engine/planner/plan_nutrition.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final catalog = loadCatalog();
  // No jitter: these tests check the cost function, not the shuffle.
  final generator = MealPlanGenerator(catalog.recipes, jitter: 0);
  const slots = MealPlanGenerator.defaultSlots;

  WeekPlan fill([WeekPlan plan = const WeekPlan.empty(), int kcal = 2000]) =>
      generator.fill(plan, dailyCalories: kcal);

  test('fills every breakfast, lunch and dinner', () {
    final plan = fill();
    expect(plan.plannedCount, 21);
    for (var d = 0; d < 7; d++) {
      for (final s in slots) {
        expect(plan.isFilled(d, s), isTrue, reason: 'day $d ${s.name}');
      }
      expect(plan.isFilled(d, MealSlot.snack), isFalse);
    }
  });

  test('never repeats a recipe within a day', () {
    final plan = fill();
    for (var d = 0; d < 7; d++) {
      final ids = plan.recipeIdsForDay(d);
      expect(ids.toSet().length, ids.length);
    }
  });

  test('keeps meals the user already chose', () {
    final mine = const WeekPlan.empty().assign(0, MealSlot.dinner, 'r009');
    final plan = fill(mine);
    expect(plan.recipeAt(0, MealSlot.dinner), 'r009');
    expect(plan.recipeIdsForDay(0).where((id) => id == 'r009'), hasLength(1));
  });

  test('a heavy fixed dinner pushes lunch lighter', () {
    final free = fill();
    final withWellington = fill(const WeekPlan.empty().assign(0, MealSlot.dinner, 'r009'));
    final kcal = {for (final r in catalog.recipes) r.id: r.caloriesPerServing};
    expect(
      kcal[withWellington.recipeAt(0, MealSlot.lunch)]!,
      lessThanOrEqualTo(kcal[free.recipeAt(0, MealSlot.lunch)]!),
    );
  });

  test('breakfast slots prefer breakfast-type recipes', () {
    final plan = fill();
    var fits = 0;
    for (var d = 0; d < 7; d++) {
      final r = catalog.byId(plan.recipeAt(d, MealSlot.breakfast)!)!;
      if (MealPlanGenerator.isBreakfastLike(r)) fits++;
    }
    // Only two breakfast-type recipes exist; repetition costs push one day off.
    expect(fits, greaterThanOrEqualTo(6));
  });

  test('spreads recipes across the week', () {
    final plan = fill();
    final counts = <String, int>{};
    for (final id in plan.recipeIds) {
      counts[id] = (counts[id] ?? 0) + 1;
    }
    expect(counts.length, catalog.recipes.length);
    expect(counts.values.every((c) => c <= 4), isTrue);
  });

  test('same seed, same plan; different seed, usually different', () {
    final g = MealPlanGenerator(catalog.recipes);
    final a = g.fill(const WeekPlan.empty(), dailyCalories: 2000, seed: 7);
    final b = g.fill(const WeekPlan.empty(), dailyCalories: 2000, seed: 7);
    expect(a, b);
    final others = [for (var s = 0; s < 5; s++) g.fill(const WeekPlan.empty(), dailyCalories: 2000, seed: s)];
    expect(others.any((p) => p != a), isTrue);
  });

  test('PlanNutrition sums per day', () {
    final plan = const WeekPlan.empty()
        .assign(2, MealSlot.breakfast, 'r008')
        .assign(2, MealSlot.dinner, 'r001');
    final n = PlanNutrition.of(plan, catalog.byId);
    expect(n.days[2].calories, 380 + 520);
    expect(n.days[0].calories, 0);
    expect(n.averagePlannedDayCalories, 900);
  });
}
