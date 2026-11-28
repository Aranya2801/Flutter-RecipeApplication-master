import 'package:flutter_recipe_app/engine/search/recipe_search_index.dart';
import 'package:flutter_recipe_app/engine/search/search_filters.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final catalog = loadCatalog();
  final index = RecipeSearchIndex(catalog.recipes);

  List<String> ids(String q, [SearchFilters f = SearchFilters.none]) =>
      [for (final h in index.search(q, filters: f)) h.recipe.id];

  test('exact title word finds the recipe', () {
    expect(ids('risotto'), ['r001']);
  });

  test('tolerates one typo', () {
    expect(ids('risoto').first, 'r001');
    expect(ids('croisant').first, 'r007');
    expect(ids('soufle').first, 'r005');
  });

  test('accents do not matter', () {
    expect(ids('souffle'), ids('soufflé'));
  });

  test('recipes matching every word rank first', () {
    final hits = index.search('chicken curry');
    expect(hits.first.recipe.id, 'r004');
    expect(hits.first.matchedTerms, 2);
    expect(hits.skip(1).every((h) => h.matchedTerms < 2), isTrue);
  });

  test('exact matches beat prefix matches ("egg" is not "eggplant")', () {
    final egg = ids('egg');
    // r003 (mezze) and r004 (green curry) only contain eggplant.
    expect(egg.indexOf('r003'), greaterThan(egg.indexOf('r006')));
    expect(egg.take(2), containsAll(['r006', 'r002']));
    expect(ids('eggplant'), unorderedEquals(['r003', 'r004']));
  });

  test('short words are not fuzzy matched', () {
    // "thai" is one edit from "that", which appears in other descriptions.
    expect(ids('thai'), unorderedEquals(['r004', 'r010']));
  });

  test('prefix match works while typing', () {
    expect(ids('noodl'), containsAll(['r002', 'r010']));
  });

  test('nothing found returns an empty list', () {
    expect(ids('zzzz'), isEmpty);
  });

  group('filters', () {
    test('filters apply on top of the query', () {
      const vegetarian = SearchFilters(tags: {'vegetarian'});
      for (final h in index.search('rice', filters: vegetarian)) {
        expect(h.recipe.hasTag('vegetarian'), isTrue);
      }
    });

    test('filters alone browse the catalogue', () {
      const quick = SearchFilters(maxTotalMinutes: 30);
      final hits = index.search('', filters: quick);
      expect(hits, isNotEmpty);
      expect(hits.every((h) => h.recipe.totalTimeMin <= 30), isTrue);
    });

    test('sort by quickest', () {
      final hits = index.search('', filters: const SearchFilters(
        maxCalories: 2000,
        sort: SearchSort.quickest,
      ));
      final times = [for (final h in hits) h.recipe.totalTimeMin];
      expect(times, [...times]..sort());
    });

    test('activeCount ignores sort', () {
      const f = SearchFilters(
        difficulty: 'beginner',
        tags: {'vegan', 'quick'},
        sort: SearchSort.rating,
      );
      expect(f.activeCount, 3);
      expect(f.copyWith(clearDifficulty: true).activeCount, 2);
    });
  });
}
