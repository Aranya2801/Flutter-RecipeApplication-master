import 'dart:convert';

import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../models/recipe_model.dart';

/// Everything that ships inside recipes.json, parsed once.
class RecipeCatalog {
  RecipeCatalog({
    required List<RecipeModel> recipes,
    required List<CategoryModel> categories,
  })  : recipes = List.unmodifiable(recipes),
        categories = List.unmodifiable(_withCounts(categories, recipes)),
        _byId = {for (final r in recipes) r.id: r};

  final List<RecipeModel> recipes;
  final List<CategoryModel> categories;
  final Map<String, RecipeModel> _byId;

  RecipeModel? byId(String id) => _byId[id];

  /// Resolves ids in order and silently drops ones that no longer exist
  /// (e.g. a favourite saved by an older version of the dataset).
  List<RecipeModel> resolve(Iterable<String> ids) =>
      [for (final id in ids) if (_byId[id] case final r?) r];

  factory RecipeCatalog.fromJsonString(String source) {
    final data = json.decode(source) as Map<String, dynamic>;
    final recipes = [
      for (final e in data['recipes'] as List)
        RecipeModel.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
    final categories = [
      for (final e in (data['categories'] as List?) ?? const <Object>[])
        CategoryModel.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
    return RecipeCatalog(recipes: recipes, categories: categories);
  }

  static List<CategoryModel> _withCounts(
    List<CategoryModel> categories,
    List<RecipeModel> recipes,
  ) {
    final counts = <String, int>{};
    for (final r in recipes) {
      counts[r.category] = (counts[r.category] ?? 0) + 1;
    }
    // Cuisines with no recipes yet are hidden instead of showing "0 recipes".
    return [
      for (final c in categories)
        if ((counts[c.name] ?? 0) > 0) c.withCount(counts[c.name]!),
    ];
  }
}

class RecipeAssetSource {
  RecipeAssetSource({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  Future<RecipeCatalog> load() async {
    final raw = await _bundle.loadString(AppConstants.recipesDataPath);
    return RecipeCatalog.fromJsonString(raw);
  }
}
