import 'package:flutter_recipe_app/engine/recommend/recipe_recommender.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final catalog = loadCatalog();
  final rec = RecipeRecommender(catalog.recipes);

  test('vectors are unit length', () {
    for (final r in catalog.recipes) {
      final v = rec.vectorOf(r.id)!;
      final sq = v.values.fold<double>(0, (a, x) => a + x * x);
      expect(sq, closeTo(1, 1e-9));
    }
  });

  test('similarity is symmetric and 1 with itself', () {
    expect(rec.similarity('r004', 'r010'), closeTo(rec.similarity('r010', 'r004'), 1e-12));
    expect(rec.similarity('r001', 'r001'), closeTo(1, 1e-9));
  });

  test('the two Thai dishes are each other\'s closest match', () {
    expect(rec.similarTo(recipe(catalog, 'r004')).first.recipe.id, 'r010');
    expect(rec.similarTo(recipe(catalog, 'r010')).first.recipe.id, 'r004');
  });

  test('the two French pastry dishes pair up', () {
    expect(rec.similarTo(recipe(catalog, 'r005')).first.recipe.id, 'r007');
  });

  test('similarTo never returns the recipe itself', () {
    for (final r in catalog.recipes) {
      expect(rec.similarTo(r, limit: 9).map((e) => e.recipe.id), isNot(contains(r.id)));
    }
  });

  test('cold start ranks by Bayesian rating', () {
    final picks = rec.forUser(favorites: const [], recent: const []);
    expect(picks, hasLength(6));
    expect(picks.every((p) => p.because == null), isTrue);
    final scores = [for (final p in picks) p.score];
    expect(scores, [...scores]..sort((a, b) => b.compareTo(a)));
  });

  test('Bayesian rating pulls low-vote recipes toward the mean', () {
    final r = recipe(catalog, 'r001');
    final b = rec.bayesianRating(r);
    final mean = catalog.recipes.map((e) => e.rating).reduce((a, b) => a + b) /
        catalog.recipes.length;
    // Somewhere between the raw rating and the catalogue mean.
    expect(b, inInclusiveRange(
      r.rating < mean ? r.rating : mean,
      r.rating < mean ? mean : r.rating,
    ));
  });

  test('saved recipes are excluded and explain the picks', () {
    final curry = recipe(catalog, 'r004');
    final picks = rec.forUser(favorites: [curry], recent: const []);
    expect(picks.map((p) => p.recipe.id), isNot(contains('r004')));
    expect(picks.first.recipe.id, 'r010');
    expect(picks.first.because, curry);
  });

  test('MMR with lambda 1 is plain similarity order', () {
    final r = recipe(catalog, 'r002');
    final picks = rec.similarTo(r, limit: 5, lambda: 1);
    final scores = [for (final p in picks) p.score];
    expect(scores, [...scores]..sort((a, b) => b.compareTo(a)));
  });
}
