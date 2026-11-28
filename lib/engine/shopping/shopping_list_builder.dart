import '../../core/utils/quantity.dart';
import '../../data/models/recipe_model.dart';
import '../text.dart';

enum Aisle {
  produce('Fruit & veg'),
  meat('Meat & fish'),
  dairy('Dairy, eggs & chilled'),
  bakery('Bakery'),
  frozen('Frozen'),
  pantry('Pantry'),
  spices('Salt & spices'),
  other('Other');

  const Aisle(this.label);
  final String label;
}

class ShoppingItem {
  ShoppingItem({required this.key, required this.name, required this.aisle});

  final String key;
  final String name;
  final Aisle aisle;
  final Set<String> recipeTitles = {};

  UnitKind? _kind;
  String _countUnit = '';
  double _base = 0;
  bool _onlySpoons = true;
  bool _toTaste = false;

  void _add(Ingredient ing, double factor, String recipeTitle) {
    recipeTitles.add(recipeTitle);
    final kind = unitKind(ing.unit);
    if (kind == UnitKind.toTaste) {
      _toTaste = true;
      return;
    }
    _kind ??= kind;
    if (kind == UnitKind.count) _countUnit = ing.unit;
    if (kind == UnitKind.volume) _onlySpoons = false;
    _base += toBase(ing.amount * factor, ing.unit);
  }

  String get quantity {
    if (_kind == null) return _toTaste ? 'to taste' : '';
    final q = switch (_kind!) {
      UnitKind.mass => formatGrams(_base),
      UnitKind.volume || UnitKind.spoon =>
        _onlySpoons ? formatSpoonVolume(_base) : formatMillilitres(_base),
      UnitKind.count => formatQuantity(_base, _countUnit),
      UnitKind.toTaste => 'to taste',
    };
    return q;
  }
}

/// Merges the ingredients of a set of planned meals into one list.
///
/// Lines are merged when they describe the same thing in the same kind of
/// unit: "Garlic cloves, 4 cloves" and "Garlic, 4 cloves" become 8 cloves,
/// and 200 ml + 1 tbsp of milk becomes 215 ml. Grams and millilitres are
/// never mixed because that would need a density table per ingredient.
class ShoppingListBuilder {
  final Map<String, ShoppingItem> _items = {};

  /// Adds one planned meal cooked for [people].
  void addRecipe(RecipeModel recipe, {required int people}) {
    final factor = people / recipe.servings;
    for (final ing in recipe.ingredients) {
      final kind = unitKind(ing.unit);
      final name = canonicalName(ing.name, ing.unit);
      if (name.isEmpty) continue;
      final dim = switch (kind) {
        UnitKind.mass => 'mass',
        UnitKind.volume || UnitKind.spoon => 'volume',
        UnitKind.count => 'count:${stem(ing.unit.toLowerCase())}',
        UnitKind.toTaste => 'taste',
      };
      // "to taste" lines join whatever else exists for the same name.
      final key = kind == UnitKind.toTaste
          ? (_items.keys.firstWhere(
              (k) => k.startsWith('$name|'),
              orElse: () => '$name|$dim',
            ))
          : '$name|$dim';
      final item = _items.putIfAbsent(
        key,
        () => ShoppingItem(
          key: key,
          name: displayName(ing.name),
          aisle: aisleFor(ing.name),
        ),
      );
      item._add(ing, factor, recipe.title);
    }
  }

  /// Items grouped by aisle, aisles in store order, items alphabetical.
  Map<Aisle, List<ShoppingItem>> build() {
    final grouped = <Aisle, List<ShoppingItem>>{};
    for (final a in Aisle.values) {
      final list = _items.values.where((i) => i.aisle == a).toList()
        ..sort((x, y) => x.name.toLowerCase().compareTo(y.name.toLowerCase()));
      if (list.isNotEmpty) grouped[a] = list;
    }
    return grouped;
  }

  int get length => _items.length;

  // Words dropped when deciding whether two lines are the same ingredient.
  static const _descriptors = {
    'cold', 'frozen', 'dry', 'dried', 'unsalted', 'fine', 'strong', 'sea',
    'toasted', 'crushed', 'firm', 'plain', 'center', 'dark',
  };

  static String canonicalName(String name, String unit) {
    final withoutNotes = name.replaceAll(RegExp(r'\(.*?\)'), ' ');
    final unitStem = stem(unit.toLowerCase().trim());
    final words = tokenize(withoutNotes)
        .where((w) => !_descriptors.contains(w) && w != unitStem)
        .toList();
    if (words.isNotEmpty) return words.join(' ');
    // "Large eggs, 6 eggs" or "Lemons, 4 lemons": the unit is the item.
    if (unitStem.isNotEmpty && unitKind(unit) == UnitKind.count) {
      return unitStem;
    }
    return tokenize(withoutNotes, dropStopWords: false).join(' ');
  }

  static String displayName(String name) {
    final s = name.replaceAll(RegExp(r'\s*\(.*?\)'), '').trim();
    return s.isEmpty ? name : s;
  }

  // Checked top to bottom; first hit wins. Pantry is checked before dairy so
  // "coconut cream" and "cream of tartar" don't end up next to the milk.
  static const _aisleWords = <Aisle, Set<String>>{
    Aisle.frozen: {'frozen', 'acai'},
    Aisle.spices: {'salt', 'pepper', 'cumin', 'paprika'},
    Aisle.pantry: {
      'rice', 'stock', 'wine', 'oil', 'noodle', 'soy', 'mirin', 'sake',
      'nori', 'bamboo', 'sesame', 'chickpea', 'tahini', 'bulgur', 'curry',
      'coconut', 'sauce', 'sugar', 'chocolate', 'flour', 'cocoa', 'tartar',
      'vanilla', 'gochujang', 'yeast', 'granola', 'honey', 'agave', 'hemp',
      'mustard', 'tamarind', 'peanut', 'paste',
    },
    Aisle.meat: {
      'pork', 'beef', 'chicken', 'ham', 'shrimp', 'trotter', 'sirloin',
      'tenderloin', 'fish', 'salmon', 'prawn',
    },
    Aisle.dairy: {
      'butter', 'milk', 'cream', 'cheese', 'parmigiano', 'egg', 'yolk',
      'yogurt', 'tofu',
    },
    Aisle.bakery: {'pita', 'bread', 'pastry'},
    Aisle.produce: {
      'mushroom', 'shallot', 'garlic', 'thyme', 'onion', 'ginger',
      'eggplant', 'parsley', 'lemon', 'tomato', 'cucumber', 'basil', 'lime',
      'lemongrass', 'spinach', 'sprout', 'carrot', 'zucchini', 'banana',
      'mango', 'kiwi', 'blueberry', 'chive', 'leave', 'herb',
    },
  };

  static Aisle aisleFor(String ingredientName) {
    final words = foldAccents(ingredientName.toLowerCase())
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.isNotEmpty)
        .map(stem)
        .toSet();
    for (final entry in _aisleWords.entries) {
      if (words.any(entry.value.contains)) return entry.key;
    }
    return Aisle.other;
  }
}
