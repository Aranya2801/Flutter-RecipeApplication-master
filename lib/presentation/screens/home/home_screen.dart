import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/recipe_model.dart';
import '../../../engine/recommend/recipe_recommender.dart';
import '../../blocs/home_bloc.dart';
import '../../blocs/theme_cubit.dart';
import '../../widgets/common/recipe_image.dart';
import '../../widgets/common/shimmer_loader.dart';
import '../../widgets/recipe/category_chip_card.dart';
import '../../widgets/recipe/featured_recipe_card.dart';
import '../../widgets/recipe/recipe_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _featuredController = PageController(viewportFraction: 0.88);

  @override
  void dispose() {
    _featuredController.dispose();
    super.dispose();
  }

  void _open(RecipeModel r) => context.push('/recipe/${r.id}');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, state) {
          return CustomScrollView(
            slivers: [
              _appBar(context),
              switch (state.status) {
                HomeStatus.loading =>
                  const SliverFillRemaining(child: HomeShimmer()),
                HomeStatus.failure => SliverFillRemaining(
                    child: _ErrorView(message: state.error ?? 'Unknown error'),
                  ),
                HomeStatus.ready => SliverList.list(
                    children: [
                      _greeting(context, state),
                      _categories(context, state.categories),
                      if (state.forYou.isNotEmpty) _forYou(context, state),
                      _featured(context, state.featured),
                      _trending(context, state.trending),
                      if (state.recent.isNotEmpty) _recent(context, state.recent),
                      const SizedBox(height: 32),
                    ],
                  ),
              },
            ],
          );
        },
      ),
    );
  }

  Widget _appBar(BuildContext context) {
    return SliverAppBar(
      floating: true,
      snap: true,
      titleSpacing: 20,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: AppTheme.brandGradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.restaurant_menu_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Text(
            'Saveur',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandPrimary,
                ),
          ),
        ],
      ),
      actions: [
        BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (ctx, mode) {
            final dark = mode == ThemeMode.dark ||
                (mode == ThemeMode.system &&
                    MediaQuery.platformBrightnessOf(ctx) == Brightness.dark);
            return IconButton(
              tooltip: dark ? 'Light mode' : 'Dark mode',
              icon: Icon(dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
              onPressed: () => ctx
                  .read<ThemeCubit>()
                  .setMode(dark ? ThemeMode.light : ThemeMode.dark),
            );
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _greeting(BuildContext context, HomeState state) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.55);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_greetingText(), style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
          const SizedBox(height: 4),
          Text(
            'What shall we cook\ntoday?',
            style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700, height: 1.15),
          ),
          const SizedBox(height: 20),
          Material(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.go('/search'),
              child: Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, color: muted),
                    const SizedBox(width: 12),
                    Text('Search recipes or ingredients',
                        style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0);
  }

  Widget _categories(BuildContext context, List<CategoryModel> categories) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: 'Cuisines', onSeeAll: () => context.push('/categories')),
        SizedBox(
          height: 108,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: categories.length,
            itemBuilder: (_, i) => CategoryChipCard(
              category: categories[i],
              onTap: () => context.push('/category/${Uri.encodeComponent(categories[i].name)}'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _forYou(BuildContext context, HomeState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: state.isPersonalised ? 'For you' : 'Highly rated',
          subtitle: state.isPersonalised
              ? 'Based on what you save and open'
              : 'Save a few recipes and this becomes personal',
        ),
        SizedBox(
          height: 196,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: state.forYou.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _ForYouTile(
              rec: state.forYou[i],
              onTap: () => _open(state.forYou[i].recipe),
            ),
          ),
        ),
      ],
    );
  }

  Widget _featured(BuildContext context, List<RecipeModel> recipes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: "Chef's picks", onSeeAll: () => context.push('/collection/featured')),
        SizedBox(
          height: 280,
          child: PageView.builder(
            padEnds: false,
            controller: _featuredController,
            itemCount: recipes.length,
            itemBuilder: (_, i) => Padding(
              padding: EdgeInsets.only(left: i == 0 ? 20 : 6, right: 6),
              child: FeaturedRecipeCard(recipe: recipes[i], onTap: () => _open(recipes[i])),
            ),
          ),
        ),
      ],
    );
  }

  Widget _trending(BuildContext context, List<RecipeModel> recipes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: 'Trending now', onSeeAll: () => context.push('/collection/trending')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              for (final r in recipes.take(4))
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: RecipeCard(recipe: r, onTap: () => _open(r)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _recent(BuildContext context, List<RecipeModel> recipes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(title: 'Recently viewed'),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: recipes.length.clamp(0, 8),
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _SmallRecipeTile(
              recipe: recipes[i],
              onTap: () => _open(recipes[i]),
            ),
          ),
        ),
      ],
    );
  }

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle, this.onSeeAll});

  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                if (subtitle != null)
                  Text(subtitle!, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (onSeeAll != null)
            TextButton(onPressed: onSeeAll, child: const Text('See all')),
        ],
      ),
    );
  }
}

class _ForYouTile extends StatelessWidget {
  const _ForYouTile({required this.rec, required this.onTap});

  final Recommendation rec;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final because = rec.because;
    return SizedBox(
      width: 150,
      child: _SmallRecipeTile(
        recipe: rec.recipe,
        onTap: onTap,
        caption: because == null ? null : 'Like ${because.title}',
        width: 150,
      ),
    );
  }
}

class _SmallRecipeTile extends StatelessWidget {
  const _SmallRecipeTile({
    required this.recipe,
    required this.onTap,
    this.caption,
    this.width = 130,
  });

  final RecipeModel recipe;
  final VoidCallback onTap;
  final String? caption;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RecipeImage(recipe.imageUrl, height: 104, width: width),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(recipe.title,
                        style: theme.textTheme.labelMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text(
                      caption ?? '${recipe.totalTimeMin} min',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.brandPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 56, color: AppTheme.error),
            const SizedBox(height: 16),
            Text("Couldn't load recipes", style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(message, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => context.read<HomeBloc>().add(const HomeStarted()),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
