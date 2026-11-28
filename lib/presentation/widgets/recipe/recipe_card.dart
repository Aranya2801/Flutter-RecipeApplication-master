import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/recipe_model.dart';
import '../../blocs/favorites_cubit.dart';
import '../common/difficulty_badge.dart';
import '../common/recipe_image.dart';

class RecipeCard extends StatelessWidget {
  final RecipeModel recipe;
  final VoidCallback onTap;
  const RecipeCard({
    super.key,
    required this.recipe,
    required this.onTap,
    this.subtitle,
  });

  /// Optional line under the title, e.g. "Because you saved Ramen".
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            // Image
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(20)),
              child: Stack(
                children: [
                  RecipeImage(recipe.imageUrl, width: 120, height: 128),
                  if (recipe.isTrending)
                    Positioned(
                      top: 8, left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.brandPrimary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('🔥', style: TextStyle(fontSize: 11)),
                      ),
                    ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Category & Difficulty
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.brandPrimary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            recipe.cuisine,
                            style: const TextStyle(color: AppTheme.brandPrimary, fontSize: 10, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Spacer(),
                        DifficultyBadge(difficulty: recipe.difficulty, compact: true),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Title
                    Text(
                      recipe.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                            ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    // Stats Row
                    Row(
                      children: [
                        _Stat(icon: Icons.timer_outlined, value: '${recipe.totalTimeMin}m'),
                        const SizedBox(width: 12),
                        _Stat(icon: Icons.local_fire_department_outlined, value: '${recipe.caloriesPerServing}'),
                        const Spacer(),
                        // Favorite
                        BlocSelector<FavoritesCubit, FavoritesState, bool>(
                          selector: (s) => s.contains(recipe.id),
                          builder: (ctx, isFav) => IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                            tooltip: isFav ? 'Remove from saved' : 'Save recipe',
                            onPressed: () => ctx.read<FavoritesCubit>().toggle(recipe),
                            icon: Icon(
                              isFav ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
                              size: 20,
                              color: isFav ? AppTheme.error : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Rating
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 14, color: AppTheme.brandGold),
                        const SizedBox(width: 3),
                        Text(
                          '${recipe.rating.toStringAsFixed(1)} (${_formatCount(recipe.ratingCount)})',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}k';
    return count.toString();
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String value;
  const _Stat({required this.icon, required this.value});
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
      const SizedBox(width: 3),
      Text(value, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11, fontWeight: FontWeight.w600)),
    ]);
  }
}
