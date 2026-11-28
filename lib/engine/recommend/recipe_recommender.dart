import 'dart:math' as math;

import '../../data/models/recipe_model.dart';
import '../text.dart';

typedef SparseVector = Map<String, double>;

class Recommendation {
  const Recommendation(this.recipe, this.score, {this.because});

  final RecipeModel recipe;
  final double score;

  /// The saved/viewed recipe that contributed most to this pick, if any.
  /// Shown in the UI as "Because you saved ...".
  final RecipeModel? because;
}

/// Content-based recommendations, all on device.
///
/// Each recipe becomes a TF-IDF vector built from its ingredients, tags and
/// cuisine. Similarity is cosine. Two things are built on top:
///
///  * [similarTo] - "more like this" for the detail screen.
///  * [forUser]   - a taste profile made from favourites (weight 1.0) and
///    recently viewed recipes (weight 0.5, halving every few views), compared
///    against every recipe the user has not saved yet.
///
/// Both lists are re-ranked with Maximal Marginal Relevance (Carbonell &
/// Goldstein, 1998) so the top results are not five versions of the same
/// dish. With lambda = 1 it is plain similarity ranking.
///
/// When there is no history yet, [forUser] falls back to a Bayesian average
/// of the ratings, so a 5.0 with 3 votes doesn't beat a 4.8 with 2,000.
class RecipeRecommender {
  RecipeRecommender(List<RecipeModel> recipes) : _recipes = recipes {
    _build();
  }

  final List<RecipeModel> _recipes;
  final Map<String, SparseVector> _vectors = {};

  static const _ingredientWeight = 1.0;
  static const _tagWeight = 1.5;
  static const _cuisineWeight = 1.0;

  /// Recent views fade with this half-life (in number of views).
  static const recentHalfLife = 3.0;

  void _build() {
    final raw = <String, Map<String, double>>{};
    final df = <String, int>{};

    for (final r in _recipes) {
      final tf = <String, double>{};
      void add(String term, double w) => tf[term] = (tf[term] ?? 0) + w;

      for (final ing in r.ingredients) {
        // Count each word once per ingredient line so "garlic garlic" in a
        // long name doesn't dominate.
        for (final t in tokenize(ing.name).toSet()) {
          add(t, _ingredientWeight);
        }
      }
      for (final tag in r.tags) {
        add('tag:${tag.toLowerCase()}', _tagWeight);
      }
      add('cuisine:${foldAccents(r.cuisine.toLowerCase())}', _cuisineWeight);
      if (r.category != r.cuisine) {
        add('cat:${foldAccents(r.category.toLowerCase())}', _cuisineWeight);
      }

      raw[r.id] = tf;
      for (final t in tf.keys) {
        df[t] = (df[t] ?? 0) + 1;
      }
    }

    final n = _recipes.length;
    raw.forEach((id, tf) {
      final v = <String, double>{};
      tf.forEach((t, f) {
        // Smoothed idf; a term present in every recipe still gets a little
        // weight instead of exactly zero.
        final idf = math.log((1 + n) / (1 + df[t]!)) + 1;
        v[t] = f * idf;
      });
      _vectors[id] = _normalised(v);
    });
  }

  SparseVector? vectorOf(String id) => _vectors[id];

  double similarity(String a, String b) {
    final va = _vectors[a], vb = _vectors[b];
    if (va == null || vb == null) return 0;
    return cosine(va, vb);
  }

  List<Recommendation> similarTo(
    RecipeModel recipe, {
    int limit = 5,
    double lambda = 0.75,
  }) {
    final q = _vectors[recipe.id];
    if (q == null) return const [];
    final candidates = {
      for (final r in _recipes)
        if (r.id != recipe.id) r: cosine(q, _vectors[r.id]!),
    };
    return [
      for (final r in _mmr(candidates, limit, lambda))
        Recommendation(r, candidates[r]!, because: recipe),
    ];
  }

  /// [favorites] and [recent] are ordered most recent first.
  List<Recommendation> forUser({
    required List<RecipeModel> favorites,
    required List<RecipeModel> recent,
    int limit = 6,
    double lambda = 0.7,
  }) {
    final weights = <RecipeModel, double>{};
    for (final f in favorites) {
      weights[f] = (weights[f] ?? 0) + 1.0;
    }
    for (var i = 0; i < recent.length; i++) {
      final w = 0.5 * math.pow(0.5, i / recentHalfLife).toDouble();
      weights[recent[i]] = (weights[recent[i]] ?? 0) + w;
    }

    final saved = favorites.map((r) => r.id).toSet();
    final pool = _recipes.where((r) => !saved.contains(r.id)).toList();
    if (pool.isEmpty) return const [];

    if (weights.isEmpty) {
      final scores = {for (final r in pool) r: bayesianRating(r)};
      final ranked = scores.keys.toList()
        ..sort((a, b) => scores[b]!.compareTo(scores[a]!));
      return [
        for (final r in ranked.take(limit)) Recommendation(r, scores[r]!),
      ];
    }

    final profile = <String, double>{};
    weights.forEach((r, w) {
      _vectors[r.id]?.forEach((t, x) => profile[t] = (profile[t] ?? 0) + w * x);
    });
    final p = _normalised(profile);

    final scores = {for (final r in pool) r: cosine(p, _vectors[r.id]!)};
    final picked = _mmr(scores, limit, lambda);

    return [
      for (final r in picked)
        Recommendation(r, scores[r]!, because: _strongestReason(r, weights)),
    ];
  }

  /// Rating pulled toward the catalogue mean when there are few votes.
  /// C is the median vote count, m the mean rating.
  late final int _medianVotes = () {
    final counts = _recipes.map((e) => e.ratingCount).toList()..sort();
    return counts.isEmpty ? 0 : counts[counts.length ~/ 2];
  }();

  late final double _meanRating = _recipes.isEmpty
      ? 0.0
      : _recipes.map((e) => e.rating).reduce((a, b) => a + b) /
          _recipes.length;

  double bayesianRating(RecipeModel r) {
    final c = _medianVotes;
    final m = _meanRating;
    final v = r.ratingCount;
    if (v + c == 0) return r.rating;
    return (c * m + v * r.rating) / (c + v);
  }

  RecipeModel? _strongestReason(
    RecipeModel candidate,
    Map<RecipeModel, double> weights,
  ) {
    RecipeModel? best;
    var bestScore = 0.0;
    weights.forEach((r, w) {
      if (r.id == candidate.id) return;
      final s = w * similarity(r.id, candidate.id);
      if (s > bestScore) {
        bestScore = s;
        best = r;
      }
    });
    return best;
  }

  List<RecipeModel> _mmr(
    Map<RecipeModel, double> relevance,
    int limit,
    double lambda,
  ) {
    final remaining = relevance.keys.toList();
    final selected = <RecipeModel>[];
    while (selected.length < limit && remaining.isNotEmpty) {
      RecipeModel? best;
      var bestScore = double.negativeInfinity;
      for (final c in remaining) {
        var redundancy = 0.0;
        for (final s in selected) {
          final sim = similarity(c.id, s.id);
          if (sim > redundancy) redundancy = sim;
        }
        final score = lambda * relevance[c]! - (1 - lambda) * redundancy;
        if (score > bestScore) {
          bestScore = score;
          best = c;
        }
      }
      selected.add(best!);
      remaining.remove(best);
    }
    return selected;
  }

  static double cosine(SparseVector a, SparseVector b) {
    // Iterate over the smaller map.
    final (small, large) = a.length <= b.length ? (a, b) : (b, a);
    var dot = 0.0;
    small.forEach((t, x) {
      final y = large[t];
      if (y != null) dot += x * y;
    });
    return dot; // both vectors are unit length
  }

  static SparseVector _normalised(SparseVector v) {
    var sq = 0.0;
    for (final x in v.values) {
      sq += x * x;
    }
    if (sq == 0) return v;
    final norm = math.sqrt(sq);
    return {for (final e in v.entries) e.key: e.value / norm};
  }
}
