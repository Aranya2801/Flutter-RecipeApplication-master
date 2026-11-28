import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_recipe_app/data/datasources/user_store.dart';
import 'package:flutter_recipe_app/data/models/meal_plan.dart';
import 'package:flutter_recipe_app/data/repositories/recipe_repository.dart';
import 'package:flutter_recipe_app/engine/search/search_filters.dart';
import 'package:flutter_recipe_app/presentation/blocs/favorites_cubit.dart';
import 'package:flutter_recipe_app/presentation/blocs/home_bloc.dart';
import 'package:flutter_recipe_app/presentation/blocs/meal_plan_cubit.dart';
import 'package:flutter_recipe_app/presentation/blocs/recipe_detail_cubit.dart';
import 'package:flutter_recipe_app/presentation/blocs/search_bloc.dart';
import 'package:flutter_recipe_app/presentation/blocs/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  late RecipeRepository repo;

  setUp(() async {
    repo = await testRepository();
  });

  group('FavoritesCubit', () {
    blocTest<FavoritesCubit, FavoritesState>(
      'toggle adds then removes, newest first',
      build: () => FavoritesCubit(repo),
      act: (c) async {
        await c.toggle(repo.byId('r001')!);
        await c.toggle(repo.byId('r002')!);
        await c.toggle(repo.byId('r001')!);
      },
      verify: (c) {
        expect(c.state.recipes.map((r) => r.id), ['r002']);
        expect(repo.store.favoriteIds, ['r002']);
      },
    );

    test('favouriting a recipe you just opened works (old Hive crash)', () async {
      await repo.markViewed('r004');
      final cubit = FavoritesCubit(repo);
      await cubit.toggle(repo.byId('r004')!);
      expect(cubit.state.contains('r004'), isTrue);
      expect(repo.recentlyViewed.map((r) => r.id), ['r004']);
      await cubit.close();
    });

    test('survives a restart', () async {
      await FavoritesCubit(repo).toggle(repo.byId('r005')!);
      final again = RecipeRepository(repo.catalog, UserStore(await SharedPreferences.getInstance()));
      expect(FavoritesCubit(again).state.contains('r005'), isTrue);
    });
  });

  group('RecipeDetailCubit', () {
    blocTest<RecipeDetailCubit, RecipeDetailState>(
      'loads, records the view and scales servings',
      build: () => RecipeDetailCubit(repo),
      act: (c) async {
        await c.load('r001');
        c.setServings(8);
      },
      verify: (c) {
        final s = c.state as RecipeDetailLoaded;
        expect(s.servings, 8);
        expect(s.ingredients.first.amount, 800);
        expect(s.similar.map((r) => r.recipe.id), isNot(contains('r001')));
        expect(repo.store.recentIds.first, 'r001');
      },
    );

    blocTest<RecipeDetailCubit, RecipeDetailState>(
      'clamps servings to 1..20',
      build: () => RecipeDetailCubit(repo),
      act: (c) async {
        await c.load('r001');
        c.setServings(0);
      },
      verify: (c) => expect((c.state as RecipeDetailLoaded).servings, 1),
    );

    blocTest<RecipeDetailCubit, RecipeDetailState>(
      'unknown id',
      build: () => RecipeDetailCubit(repo),
      act: (c) => c.load('does-not-exist'),
      expect: () => [const RecipeDetailNotFound('does-not-exist')],
    );
  });

  group('HomeBloc', () {
    test('starts with catalogue sections', () async {
      final bloc = HomeBloc(repo)..add(const HomeStarted());
      final state = await bloc.stream.firstWhere((s) => s.status == HomeStatus.ready);
      expect(state.featured, isNotEmpty);
      expect(state.trending, isNotEmpty);
      expect(state.isPersonalised, isFalse);
      await bloc.close();
    });

    test('updates "For you" when a recipe is saved elsewhere', () async {
      final bloc = HomeBloc(repo)..add(const HomeStarted());
      await bloc.stream.firstWhere((s) => s.status == HomeStatus.ready);
      // Subscribe before the change so the update can't be missed.
      final personalised = bloc.stream.firstWhere((s) => s.isPersonalised);
      await repo.toggleFavorite('r004');
      final next = await personalised;
      expect(next.forYou.map((r) => r.recipe.id), isNot(contains('r004')));
      expect(next.forYou.first.recipe.id, 'r010');
      await bloc.close();
    });
  });

  group('MealPlanCubit', () {
    test('changes are saved', () async {
      final cubit = MealPlanCubit(repo);
      await cubit.assign(0, MealSlot.dinner, repo.byId('r009')!);
      await cubit.setHouseholdSize(3);
      final reloaded = MealPlanCubit(repo);
      expect(reloaded.state.plan.recipeAt(0, MealSlot.dinner), 'r009');
      expect(reloaded.state.plan.householdSize, 3);
      expect(reloaded.state.nutrition.days.first.calories, 780);
    });

    test('auto fill keeps existing meals and fills the rest', () async {
      final cubit = MealPlanCubit(repo);
      await cubit.assign(3, MealSlot.lunch, repo.byId('r003')!);
      await cubit.autoFill();
      final plan = cubit.state.plan;
      expect(plan.recipeAt(3, MealSlot.lunch), 'r003');
      expect(plan.plannedCount, 21);
    });

    test('shopping list follows the plan', () async {
      final cubit = MealPlanCubit(repo);
      await cubit.assign(0, MealSlot.dinner, repo.byId('r001')!);
      final list = repo.shoppingList(cubit.state.plan);
      expect(list.values.expand((e) => e).map((i) => i.name), contains('Arborio rice'));
    });
  });

  group('SearchBloc', () {
    blocTest<SearchBloc, SearchState>(
      'query, then filter, then clear',
      build: () => SearchBloc(repo),
      act: (b) => b
        ..add(const SearchQueryChanged('rice'))
        ..add(const SearchFiltersChanged(SearchFilters(tags: {'vegetarian'})))
        ..add(const SearchQueryChanged('')),
      verify: (b) {
        // Filters stay active after the query is cleared, so results are
        // the vegetarian recipes, not the idle screen.
        expect(b.state.isIdle, isFalse);
        expect(b.state.hits.every((h) => h.recipe.hasTag('vegetarian')), isTrue);
      },
    );

    blocTest<SearchBloc, SearchState>(
      'remembers submitted searches',
      build: () => SearchBloc(repo),
      act: (b) => b
        ..add(const SearchQueryChanged('ramen'))
        ..add(const SearchSubmitted()),
      wait: const Duration(milliseconds: 10),
      verify: (b) => expect(b.state.history, ['ramen']),
    );
  });

  test('ThemeCubit persists the choice', () async {
    final cubit = ThemeCubit(repo.store);
    expect(cubit.state, ThemeMode.system);
    await cubit.setMode(ThemeMode.dark);
    expect(ThemeCubit(repo.store).state, ThemeMode.dark);
  });
}
