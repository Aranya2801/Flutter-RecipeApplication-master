class AppConstants {
  AppConstants._();

  static const String appName = 'Saveur';
  static const String appVersion = '2.1.0';

  static const String recipesDataPath = 'assets/data/recipes.json';

  static const int maxRecentlyViewed = 20;
  static const int maxSearchHistory = 8;
  static const int maxServings = 20;

  static const Duration searchDebounce = Duration(milliseconds: 250);

  static const List<String> difficulties = ['beginner', 'intermediate', 'advanced'];

  // Only tags that actually appear in the dataset.
  static const List<String> dietaryFilters = [
    'vegetarian',
    'vegan',
    'gluten-free',
    'healthy',
    'quick',
  ];

  // Reference daily values used on the nutrition tab (FDA 2,000 kcal label).
  static const int dailyCaloriesDefault = 2000;
  static const double dailyProteinG = 50;
  static const double dailyCarbsG = 275;
  static const double dailyFatG = 78;
  static const double dailyFiberG = 28;
  static const int dailySodiumMg = 2300;
  static const int dailyCholesterolMg = 300;
}
