import 'dart:async';

import '../../engine/planner/meal_plan_generator.dart';
import '../../engine/recommend/recipe_recommender.dart';
import '../../engine/search/recipe_search_index.dart';
import '../../engine/search/search_filters.dart';
import '../../engine/shopping/shopping_list_builder.dart';
import '../datasources/recipe_asset_source.dart';
import '../datasources/user_store.dart';
import '../models/meal_plan.dart';
import '../models/recipe_model.dart';

/// Single entry point the blocs talk to.
///
/// The catalogue is read-only and small (it ships with the app), so the
/// search index and recommender are built once up front. User data goes
/// through [UserStore].
class RecipeRepository {
  RecipeRepository(this.catalog, this.store)
      : search = RecipeSearchIndex(catalog.recipes),
        recommender = RecipeRecommender(catalog.recipes),
        planner = MealPlanGenerator(catalog.recipes);

  static Future<RecipeRepository> load(
    RecipeAssetSource source,
    UserStore store,
  ) async =>
      RecipeRepository(await source.load(), store);

  final RecipeCatalog catalog;
  final UserStore store;
  final RecipeSearchIndex search;
  final RecipeRecommender recommender;
  final MealPlanGenerator planner;

  final _changes = StreamController<void>.broadcast();

  /// Fires after favourites or history change, i.e. whenever personal
  /// recommendations may be different.
  Stream<void> get personalisationChanges => _changes.stream;

  Future<void> dispose() => _changes.close();

  // catalogue ---------------------------------------------------------------

  List<RecipeModel> get allRecipes => catalog.recipes;

  List<CategoryModel> get categories => catalog.categories;

  List<RecipeModel> get featured =>
      catalog.recipes.where((r) => r.isFeatured).toList();

  List<RecipeModel> get trending =>
      catalog.recipes.where((r) => r.isTrending).toList();

  List<RecipeModel> inCategory(String category) =>
      catalog.recipes.where((r) => r.category == category).toList();

  RecipeModel? byId(String id) => catalog.byId(id);

  List<SearchHit> searchRecipes(String query, SearchFilters filters) =>
      search.search(query, filters: filters);

  // favourites --------------------------------------------------------------

  List<RecipeModel> get favorites => catalog.resolve(store.favoriteIds);

  bool isFavorite(String id) => store.favoriteIds.contains(id);

  /// Returns true if the recipe is now a favourite.
  Future<bool> toggleFavorite(String id) async {
    final ids = store.favoriteIds;
    final nowFavorite = !ids.contains(id);
    final next = nowFavorite ? [id, ...ids] : [...ids.where((e) => e != id)];
    await store.setFavoriteIds(next);
    _changes.add(null);
    return nowFavorite;
  }

  // history -----------------------------------------------------------------

  List<RecipeModel> get recentlyViewed => catalog.resolve(store.recentIds);

  Future<void> markViewed(String id) async {
    await store.pushRecent(id);
    _changes.add(null);
  }

  Future<void> clearHistory() async {
    await store.clearRecent();
    _changes.add(null);
  }

  // recommendations ---------------------------------------------------------

  List<Recommendation> forYou({int limit = 6}) => recommender.forUser(
        favorites: favorites,
        recent: recentlyViewed,
        limit: limit,
      );

  List<Recommendation> similarTo(RecipeModel recipe, {int limit = 4}) =>
      recommender.similarTo(recipe, limit: limit);

  // meal plan ---------------------------------------------------------------

  WeekPlan loadPlan() =>
      store.mealPlan.retainWhere((id) => catalog.byId(id) != null);

  Future<void> savePlan(WeekPlan plan) => store.saveMealPlan(plan);

  WeekPlan autoFill(WeekPlan plan, {required int seed}) => planner.fill(
        plan,
        dailyCalories: store.dailyCalorieGoal,
        seed: seed,
      );

  Map<Aisle, List<ShoppingItem>> shoppingList(WeekPlan plan) {
    final builder = ShoppingListBuilder();
    for (final id in plan.recipeIds) {
      final r = catalog.byId(id);
      if (r != null) builder.addRecipe(r, people: plan.householdSize);
    }
    return builder.build();
  }
}
