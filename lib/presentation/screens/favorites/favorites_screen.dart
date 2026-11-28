import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../blocs/favorites_cubit.dart';
import '../../widgets/recipe/recipe_card.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<FavoritesCubit, FavoritesState>(
          builder: (context, state) {
            final recipes = state.recipes;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Text('Saved recipes', style: Theme.of(context).textTheme.headlineMedium),
                ),
                if (recipes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: Text(
                      '${recipes.length} saved · swipe left to remove',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                Expanded(
                  child: recipes.isEmpty
                      ? const _EmptyFavorites()
                      : ListView.builder(
                          padding: const EdgeInsets.all(20),
                          itemCount: recipes.length,
                          itemBuilder: (_, i) {
                            final r = recipes[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Dismissible(
                                key: ValueKey(r.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: AppTheme.error.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Icon(Icons.delete_outline_rounded, color: AppTheme.error, size: 28),
                                ),
                                onDismissed: (_) {
                                  final cubit = context.read<FavoritesCubit>()..toggle(r);
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(SnackBar(
                                      content: Text('Removed ${r.title}'),
                                      behavior: SnackBarBehavior.floating,
                                      action: SnackBarAction(
                                        label: 'Undo',
                                        onPressed: () => cubit.toggle(r),
                                      ),
                                    ));
                                },
                                child: RecipeCard(
                                  recipe: r,
                                  onTap: () => context.push('/recipe/${r.id}'),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyFavorites extends StatelessWidget {
  const _EmptyFavorites();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppTheme.brandPrimary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.favorite_outline_rounded, size: 48, color: AppTheme.brandPrimary),
            ),
            const SizedBox(height: 20),
            Text('Nothing saved yet', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Tap the heart on any recipe to keep it here. Saved recipes also '
              'shape the "For you" row on the home screen.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.go('/home'),
              icon: const Icon(Icons.explore_outlined),
              label: const Text('Browse recipes'),
            ),
          ],
        ),
      ),
    );
  }
}
