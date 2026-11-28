import 'dart:convert';

import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../models/meal_plan.dart';

/// Small wrapper around SharedPreferences for everything the user creates.
///
/// Earlier versions put whole RecipeModel objects into two Hive boxes. Hive
/// throws when the same HiveObject is added to a second box, so favouriting a
/// recipe you had just opened crashed. Storing ids avoids that and keeps the
/// recipe content in one place (the bundled catalogue).
class UserStore {
  UserStore(this._prefs);

  final SharedPreferences _prefs;

  static const _favoritesKey = 'favorites_v2';
  static const _recentKey = 'recently_viewed_v2';
  static const _mealPlanKey = 'meal_plan_v2';
  static const _themeKey = 'theme_mode';
  static const _onboardingKey = 'onboarding_done';
  static const _calorieGoalKey = 'daily_calorie_goal';
  static const _searchHistoryKey = 'search_history';

  // favourites: most recently saved first
  List<String> get favoriteIds => _prefs.getStringList(_favoritesKey) ?? [];

  Future<void> setFavoriteIds(List<String> ids) =>
      _prefs.setStringList(_favoritesKey, ids);

  // recently viewed: most recent first, capped
  List<String> get recentIds => _prefs.getStringList(_recentKey) ?? [];

  Future<void> pushRecent(String id) {
    final ids = [id, ...recentIds.where((e) => e != id)];
    return _prefs.setStringList(
      _recentKey,
      ids.take(AppConstants.maxRecentlyViewed).toList(),
    );
  }

  Future<void> clearRecent() => _prefs.remove(_recentKey);

  WeekPlan get mealPlan {
    final raw = _prefs.getString(_mealPlanKey);
    if (raw == null) return const WeekPlan.empty();
    try {
      return WeekPlan.fromJson(json.decode(raw) as Map<String, dynamic>);
    } on FormatException {
      return const WeekPlan.empty();
    }
  }

  Future<void> saveMealPlan(WeekPlan plan) =>
      _prefs.setString(_mealPlanKey, json.encode(plan.toJson()));

  ThemeMode get themeMode => switch (_prefs.getString(_themeKey)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeKey, mode.name);

  bool get onboardingDone => _prefs.getBool(_onboardingKey) ?? false;

  Future<void> setOnboardingDone() => _prefs.setBool(_onboardingKey, true);

  int get dailyCalorieGoal =>
      _prefs.getInt(_calorieGoalKey) ?? AppConstants.dailyCaloriesDefault;

  Future<void> setDailyCalorieGoal(int kcal) =>
      _prefs.setInt(_calorieGoalKey, kcal);

  List<String> get searchHistory =>
      _prefs.getStringList(_searchHistoryKey) ?? [];

  Future<void> pushSearch(String query) {
    final q = query.trim();
    if (q.length < 2) return Future.value();
    final list = [
      q,
      ...searchHistory.where((e) => e.toLowerCase() != q.toLowerCase()),
    ];
    return _prefs.setStringList(
      _searchHistoryKey,
      list.take(AppConstants.maxSearchHistory).toList(),
    );
  }

  Future<void> clearSearchHistory() => _prefs.remove(_searchHistoryKey);
}
