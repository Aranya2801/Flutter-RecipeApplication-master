import 'package:flutter_recipe_app/data/models/meal_plan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final catalog = loadCatalog();

  group('dataset', () {
    test('loads all recipes with ingredients and steps', () {
      expect(catalog.recipes, hasLength(10));
      for (final r in catalog.recipes) {
        expect(r.ingredients, isNotEmpty, reason: r.id);
        expect(r.steps, isNotEmpty, reason: r.id);
      }
    });

    test('nutrition is consistent with the Atwater factors (within 10%)', () {
      for (final r in catalog.recipes) {
        final n = r.nutrition;
        final atwater = n.proteinG * 4 + n.carbsG * 4 + n.fatG * 9;
        expect((atwater - n.calories).abs() / n.calories, lessThan(0.1), reason: r.id);
        expect(n.calories, r.caloriesPerServing, reason: r.id);
      }
    });

    test('category counts come from the recipes, empty ones hidden', () {
      final thai = catalog.categories.firstWhere((c) => c.name == 'Thai');
      expect(thai.recipeCount, 2);
      expect(catalog.categories.any((c) => c.name == 'Indian'), isFalse);
      final total = catalog.categories.fold<int>(0, (a, c) => a + c.recipeCount);
      expect(total, catalog.recipes.length);
    });

    test('resolve skips unknown ids', () {
      expect(catalog.resolve(['r002', 'nope', 'r001']).map((r) => r.id), ['r002', 'r001']);
    });
  });

  group('RecipeModel scaling', () {
    final risotto = recipe(catalog, 'r001');

    test('scales amounts and does not compound', () {
      final eight = risotto.ingredientsFor(8);
      expect(eight.first.amount, 800);
      // Going 4 -> 8 -> 3 must equal 4 -> 3 directly.
      expect(risotto.ingredientsFor(3).first.amount, closeTo(300, 1e-9));
      expect(risotto.ingredients.first.amount, 400);
    });

    test('leaves "to taste" alone', () {
      final salt = risotto.ingredientsFor(8).last;
      expect(salt.isToTaste, isTrue);
      expect(salt.amount, 1);
    });
  });

  group('WeekPlan', () {
    test('assign, remove, clear', () {
      var p = const WeekPlan.empty().assign(1, MealSlot.lunch, 'r003');
      expect(p.recipeAt(1, MealSlot.lunch), 'r003');
      p = p.assign(1, MealSlot.lunch, 'r004');
      expect(p.plannedCount, 1);
      p = p.remove(1, MealSlot.lunch);
      expect(p.isEmpty, isTrue);
    });

    test('round-trips through json', () {
      final p = const WeekPlan.empty()
          .assign(0, MealSlot.breakfast, 'r008')
          .assign(6, MealSlot.dinner, 'r009')
          .withHouseholdSize(4);
      expect(WeekPlan.fromJson(p.toJson()), p);
    });

    test('household size is clamped', () {
      expect(const WeekPlan.empty().withHouseholdSize(0).householdSize, 1);
      expect(const WeekPlan.empty().withHouseholdSize(99).householdSize, 12);
    });
  });
}
