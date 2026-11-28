import 'package:flutter_recipe_app/engine/shopping/shopping_list_builder.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final catalog = loadCatalog();

  Map<String, ShoppingItem> build(List<String> ids, int people) {
    final b = ShoppingListBuilder();
    for (final id in ids) {
      b.addRecipe(recipe(catalog, id), people: people);
    }
    return {
      for (final items in b.build().values)
        for (final i in items) i.key: i,
    };
  }

  test('merges the same ingredient across recipes and scales it', () {
    // Risotto (serves 4) + Wellington (serves 6), cooked for 2.
    final items = build(['r001', 'r009'], 2);
    final garlic = items['garlic|count:clove']!;
    expect(garlic.quantity, '3½ cloves'); // 4 * 2/4 + 4 * 2/6
    expect(garlic.recipeTitles, hasLength(2));
    expect(items['white wine|volume']!.quantity, '135 ml');
  });

  test('ml and tbsp of the same thing are added together', () {
    // Soufflé has 200 ml milk; croissants have 300 ml cold milk + 1 tbsp.
    final items = build(['r005', 'r007'], 4);
    expect(items['milk|volume']!.quantity, '240 ml');
  });

  test('different count units stay separate', () {
    final items = build(['r001', 'r009'], 2);
    expect(items['shallot|count:medium'], isNotNull);
    expect(items['shallot|count:large'], isNotNull);
  });

  test('when the unit is the item, it still gets a name', () {
    final items = build(['r005'], 6);
    expect(items['egg|count:egg']!.quantity, '6 eggs');
    final one = build(['r003'], 1);
    expect(one['lemon|count:lemon']!.quantity, '½ lemon');
  });

  test('to-taste lines are kept without a number', () {
    final items = build(['r001'], 4);
    expect(items['salt black pepper|taste']!.quantity, 'to taste');
  });

  test('spoon-only volumes stay in spoons', () {
    final items = build(['r005'], 6);
    expect(items['cream tartar|volume']!.quantity, '¼ tsp');
  });

  group('aisles', () {
    test('uses words, not substrings', () {
      expect(ShoppingListBuilder.aisleFor('Large eggs'), Aisle.dairy);
      expect(ShoppingListBuilder.aisleFor('Large eggplants'), Aisle.produce);
    });

    test('pantry wins over dairy for coconut cream and cream of tartar', () {
      expect(ShoppingListBuilder.aisleFor('Coconut cream'), Aisle.pantry);
      expect(ShoppingListBuilder.aisleFor('Cream of tartar'), Aisle.pantry);
    });

    test('a few others', () {
      expect(ShoppingListBuilder.aisleFor('Fish sauce'), Aisle.pantry);
      expect(ShoppingListBuilder.aisleFor('Chicken thighs'), Aisle.meat);
      expect(ShoppingListBuilder.aisleFor('Ground cumin'), Aisle.spices);
      expect(ShoppingListBuilder.aisleFor('Frozen acai packets'), Aisle.frozen);
      expect(ShoppingListBuilder.aisleFor('Pita breads'), Aisle.bakery);
      expect(ShoppingListBuilder.aisleFor('Strong bread flour'), Aisle.pantry);
    });
  });

  test('every ingredient in the dataset lands in a real aisle', () {
    final unsorted = [
      for (final r in catalog.recipes)
        for (final i in r.ingredients)
          if (ShoppingListBuilder.aisleFor(i.name) == Aisle.other) i.name,
    ];
    expect(unsorted, isEmpty);
  });
}
