import 'dart:math' as math;

import '../../data/models/recipe_model.dart';
import '../text.dart';
import 'search_filters.dart';

class SearchHit {
  const SearchHit(
    this.recipe,
    this.score,
    this.matchedTerms, [
    this.exactTerms = 0,
  ]);

  final RecipeModel recipe;
  final double score;

  /// Query tokens that found something in this recipe.
  final int matchedTerms;

  /// Query tokens that matched a word exactly (not by prefix or typo).
  final int exactTerms;
}

/// In-memory full text index over the recipe catalogue.
///
/// Scoring is BM25 (k1 = 1.2, b = 0.75) on a weighted bag of words where a
/// word in the title counts more than the same word in the description.
/// This is the "BM25F-lite" approach: fields are merged into one weighted
/// term frequency before saturation, rather than scored separately.
///
/// Each query token can match a document term in three ways:
///   * exact          weight 1.0
///   * prefix         weight 0.8 (so "chick" finds "chicken" while typing)
///   * one/two typos  weight 0.6 (so "risoto" still finds "risotto")
/// and the best of those is used.
///
/// Results are ordered by how many query tokens matched, then how many of
/// those were exact, then score. So "chicken curry" ranks a recipe with both
/// words above one that only mentions chicken a lot, and "egg" ranks dishes
/// with eggs above dishes with eggplant (which a pure score would not,
/// because "egg" is common and so has a low idf).
///
/// Typos are only allowed on tokens of 5+ letters (1 edit) or 8+ (2 edits);
/// with 4 letters "thai" is one edit from "that", which is in half the
/// descriptions.
class RecipeSearchIndex {
  RecipeSearchIndex(List<RecipeModel> recipes, {this.k1 = 1.2, this.b = 0.75})
      : _recipes = recipes {
    _build();
  }

  static const fieldWeights = {
    'title': 3.0,
    'tags': 2.0,
    'cuisine': 2.0,
    'ingredients': 1.5,
    'description': 1.0,
  };

  final double k1;
  final double b;
  final List<RecipeModel> _recipes;

  final List<Map<String, double>> _tf = [];
  final List<double> _docLen = [];
  final Map<String, int> _df = {};
  double _avgLen = 1;

  void _build() {
    for (final r in _recipes) {
      final tf = <String, double>{};
      var len = 0.0;
      void add(String text, double w) {
        for (final t in tokenize(text)) {
          tf[t] = (tf[t] ?? 0) + w;
          len += w;
        }
      }

      add(r.title, fieldWeights['title']!);
      add(r.tags.join(' '), fieldWeights['tags']!);
      add('${r.cuisine} ${r.category}', fieldWeights['cuisine']!);
      add(r.ingredients.map((i) => i.name).join(' '),
          fieldWeights['ingredients']!);
      add(r.description, fieldWeights['description']!);

      _tf.add(tf);
      _docLen.add(len);
      for (final t in tf.keys) {
        _df[t] = (_df[t] ?? 0) + 1;
      }
    }
    if (_docLen.isNotEmpty) {
      _avgLen = _docLen.reduce((a, b) => a + b) / _docLen.length;
    }
  }

  Iterable<String> get vocabulary => _df.keys;

  double idf(String term) {
    final n = _recipes.length;
    final df = _df[term] ?? 0;
    return math.log(1 + (n - df + 0.5) / (df + 0.5));
  }

  double _bm25(int doc, String term) {
    final f = _tf[doc][term];
    if (f == null) return 0;
    final norm = 1 - b + b * (_docLen[doc] / _avgLen);
    return idf(term) * (f * (k1 + 1)) / (f + k1 * norm);
  }

  /// Vocabulary terms a query token can stand for, with a match weight.
  Map<String, double> expand(String token) {
    final out = <String, double>{};
    if (_df.containsKey(token)) out[token] = 1.0;

    final maxTypos = token.length >= 8 ? 2 : (token.length >= 5 ? 1 : 0);
    for (final term in _df.keys) {
      if (term == token) continue;
      var w = 0.0;
      if (token.length >= 3 && term.startsWith(token)) {
        w = 0.8;
      } else if (maxTypos > 0 &&
          boundedEditDistance(token, term, maxTypos) <= maxTypos) {
        w = 0.6;
      }
      if (w > (out[term] ?? 0)) out[term] = w;
    }
    return out;
  }

  List<SearchHit> search(
    String query, {
    SearchFilters filters = SearchFilters.none,
  }) {
    final tokens = tokenize(query).toSet().toList();
    final hits = <SearchHit>[];

    if (tokens.isEmpty) {
      // Browsing with filters only.
      for (final r in _recipes) {
        if (filters.matches(r)) hits.add(SearchHit(r, 0, 0));
      }
      return _sorted(hits, filters.sort == SearchSort.relevance
          ? SearchSort.rating
          : filters.sort);
    }

    final expansions = [for (final t in tokens) expand(t)];

    for (var d = 0; d < _recipes.length; d++) {
      final r = _recipes[d];
      if (!filters.matches(r)) continue;

      var score = 0.0;
      var matched = 0;
      var exact = 0;
      for (var q = 0; q < tokens.length; q++) {
        final exactScore = _bm25(d, tokens[q]);
        if (exactScore > 0) {
          score += exactScore;
          matched++;
          exact++;
          continue;
        }
        var best = 0.0;
        expansions[q].forEach((term, weight) {
          final s = weight * _bm25(d, term);
          if (s > best) best = s;
        });
        if (best > 0) {
          score += best;
          matched++;
        }
      }
      if (matched > 0) hits.add(SearchHit(r, score, matched, exact));
    }
    return _sorted(hits, filters.sort);
  }

  List<SearchHit> _sorted(List<SearchHit> hits, SearchSort sort) {
    int byRelevance(SearchHit a, SearchHit b) {
      final m = b.matchedTerms.compareTo(a.matchedTerms);
      if (m != 0) return m;
      final e = b.exactTerms.compareTo(a.exactTerms);
      if (e != 0) return e;
      final s = b.score.compareTo(a.score);
      return s != 0 ? s : b.recipe.rating.compareTo(a.recipe.rating);
    }

    final cmp = switch (sort) {
      SearchSort.relevance => byRelevance,
      SearchSort.rating => (SearchHit a, SearchHit b) =>
          b.recipe.rating.compareTo(a.recipe.rating),
      SearchSort.quickest => (SearchHit a, SearchHit b) =>
          a.recipe.totalTimeMin.compareTo(b.recipe.totalTimeMin),
      SearchSort.lightest => (SearchHit a, SearchHit b) =>
          a.recipe.caloriesPerServing.compareTo(b.recipe.caloriesPerServing),
    };
    return hits..sort(cmp);
  }
}
