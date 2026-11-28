# Changelog

## 2.1.0

### Fixed
- Project didn't build: folders had been uploaded as `lib /`, `assets /`
  etc. (with a trailing space) and every file was also duplicated in the repo
  root. Restructured into a normal Flutter layout.
- `pubspec.yaml` listed asset folders and font files that don't exist, plus
  about 25 unused packages (Firebase, Hive, Dio, Retrofit, Rive, TTS, ...).
- `LocalRecipeDataSource` declared `_rawData` twice, so it didn't compile.
- `RecipeError` had a `const` constructor on a non-const base class.
- `main_shell.dart` imported the theme with the wrong relative path.
- Saving a recipe you had just opened crashed: the same `HiveObject` was put
  into two Hive boxes. Favourites, history and the plan now store ids only.
- Opening a recipe replaced the home feed, and the "refresh home" at the end
  of loading replaced the recipe again, since both used one `RecipeBloc`.
  Each recipe page now has its own cubit.
- Serving scaler compounded rounding on every tap; it now always scales from
  the original amounts.
- Meal plan was kept in memory only and lost on restart.
- Search filters for time, calories and tags were shown but never applied.
- Recipe tabs were inside a fixed 600 px box, cutting off long methods.
- Cuisine counts were hard-coded (Italian said 48, there is 1); now counted.
- Theme was loaded after the first frame, so dark mode flashed light.
- Profile showed made-up numbers ("7 day streak") and switches that did
  nothing.
- Onboarding screen existed but was never shown.
- CI pinned Flutter 3.19 although the code used 3.27 APIs, and the release
  job re-tagged v2.0.0 on every push.

### Added
- Ranked search (BM25) with prefix and typo matching
- Content-based recommendations: "For you" and "You might also like"
- "Fill my week" meal planner with a calorie goal
- Shopping list merged across the week, grouped by aisle
- Kitchen-friendly quantity formatting
- Household size, calorie goal setting, search history
- Tests for the engine, models and blocs, and a design write-up in
  `docs/DESIGN.md`
