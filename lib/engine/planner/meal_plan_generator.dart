import 'dart:math' as math;

import '../../data/models/meal_plan.dart';
import '../../data/models/recipe_model.dart';

/// Fills the empty slots of a week plan.
///
/// This is a greedy search, one slot at a time, with a cost made of four
/// parts (lower is better):
///
///   calories   |kcal - slot budget| / slot budget. The budget is whatever is
///              left of the daily goal after meals the user already picked,
///              split by the remaining slots' shares, so a heavy dinner you
///              chose yourself makes the generated lunch lighter.
///   fit        breakfast-type dishes in the breakfast slot, not at dinner.
///   repetition +0.35 for every time the recipe is already in the week;
///              the same recipe twice in one day is not allowed.
///   jitter     up to 0.3 of seeded noise so "Shuffle" gives a different but
///              still sensible week. Same seed, same plan.
///
/// Greedy is fine here: there are 21 slots and the cost terms are mostly
/// independent. It is not an optimal solver and the docs say so.
class MealPlanGenerator {
  MealPlanGenerator(
    this.recipes, {
    this.repeatPenalty = 0.35,
    this.jitter = 0.3,
  });

  final List<RecipeModel> recipes;
  final double repeatPenalty;
  final double jitter;

  static const defaultSlots = [
    MealSlot.breakfast,
    MealSlot.lunch,
    MealSlot.dinner,
  ];

  WeekPlan fill(
    WeekPlan plan, {
    required int dailyCalories,
    int seed = 0,
    List<MealSlot> slots = defaultSlots,
  }) {
    if (recipes.isEmpty) return plan;
    final rng = math.Random(seed);
    final byId = {for (final r in recipes) r.id: r};

    final usage = <String, int>{};
    for (final id in plan.recipeIds) {
      usage[id] = (usage[id] ?? 0) + 1;
    }

    var result = plan;
    for (var day = 0; day < 7; day++) {
      final todays = <String>{...result.recipeIdsForDay(day)};

      var usedKcal = 0;
      for (final id in todays) {
        usedKcal += byId[id]?.caloriesPerServing ?? 0;
      }
      final open = slots.where((s) => !result.isFilled(day, s)).toList();
      var openShare = open.fold<double>(0, (a, s) => a + s.calorieShare);

      for (final slot in open) {
        final remaining = math.max(dailyCalories - usedKcal, 0);
        final budget =
            math.max(remaining * slot.calorieShare / openShare, 150.0);

        RecipeModel? best;
        var bestCost = double.infinity;
        for (final r in recipes) {
          if (todays.contains(r.id)) continue;
          final cost = (r.caloriesPerServing - budget).abs() / budget +
              slotFit(r, slot) +
              repeatPenalty * (usage[r.id] ?? 0) +
              jitter * rng.nextDouble();
          if (cost < bestCost) {
            bestCost = cost;
            best = r;
          }
        }
        if (best == null) continue; // fewer recipes than slots in a day

        result = result.assign(day, slot, best.id);
        todays.add(best.id);
        usage[best.id] = (usage[best.id] ?? 0) + 1;
        usedKcal += best.caloriesPerServing;
        openShare -= slot.calorieShare;
      }
    }
    return result;
  }

  static bool isBreakfastLike(RecipeModel r) =>
      r.category == 'Breakfast' ||
      r.hasTag('breakfast') ||
      r.category == 'Baking';

  static bool isDessert(RecipeModel r) =>
      r.category == 'Desserts' || r.hasTag('dessert');

  /// 0 means a good fit for the slot.
  static double slotFit(RecipeModel r, MealSlot slot) {
    final breakfast = isBreakfastLike(r);
    final dessert = isDessert(r);
    return switch (slot) {
      MealSlot.breakfast => breakfast ? 0.0 : 0.9,
      MealSlot.lunch => breakfast ? 0.6 : (dessert ? 0.5 : 0.0),
      MealSlot.dinner => breakfast ? 0.8 : (dessert ? 0.6 : 0.0),
      MealSlot.snack => (breakfast || dessert) ? 0.0 : 0.3,
    };
  }
}
