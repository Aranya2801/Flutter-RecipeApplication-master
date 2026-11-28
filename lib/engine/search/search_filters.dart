import 'package:equatable/equatable.dart';

import '../../data/models/recipe_model.dart';

enum SearchSort {
  relevance('Best match'),
  rating('Top rated'),
  quickest('Quickest'),
  lightest('Fewest calories');

  const SearchSort(this.label);
  final String label;
}

class SearchFilters extends Equatable {
  const SearchFilters({
    this.difficulty,
    this.category,
    this.maxTotalMinutes,
    this.maxCalories,
    this.tags = const {},
    this.sort = SearchSort.relevance,
  });

  final String? difficulty;
  final String? category;
  final int? maxTotalMinutes;
  final int? maxCalories;

  /// A recipe has to carry every tag listed here.
  final Set<String> tags;
  final SearchSort sort;

  static const none = SearchFilters();

  /// Number of active filters, for the badge on the filter button.
  /// Sort order is not counted.
  int get activeCount =>
      (difficulty != null ? 1 : 0) +
      (category != null ? 1 : 0) +
      (maxTotalMinutes != null ? 1 : 0) +
      (maxCalories != null ? 1 : 0) +
      tags.length;

  bool get isEmpty => activeCount == 0;

  bool matches(RecipeModel r) {
    if (difficulty != null && r.difficulty != difficulty) return false;
    if (category != null && r.category != category) return false;
    if (maxTotalMinutes != null && r.totalTimeMin > maxTotalMinutes!) {
      return false;
    }
    if (maxCalories != null && r.caloriesPerServing > maxCalories!) {
      return false;
    }
    for (final t in tags) {
      if (!r.hasTag(t)) return false;
    }
    return true;
  }

  // Nullable fields need explicit "clear" flags, otherwise copyWith(x: null)
  // can't tell "keep" from "remove".
  SearchFilters copyWith({
    String? difficulty,
    bool clearDifficulty = false,
    String? category,
    bool clearCategory = false,
    int? maxTotalMinutes,
    bool clearMaxTotalMinutes = false,
    int? maxCalories,
    bool clearMaxCalories = false,
    Set<String>? tags,
    SearchSort? sort,
  }) =>
      SearchFilters(
        difficulty: clearDifficulty ? null : (difficulty ?? this.difficulty),
        category: clearCategory ? null : (category ?? this.category),
        maxTotalMinutes: clearMaxTotalMinutes
            ? null
            : (maxTotalMinutes ?? this.maxTotalMinutes),
        maxCalories:
            clearMaxCalories ? null : (maxCalories ?? this.maxCalories),
        tags: tags ?? this.tags,
        sort: sort ?? this.sort,
      );

  @override
  List<Object?> get props =>
      [difficulty, category, maxTotalMinutes, maxCalories, tags, sort];
}
