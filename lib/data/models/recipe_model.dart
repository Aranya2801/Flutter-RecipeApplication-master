import 'package:equatable/equatable.dart';

/// A recipe as it is stored in `assets/data/recipes.json`.
///
/// Instances are immutable. Scaling for a different number of servings
/// returns new [Ingredient] objects instead of mutating the recipe, so the
/// original quantities are never lost (the old copyWith compounded rounding
/// errors every time the user tapped +/-).
class RecipeModel extends Equatable {
  const RecipeModel({
    required this.id,
    required this.title,
    required this.category,
    required this.cuisine,
    required this.tags,
    required this.difficulty,
    required this.prepTimeMin,
    required this.cookTimeMin,
    required this.servings,
    required this.caloriesPerServing,
    required this.rating,
    required this.ratingCount,
    required this.isFeatured,
    required this.isTrending,
    required this.description,
    required this.imageUrl,
    required this.author,
    required this.nutrition,
    required this.ingredients,
    required this.steps,
    this.winePairing,
    this.storage,
  });

  final String id;
  final String title;
  final String category;
  final String cuisine;
  final List<String> tags;
  final String difficulty;
  final int prepTimeMin;
  final int cookTimeMin;
  final int servings;
  final int caloriesPerServing;
  final double rating;
  final int ratingCount;
  final bool isFeatured;
  final bool isTrending;
  final String description;
  final String imageUrl;
  final String author;
  final NutritionInfo nutrition;
  final List<Ingredient> ingredients;
  final List<RecipeStep> steps;
  final String? winePairing;
  final String? storage;

  int get totalTimeMin => prepTimeMin + cookTimeMin;

  bool hasTag(String tag) => tags.contains(tag);

  /// Ingredients scaled to [targetServings]. Nutrition stays per serving,
  /// so it does not change with this.
  List<Ingredient> ingredientsFor(int targetServings) {
    if (targetServings == servings) return ingredients;
    final factor = targetServings / servings;
    return [for (final i in ingredients) i.scaled(factor)];
  }

  factory RecipeModel.fromJson(Map<String, dynamic> json) {
    String? optionalText(String key) {
      final value = json[key] as String?;
      return (value == null || value.trim().isEmpty) ? null : value;
    }

    return RecipeModel(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      cuisine: json['cuisine'] as String,
      tags: List<String>.from(json['tags'] as List),
      difficulty: json['difficulty'] as String,
      prepTimeMin: (json['prep_time_min'] as num).toInt(),
      cookTimeMin: (json['cook_time_min'] as num).toInt(),
      servings: (json['servings'] as num).toInt(),
      caloriesPerServing: (json['calories_per_serving'] as num).toInt(),
      rating: (json['rating'] as num).toDouble(),
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
      isFeatured: json['is_featured'] as bool? ?? false,
      isTrending: json['is_trending'] as bool? ?? false,
      description: json['description'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      author: json['author'] as String? ?? '',
      nutrition: NutritionInfo.fromJson(
        Map<String, dynamic>.from(json['nutrition'] as Map),
      ),
      ingredients: [
        for (final e in json['ingredients'] as List)
          Ingredient.fromJson(Map<String, dynamic>.from(e as Map)),
      ],
      steps: [
        for (final e in json['steps'] as List)
          RecipeStep.fromJson(Map<String, dynamic>.from(e as Map)),
      ],
      winePairing: optionalText('wine_pairing'),
      storage: optionalText('storage'),
    );
  }

  // Recipes come from a static catalogue, so the id is enough for equality.
  @override
  List<Object?> get props => [id];
}

class NutritionInfo extends Equatable {
  const NutritionInfo({
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fiberG,
    required this.sugarG,
    required this.sodiumMg,
    required this.cholesterolMg,
  });

  const NutritionInfo.zero()
      : calories = 0,
        proteinG = 0,
        carbsG = 0,
        fatG = 0,
        fiberG = 0,
        sugarG = 0,
        sodiumMg = 0,
        cholesterolMg = 0;

  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final double sugarG;
  final int sodiumMg;
  final int cholesterolMg;

  factory NutritionInfo.fromJson(Map<String, dynamic> map) {
    double d(String k) => (map[k] as num?)?.toDouble() ?? 0;
    int i(String k) => (map[k] as num?)?.round() ?? 0;
    return NutritionInfo(
      calories: i('calories'),
      proteinG: d('protein_g'),
      carbsG: d('carbs_g'),
      fatG: d('fat_g'),
      fiberG: d('fiber_g'),
      sugarG: d('sugar_g'),
      sodiumMg: i('sodium_mg'),
      cholesterolMg: i('cholesterol_mg'),
    );
  }

  NutritionInfo operator +(NutritionInfo o) => NutritionInfo(
        calories: calories + o.calories,
        proteinG: proteinG + o.proteinG,
        carbsG: carbsG + o.carbsG,
        fatG: fatG + o.fatG,
        fiberG: fiberG + o.fiberG,
        sugarG: sugarG + o.sugarG,
        sodiumMg: sodiumMg + o.sodiumMg,
        cholesterolMg: cholesterolMg + o.cholesterolMg,
      );

  /// Energy split using the Atwater factors (4/4/9 kcal per gram).
  /// Returns fractions that sum to 1, or all zeros if there is no data.
  ({double protein, double carbs, double fat}) get macroSplit {
    final p = proteinG * 4, c = carbsG * 4, f = fatG * 9;
    final total = p + c + f;
    if (total <= 0) return (protein: 0.0, carbs: 0.0, fat: 0.0);
    return (protein: p / total, carbs: c / total, fat: f / total);
  }

  @override
  List<Object?> get props =>
      [calories, proteinG, carbsG, fatG, fiberG, sugarG, sodiumMg, cholesterolMg];
}

class Ingredient extends Equatable {
  const Ingredient({
    required this.id,
    required this.name,
    required this.amount,
    required this.unit,
    this.notes,
  });

  final String id;
  final String name;
  final double amount;
  final String unit;
  final String? notes;

  /// "to taste" style entries have no meaningful quantity.
  bool get isToTaste => unit.toLowerCase().contains('taste');

  Ingredient scaled(double factor) => isToTaste
      ? this
      : Ingredient(
          id: id,
          name: name,
          amount: amount * factor,
          unit: unit,
          notes: notes,
        );

  factory Ingredient.fromJson(Map<String, dynamic> map) => Ingredient(
        id: map['id'] as String? ?? '',
        name: map['name'] as String,
        amount: (map['amount'] as num).toDouble(),
        unit: map['unit'] as String? ?? '',
        notes: map['notes'] as String?,
      );

  @override
  List<Object?> get props => [id, name, amount, unit, notes];
}

class RecipeStep extends Equatable {
  const RecipeStep({
    required this.stepNumber,
    required this.title,
    required this.description,
    this.timerSeconds,
    this.tip,
  });

  final int stepNumber;
  final String title;
  final String description;
  final int? timerSeconds;
  final String? tip;

  bool get hasTimer => (timerSeconds ?? 0) > 0;

  String get formattedTimer {
    final t = timerSeconds ?? 0;
    final m = t ~/ 60, s = t % 60;
    if (m == 0) return '${s}s';
    if (s == 0) return '${m}m';
    return '${m}m ${s}s';
  }

  factory RecipeStep.fromJson(Map<String, dynamic> map) => RecipeStep(
        stepNumber: (map['step_number'] as num).toInt(),
        title: map['title'] as String,
        description: map['description'] as String,
        timerSeconds: (map['timer_seconds'] as num?)?.toInt(),
        tip: map['tip'] as String?,
      );

  @override
  List<Object?> get props => [stepNumber, title, description, timerSeconds, tip];
}

/// A cuisine tile on the home screen. [recipeCount] is computed from the
/// catalogue when it is loaded; the number in the JSON was never accurate.
class CategoryModel extends Equatable {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorHex,
    required this.imageUrl,
    this.recipeCount = 0,
  });

  final String id;
  final String name;
  final String icon;
  final String colorHex;
  final String imageUrl;
  final int recipeCount;

  int get colorValue =>
      int.tryParse(colorHex.replaceFirst('#', 'FF'), radix: 16) ?? 0xFFE8401C;

  CategoryModel withCount(int count) => CategoryModel(
        id: id,
        name: name,
        icon: icon,
        colorHex: colorHex,
        imageUrl: imageUrl,
        recipeCount: count,
      );

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
        id: json['id'] as String,
        name: json['name'] as String,
        icon: json['icon'] as String? ?? '',
        colorHex: json['color'] as String? ?? '#E8401C',
        imageUrl: json['image_url'] as String? ?? '',
      );

  @override
  List<Object?> get props => [id, name, recipeCount];
}
