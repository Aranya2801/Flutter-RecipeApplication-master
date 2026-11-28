# Saveur

A Flutter recipe app that does a bit more than show recipes. It plans your
week around a calorie goal, turns the plan into a merged shopping list,
recommends dishes based on what you save, and has a search that copes with
typos. All of it runs on the phone: no backend, no account, nothing uploaded.

The catalogue is small for now (10 recipes, bundled as JSON), so it works
fully offline apart from the photos.

## What it does

**Cooking**
- Step-by-step method with chef tips and a countdown timer on timed steps
  (tap again to cancel; it vibrates and shows a message when done)
- Servings from 1 to 20. Quantities rescale from the original amounts and
  are shown the way you'd write them: `1½ tbsp`, `1.25 kg`, `½ lemon`
- Ingredient checklist, nutrition per serving with % daily values
- Share a recipe as plain text with the scaled ingredient list

**Finding recipes**
- Ranked search over titles, ingredients, tags and cuisine (BM25), with
  prefix matching while you type and one-typo tolerance (`risoto`, `croisant`)
- Filters for difficulty, cuisine, diet tags, total time and calories, plus
  sort by relevance, rating, time or calories
- "For you" row on the home screen built from your saved and recently viewed
  recipes, with a short reason ("Like Thai Green Curry")
- "You might also like" on every recipe

**Planning**
- Weekly planner with breakfast, lunch, dinner and snack slots, stored on the
  device
- **Fill my week**: fills the empty slots so each day lands near your calorie
  goal, keeps anything you picked yourself, and avoids repeating dishes
- Shopping list for the whole plan, scaled to your household size, merged
  across recipes (4 cloves + 4 cloves of garlic is one line) and grouped by
  aisle

**Everything else**
- Light, dark or follow the system
- First-run onboarding
- Local-only storage via `shared_preferences`

How the search, recommendations, planner and shopping list work, and where
they fall short, is written up in [docs/DESIGN.md](docs/DESIGN.md).

## Project layout

```
lib/
├── main.dart, app.dart        startup, providers, theme, router
├── core/
│   ├── constants/             limits, daily reference values
│   ├── router/                go_router config (shell + pushed pages)
│   ├── theme/                 Material 3 light and dark themes
│   └── utils/quantity.dart    unit handling and kitchen fractions
├── data/
│   ├── datasources/           bundled JSON catalogue, SharedPreferences store
│   ├── models/                RecipeModel, WeekPlan, ...
│   └── repositories/          RecipeRepository - what the blocs talk to
├── engine/                    plain Dart, no Flutter imports, unit tested
│   ├── text.dart              tokenizer, stemmer, edit distance
│   ├── search/                BM25 index, filters
│   ├── recommend/             TF-IDF + cosine, MMR re-ranking
│   ├── planner/               greedy meal plan generator, plan nutrition
│   └── shopping/              shopping list merge and aisle grouping
└── presentation/
    ├── blocs/                 Home, RecipeDetail, Favorites, MealPlan, Search, Theme
    ├── screens/
    └── widgets/
```

State management is `flutter_bloc`. Each recipe page gets its own
`RecipeDetailCubit`; the home feed listens to the repository for changes to
favourites and history.

## Running it

Requires Flutter 3.47 or newer. Widgets come from the standalone
`material_ui` package, which replaced `package:flutter/material.dart`.

```bash
git clone https://github.com/Aranya2801/Flutter-RecipeApplication-master.git
cd Flutter-RecipeApplication-master

# first time only: generate the android/ and ios/ folders
flutter create . --platforms=android,ios --project-name flutter_recipe_app --org org.aranyaghosh

flutter pub get
flutter run
```

`flutter create .` only adds files that are missing; it won't touch `lib/`,
`test/` or `pubspec.yaml`. Commit the generated platform folders afterwards.

## Tests

```bash
flutter analyze
flutter test
```

The tests run against the real `assets/data/recipes.json`:

| Area | What is checked |
|------|-----------------|
| `test/engine/search_test.dart` | ranking, typo and prefix matching, "egg" vs "eggplant", filters, sorting |
| `test/engine/recommender_test.dart` | unit vectors, symmetry, nearest neighbours, cold start, exclusions |
| `test/engine/planner_test.dart` | slots filled, no repeats in a day, user picks kept, calorie budget, seeding |
| `test/engine/shopping_list_test.dart` | merging, unit conversion, scaling, aisles for every ingredient |
| `test/core/quantity_test.dart` | fractions, metric rounding, singular units |
| `test/data/models_test.dart` | JSON parsing, nutrition sanity, scaling without drift, plan round trip |
| `test/blocs/blocs_test.dart` | each bloc/cubit, persistence across restarts |
| `test/widget_test.dart` | badges, stars, ingredient tile |

CI (GitHub Actions) runs analyze and tests on every push and builds a
release APK on `main`.

## Recipes included

| Recipe | Cuisine | Difficulty | Total time | kcal / serving |
|--------|---------|------------|-----------:|---------------:|
| Truffle Mushroom Risotto | Italian | intermediate | 50 min | 520 |
| Japanese Ramen from Scratch | Japanese | advanced | 9 h | 680 |
| Mediterranean Mezze Platter | Middle Eastern | beginner | 1 h 5 min | 320 |
| Thai Green Curry with Jasmine Rice | Thai | intermediate | 50 min | 580 |
| Soufflé au Chocolat | French | advanced | 40 min | 380 |
| Korean Bibimbap | Korean | intermediate | 1 h 5 min | 510 |
| Classic French Croissants | French | advanced | 2 h 20 min | 340 |
| Acai Smoothie Bowl | Brazilian | beginner | 10 min | 380 |
| Beef Wellington | British | advanced | 2 h | 780 |
| Pad Thai Gai (Chicken) | Thai | intermediate | 35 min | 620 |

To add a recipe, append it to `assets/data/recipes.json` with the same
fields. Cuisine tiles count their recipes automatically and hide when empty.

## Known limitations

- Ten recipes is enough to show the ideas, not enough to judge
  recommendation quality. More data is the next step.
- The planner is greedy and plans one serving per person per meal. With only
  three meals and no light dishes in the dataset, days at 2,000 kcal tend to
  come in under target.
- The shopping list never converts between grams and millilitres (that needs
  a density per ingredient).
- Timers stop if the app is killed; there are no background notifications
  yet.

## License

MIT, see [LICENSE](LICENSE).
