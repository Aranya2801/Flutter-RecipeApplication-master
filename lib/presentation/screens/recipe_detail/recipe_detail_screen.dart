import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/quantity.dart';
import '../../../data/models/recipe_model.dart';
import '../../blocs/favorites_cubit.dart';
import '../../blocs/recipe_detail_cubit.dart';
import '../../widgets/common/difficulty_badge.dart';
import '../../widgets/common/recipe_image.dart';
import '../../widgets/common/star_rating.dart';
import '../../widgets/recipe/ingredient_tile.dart';
import '../../widgets/recipe/nutrition_chart.dart';
import '../../widgets/recipe/recipe_card.dart';
import '../../widgets/recipe/step_tile.dart';

class RecipeDetailScreen extends StatelessWidget {
  const RecipeDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RecipeDetailCubit, RecipeDetailState>(
      builder: (context, state) => switch (state) {
        RecipeDetailLoading() =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
        RecipeDetailNotFound() => Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('This recipe is no longer available.')),
          ),
        final RecipeDetailLoaded loaded => _DetailView(state: loaded),
      },
    );
  }
}

class _DetailView extends StatefulWidget {
  const _DetailView({required this.state});

  final RecipeDetailLoaded state;

  @override
  State<_DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends State<_DetailView> with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  int _activeStep = 0;

  // step index -> seconds left
  final Map<int, int> _remaining = {};
  final Map<int, Timer> _timers = {};

  RecipeModel get recipe => widget.state.recipe;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _tabs.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (!_tabs.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    _tabs.dispose();
    super.dispose();
  }

  void _toggleTimer(int step, int seconds) {
    // Tapping a running timer cancels it.
    if (_timers[step]?.isActive ?? false) {
      _timers.remove(step)?.cancel();
      setState(() => _remaining.remove(step));
      return;
    }
    setState(() => _remaining[step] = seconds);
    _timers[step] = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final left = (_remaining[step] ?? 0) - 1;
      if (left <= 0) {
        t.cancel();
        _timers.remove(step);
        setState(() => _remaining.remove(step));
        _timerFinished(step);
      } else {
        setState(() => _remaining[step] = left);
      }
    });
  }

  void _timerFinished(int step) {
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Step ${step + 1} timer is done'),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
      ),
    );
  }

  String _shareText() {
    final buf = StringBuffer()
      ..writeln(recipe.title)
      ..writeln('${recipe.totalTimeMin} min · serves ${widget.state.servings}')
      ..writeln()
      ..writeln('Ingredients:');
    for (final i in widget.state.ingredients) {
      buf.writeln('- ${formatQuantity(i.amount, i.unit)} ${i.name}');
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _hero(context),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _quickInfo(context),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                  child: Text(recipe.description, style: Theme.of(context).textTheme.bodyMedium),
                ),
                _servingsScaler(context, state.servings),
                _tabBar(context),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverList.list(children: _tabContent(context)),
          ),
          if (state.similar.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              sliver: SliverList.list(
                children: [
                  Text('You might also like',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  for (final rec in state.similar)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: RecipeCard(
                        recipe: rec.recipe,
                        onTap: () => context.pushReplacement('/recipe/${rec.recipe.id}'),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _tabContent(BuildContext context) {
    switch (_tabs.index) {
      case 0:
        return [
          if (recipe.storage != null) ...[
            _InfoNote(icon: Icons.kitchen_outlined, text: recipe.storage!),
            const SizedBox(height: 12),
          ],
          for (final ing in widget.state.ingredients)
            IngredientTile(key: ValueKey(ing.id.isEmpty ? ing.name : ing.id), ingredient: ing),
        ];
      case 1:
        return [
          for (var i = 0; i < recipe.steps.length; i++)
            StepTile(
              step: recipe.steps[i],
              index: i,
              isActive: i == _activeStep,
              timerRemaining: _remaining[i],
              onTap: () => setState(() => _activeStep = i),
              onStartTimer: recipe.steps[i].hasTimer
                  ? () => _toggleTimer(i, recipe.steps[i].timerSeconds!)
                  : null,
            ),
          if (recipe.winePairing != null)
            _InfoNote(icon: Icons.wine_bar_outlined, text: 'Pairs with: ${recipe.winePairing!}'),
        ];
      default:
        return [NutritionChart(nutrition: recipe.nutrition)];
    }
  }

  Widget _hero(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 320,
      pinned: true,
      stretch: true,
      backgroundColor: AppTheme.darkBackground,
      foregroundColor: Colors.white,
      leading: _CircleButton(
        icon: Icons.arrow_back_rounded,
        tooltip: 'Back',
        onTap: () => context.pop(),
      ),
      actions: [
        BlocSelector<FavoritesCubit, FavoritesState, bool>(
          selector: (s) => s.contains(recipe.id),
          builder: (ctx, isFav) => _CircleButton(
            icon: isFav ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
            color: isFav ? AppTheme.error : Colors.white,
            tooltip: isFav ? 'Remove from saved' : 'Save recipe',
            onTap: () => ctx.read<FavoritesCubit>().toggle(recipe),
          ),
        ),
        _CircleButton(
          icon: Icons.share_rounded,
          tooltip: 'Share',
          onTap: () => Share.share(_shareText(), subject: recipe.title),
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground],
        background: Stack(
          fit: StackFit.expand,
          children: [
            RecipeImage(recipe.imageUrl, iconSize: 80),
            const DecoratedBox(decoration: BoxDecoration(gradient: AppTheme.heroGradient)),
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      DifficultyBadge(difficulty: recipe.difficulty),
                      const SizedBox(width: 8),
                      _Pill(recipe.cuisine),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    recipe.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                      shadows: [Shadow(blurRadius: 10, color: Colors.black54)],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      StarRating(rating: recipe.rating, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        '${recipe.rating.toStringAsFixed(1)} (${recipe.ratingCount})',
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          recipe.author,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickInfo(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Row(
        children: [
          _InfoItem(icon: Icons.timer_outlined, label: 'Prep', value: '${recipe.prepTimeMin}m'),
          const _VDivider(),
          _InfoItem(icon: Icons.local_fire_department_outlined, label: 'Cook', value: '${recipe.cookTimeMin}m'),
          const _VDivider(),
          _InfoItem(icon: Icons.restaurant_outlined, label: 'Steps', value: '${recipe.steps.length}'),
          const _VDivider(),
          _InfoItem(icon: Icons.bolt_outlined, label: 'kcal/serv', value: '${recipe.caloriesPerServing}'),
        ],
      ),
    );
  }

  Widget _servingsScaler(BuildContext context, int servings) {
    final cubit = context.read<RecipeDetailCubit>();
    final scaled = servings != recipe.servings;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.brandPrimary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.brandPrimary.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            const Icon(Icons.people_rounded, color: AppTheme.brandPrimary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Servings',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppTheme.brandPrimary,
                            fontWeight: FontWeight.w600,
                          )),
                  if (scaled)
                    GestureDetector(
                      onTap: () => cubit.setServings(recipe.servings),
                      child: Text('Original: ${recipe.servings} · reset',
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                ],
              ),
            ),
            IconButton.filled(
              tooltip: 'Fewer servings',
              onPressed: servings > 1 ? () => cubit.setServings(servings - 1) : null,
              icon: const Icon(Icons.remove_rounded),
            ),
            SizedBox(
              width: 40,
              child: Text(
                '$servings',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppTheme.brandPrimary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
            IconButton.filled(
              tooltip: 'More servings',
              onPressed: servings < AppConstants.maxServings
                  ? () => cubit.setServings(servings + 1)
                  : null,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabBar(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: TabBar(
          controller: _tabs,
          indicator: BoxDecoration(
            color: AppTheme.brandPrimary,
            borderRadius: BorderRadius.circular(12),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: Colors.white,
          unselectedLabelColor: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          tabs: const [
            Tab(text: 'Ingredients'),
            Tab(text: 'Method'),
            Tab(text: 'Nutrition'),
          ],
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.color = Colors.white,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Material(
        color: Colors.black.withValues(alpha: 0.4),
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: tooltip,
          icon: Icon(icon, color: color),
          onPressed: onTap,
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text,
          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppTheme.brandPrimary, size: 22),
          const SizedBox(height: 6),
          Text(value, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
        ],
      ),
    );
  }
}

class _VDivider extends StatelessWidget {
  const _VDivider();

  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 36,
        color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5),
      );
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.info.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.info, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppTheme.info, fontSize: 13))),
        ],
      ),
    );
  }
}
