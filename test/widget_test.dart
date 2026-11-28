import 'package:flutter_recipe_app/data/models/recipe_model.dart';
import 'package:flutter_recipe_app/presentation/widgets/common/difficulty_badge.dart';
import 'package:flutter_recipe_app/presentation/widgets/common/star_rating.dart';
import 'package:flutter_recipe_app/presentation/widgets/recipe/ingredient_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// Widgets that load network images need plugins, so these stick to the
// pure ones.
Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('DifficultyBadge labels', (tester) async {
    await tester.pumpWidget(_wrap(const Column(children: [
      DifficultyBadge(difficulty: 'beginner'),
      DifficultyBadge(difficulty: 'advanced', compact: true),
    ])));
    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('Adv'), findsOneWidget);
  });

  testWidgets('StarRating draws five stars with half steps', (tester) async {
    await tester.pumpWidget(_wrap(const StarRating(rating: 3.5)));
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
    expect(find.byIcon(Icons.star_half_rounded), findsOneWidget);
    expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);
  });

  testWidgets('IngredientTile shows a friendly amount and ticks off', (tester) async {
    const ing = Ingredient(id: 'i1', name: 'Soy sauce', amount: 1.5, unit: 'tbsp');
    await tester.pumpWidget(_wrap(const SizedBox(width: 360, child: IngredientTile(ingredient: ing))));

    expect(find.text('1½ tbsp'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);

    await tester.tap(find.text('Soy sauce'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });
}
