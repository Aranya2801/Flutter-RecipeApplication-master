import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/recipe_repository.dart';
import '../../../engine/search/search_filters.dart';
import '../../blocs/search_bloc.dart';
import '../../widgets/common/filter_bottom_sheet.dart';
import '../../widgets/recipe/recipe_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _controller;
  final _focus = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    // Keep what was typed when coming back to the tab.
    _controller = TextEditingController(text: context.read<SearchBloc>().state.query);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    setState(() {}); // clear button visibility
    _debounce?.cancel();
    _debounce = Timer(AppConstants.searchDebounce, () {
      if (mounted) context.read<SearchBloc>().add(SearchQueryChanged(text));
    });
  }

  void _setQuery(String text) {
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
    _debounce?.cancel();
    context.read<SearchBloc>()
      ..add(SearchQueryChanged(text))
      ..add(const SearchSubmitted());
    setState(() {});
  }

  Future<void> _openFilters(SearchFilters current) async {
    final cuisines = context
        .read<RecipeRepository>()
        .categories
        .map((c) => c.name)
        .toList();
    final result = await FilterBottomSheet.show(context, initial: current, cuisines: cuisines);
    if (result != null && mounted) {
      context.read<SearchBloc>().add(SearchFiltersChanged(result));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<SearchBloc, SearchState>(
          builder: (context, state) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          focusNode: _focus,
                          onChanged: _onChanged,
                          onSubmitted: (_) =>
                              context.read<SearchBloc>().add(const SearchSubmitted()),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Recipe, ingredient or cuisine',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _controller.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear',
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () => _setQuery(''),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Badge(
                        isLabelVisible: state.filters.activeCount > 0,
                        label: Text('${state.filters.activeCount}'),
                        backgroundColor: AppTheme.brandPrimary,
                        child: IconButton.outlined(
                          tooltip: 'Filters',
                          iconSize: 24,
                          padding: const EdgeInsets.all(14),
                          onPressed: () => _openFilters(state.filters),
                          icon: const Icon(Icons.tune_rounded, color: AppTheme.brandPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!state.filters.isEmpty) _ActiveFilters(filters: state.filters),
                Expanded(
                  child: state.isIdle
                      ? _Suggestions(
                          history: state.history,
                          onPick: _setQuery,
                        )
                      : _Results(state: state),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({required this.filters});

  final SearchFilters filters;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SearchBloc>();
    void apply(SearchFilters f) => bloc.add(SearchFiltersChanged(f));

    final chips = <Widget>[
      if (filters.difficulty != null)
        InputChip(
          label: Text(filters.difficulty!),
          onDeleted: () => apply(filters.copyWith(clearDifficulty: true)),
        ),
      if (filters.category != null)
        InputChip(
          label: Text(filters.category!),
          onDeleted: () => apply(filters.copyWith(clearCategory: true)),
        ),
      if (filters.maxTotalMinutes != null)
        InputChip(
          label: Text('≤ ${filters.maxTotalMinutes} min'),
          onDeleted: () => apply(filters.copyWith(clearMaxTotalMinutes: true)),
        ),
      if (filters.maxCalories != null)
        InputChip(
          label: Text('≤ ${filters.maxCalories} kcal'),
          onDeleted: () => apply(filters.copyWith(clearMaxCalories: true)),
        ),
      for (final t in filters.tags)
        InputChip(
          label: Text(t),
          onDeleted: () => apply(filters.copyWith(tags: {...filters.tags}..remove(t))),
        ),
    ];

    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => chips[i],
      ),
    );
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.history, required this.onPick});

  final List<String> history;
  final ValueChanged<String> onPick;

  // Each of these returns something with the bundled recipes.
  static const _popular = ['Risotto', 'Ramen', 'Curry', 'Chicken', 'Chocolate', 'Noodles', 'Vegan', 'Quick'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (history.isNotEmpty) ...[
          Row(
            children: [
              Expanded(child: Text('Recent searches', style: theme.textTheme.titleMedium)),
              TextButton(
                onPressed: () => context.read<SearchBloc>().add(const SearchHistoryCleared()),
                child: const Text('Clear'),
              ),
            ],
          ),
          for (final q in history)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history_rounded),
              title: Text(q),
              onTap: () => onPick(q),
            ),
          const SizedBox(height: 16),
        ],
        Text('Try searching for', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in _popular)
              ActionChip(
                avatar: const Icon(Icons.trending_up_rounded, size: 16, color: AppTheme.brandPrimary),
                label: Text(s),
                onPressed: () => onPick(s),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Search matches titles, ingredients, tags and cuisines, and copes with '
          'small typos ("risoto", "croisant").',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.state});

  final SearchState state;

  @override
  Widget build(BuildContext context) {
    final hits = state.hits;
    if (hits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off_rounded, size: 56, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                state.query.trim().isEmpty
                    ? 'No recipes match these filters'
                    : 'Nothing found for "${state.query.trim()}"',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text('Try fewer words or loosen the filters.'),
            ],
          ),
        ),
      );
    }

    // When several words were typed, say if some results only match part.
    final queryTerms = hits.first.matchedTerms;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      itemCount: hits.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              hits.length == 1 ? '1 recipe' : '${hits.length} recipes',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          );
        }
        final hit = hits[i - 1];
        final partial = hit.matchedTerms < queryTerms;
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: RecipeCard(
            recipe: hit.recipe,
            subtitle: partial ? 'Partial match' : null,
            onTap: () {
              context.read<SearchBloc>().add(const SearchSubmitted());
              context.push('/recipe/${hit.recipe.id}');
            },
          ),
        );
      },
    );
  }
}
