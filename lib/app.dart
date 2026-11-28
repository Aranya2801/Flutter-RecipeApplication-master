import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/recipe_repository.dart';
import 'presentation/blocs/favorites_cubit.dart';
import 'presentation/blocs/home_bloc.dart';
import 'presentation/blocs/meal_plan_cubit.dart';
import 'presentation/blocs/search_bloc.dart';
import 'presentation/blocs/theme_cubit.dart';

class SaveurApp extends StatefulWidget {
  const SaveurApp({super.key, required this.repository});

  final RecipeRepository repository;

  @override
  State<SaveurApp> createState() => _SaveurAppState();
}

class _SaveurAppState extends State<SaveurApp> {
  // Built once. Creating the router inside build() resets navigation on
  // every theme change.
  late final GoRouter _router = buildRouter(widget.repository.store);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repository;
    return RepositoryProvider.value(
      value: repo,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeCubit(repo.store)),
          BlocProvider(create: (_) => HomeBloc(repo)..add(const HomeStarted())),
          BlocProvider(create: (_) => FavoritesCubit(repo)),
          BlocProvider(create: (_) => MealPlanCubit(repo)),
          BlocProvider(create: (_) => SearchBloc(repo)),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, mode) => MaterialApp.router(
              title: 'Saveur',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: mode,
              routerConfig: _router,
              builder: (context, child) {
                // Respect the system text size, within limits the layout
                // was tested at.
                final mq = MediaQuery.of(context);
                // Some packages (charts, image placeholders) still read the
                // theme through package:flutter/material.dart; the bridge
                // passes ours down to them until they migrate.
                // ignore: deprecated_member_use
                return MaterialUiCompatibilityBridge(
                  child: MediaQuery(
                    data: mq.copyWith(
                      textScaler: mq.textScaler.clamp(
                        minScaleFactor: 0.85,
                        maxScaleFactor: 1.3,
                      ),
                    ),
                    child: child!,
                  ),
                );
              },
            ),
        ),
      ),
    );
  }
}
