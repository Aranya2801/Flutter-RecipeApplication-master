import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/datasources/user_store.dart';
import '../../data/repositories/recipe_repository.dart';
import '../../presentation/blocs/recipe_detail_cubit.dart';
import '../../presentation/screens/categories/categories_screen.dart';
import '../../presentation/screens/categories/recipe_list_screen.dart';
import '../../presentation/screens/favorites/favorites_screen.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/meal_plan/meal_plan_screen.dart';
import '../../presentation/screens/meal_plan/shopping_list_screen.dart';
import '../../presentation/screens/onboarding/onboarding_screen.dart';
import '../../presentation/screens/profile/profile_screen.dart';
import '../../presentation/screens/recipe_detail/recipe_detail_screen.dart';
import '../../presentation/screens/search/search_screen.dart';
import '../../presentation/screens/shell/main_shell.dart';

GoRouter buildRouter(UserStore store) {
  final rootKey = GlobalKey<NavigatorState>();
  final shellKey = GlobalKey<NavigatorState>();

  Page<void> slideIn(GoRouterState state, Widget child) =>
      CustomTransitionPage<void>(
        key: state.pageKey,
        child: child,
        transitionsBuilder: (context, animation, _, child) => SlideTransition(
          position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/home',
    redirect: (context, state) {
      final onOnboarding = state.matchedLocation == '/onboarding';
      if (!store.onboardingDone && !onOnboarding) return '/onboarding';
      if (store.onboardingDone && onOnboarding) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      ShellRoute(
        navigatorKey: shellKey,
        builder: (_, __, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (_, s) => NoTransitionPage(
              key: s.pageKey,
              child: const HomeScreen(),
            ),
          ),
          GoRoute(
            path: '/search',
            pageBuilder: (_, s) => NoTransitionPage(
              key: s.pageKey,
              child: const SearchScreen(),
            ),
          ),
          GoRoute(
            path: '/favorites',
            pageBuilder: (_, s) => NoTransitionPage(
              key: s.pageKey,
              child: const FavoritesScreen(),
            ),
          ),
          GoRoute(
            path: '/plan',
            pageBuilder: (_, s) => NoTransitionPage(
              key: s.pageKey,
              child: const MealPlanScreen(),
            ),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (_, s) => NoTransitionPage(
              key: s.pageKey,
              child: const ProfileScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: '/recipe/:id',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          return slideIn(
            state,
            BlocProvider(
              create: (ctx) =>
                  RecipeDetailCubit(ctx.read<RecipeRepository>())..load(id),
              child: const RecipeDetailScreen(),
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: '/categories',
        pageBuilder: (_, state) => slideIn(state, const CategoriesScreen()),
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: '/category/:name',
        pageBuilder: (context, state) {
          final name = state.pathParameters['name']!;
          return slideIn(
            state,
            RecipeListScreen(
              title: name,
              recipes: context.read<RecipeRepository>().inCategory(name),
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: '/collection/:kind',
        pageBuilder: (context, state) {
          final repo = context.read<RecipeRepository>();
          final trending = state.pathParameters['kind'] == 'trending';
          return slideIn(
            state,
            RecipeListScreen(
              title: trending ? 'Trending now' : "Chef's picks",
              recipes: trending ? repo.trending : repo.featured,
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootKey,
        path: '/shopping-list',
        pageBuilder: (_, state) => slideIn(state, const ShoppingListScreen()),
      ),
    ],
  );
}
