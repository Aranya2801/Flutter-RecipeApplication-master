import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/recipe_repository.dart';
import '../../engine/search/recipe_search_index.dart';
import '../../engine/search/search_filters.dart';

sealed class SearchEvent {
  const SearchEvent();
}

class SearchQueryChanged extends SearchEvent {
  const SearchQueryChanged(this.query);
  final String query;
}

class SearchFiltersChanged extends SearchEvent {
  const SearchFiltersChanged(this.filters);
  final SearchFilters filters;
}

/// The user pressed enter or tapped a result: remember the query.
class SearchSubmitted extends SearchEvent {
  const SearchSubmitted();
}

class SearchHistoryCleared extends SearchEvent {
  const SearchHistoryCleared();
}

class SearchState extends Equatable {
  const SearchState({
    this.query = '',
    this.filters = SearchFilters.none,
    this.hits = const [],
    this.history = const [],
  });

  final String query;
  final SearchFilters filters;
  final List<SearchHit> hits;
  final List<String> history;

  /// Nothing typed and no filters: show suggestions instead of results.
  bool get isIdle => query.trim().isEmpty && filters.isEmpty;

  SearchState copyWith({
    String? query,
    SearchFilters? filters,
    List<SearchHit>? hits,
    List<String>? history,
  }) =>
      SearchState(
        query: query ?? this.query,
        filters: filters ?? this.filters,
        hits: hits ?? this.hits,
        history: history ?? this.history,
      );

  @override
  List<Object?> get props => [
        query,
        filters,
        [for (final h in hits) h.recipe.id],
        history,
      ];
}

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  SearchBloc(this._repo)
      : super(SearchState(history: _repo.store.searchHistory)) {
    on<SearchQueryChanged>((e, emit) => emit(_run(state.copyWith(query: e.query))));
    on<SearchFiltersChanged>(
      (e, emit) => emit(_run(state.copyWith(filters: e.filters))),
    );
    on<SearchSubmitted>(_onSubmitted);
    on<SearchHistoryCleared>(_onHistoryCleared);
  }

  final RecipeRepository _repo;

  SearchState _run(SearchState s) => s.isIdle
      ? s.copyWith(hits: const [])
      : s.copyWith(hits: _repo.searchRecipes(s.query, s.filters));

  Future<void> _onSubmitted(SearchSubmitted e, Emitter<SearchState> emit) async {
    if (state.query.trim().isEmpty) return;
    await _repo.store.pushSearch(state.query);
    emit(state.copyWith(history: _repo.store.searchHistory));
  }

  Future<void> _onHistoryCleared(
    SearchHistoryCleared e,
    Emitter<SearchState> emit,
  ) async {
    await _repo.store.clearSearchHistory();
    emit(state.copyWith(history: const []));
  }
}
