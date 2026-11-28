import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/recipe_model.dart';
import '../../data/repositories/recipe_repository.dart';
import '../../engine/recommend/recipe_recommender.dart';

sealed class HomeEvent {
  const HomeEvent();
}

class HomeStarted extends HomeEvent {
  const HomeStarted();
}

/// Favourites or history changed (the repository tells us); recompute
/// "For you" and "Recently viewed".
class HomePersonalisationChanged extends HomeEvent {
  const HomePersonalisationChanged();
}

enum HomeStatus { loading, ready, failure }

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.loading,
    this.featured = const [],
    this.trending = const [],
    this.categories = const [],
    this.recent = const [],
    this.forYou = const [],
    this.error,
  });

  final HomeStatus status;
  final List<RecipeModel> featured;
  final List<RecipeModel> trending;
  final List<CategoryModel> categories;
  final List<RecipeModel> recent;
  final List<Recommendation> forYou;
  final String? error;

  /// True once the user has saved or opened anything, so "For you" is
  /// actually personal and not just top rated.
  bool get isPersonalised => forYou.any((r) => r.because != null);

  HomeState copyWith({
    HomeStatus? status,
    List<RecipeModel>? featured,
    List<RecipeModel>? trending,
    List<CategoryModel>? categories,
    List<RecipeModel>? recent,
    List<Recommendation>? forYou,
    String? error,
  }) =>
      HomeState(
        status: status ?? this.status,
        featured: featured ?? this.featured,
        trending: trending ?? this.trending,
        categories: categories ?? this.categories,
        recent: recent ?? this.recent,
        forYou: forYou ?? this.forYou,
        error: error,
      );

  @override
  List<Object?> get props => [
        status,
        featured,
        trending,
        categories,
        recent,
        [for (final r in forYou) r.recipe.id],
        error,
      ];
}

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc(this._repo) : super(const HomeState()) {
    on<HomeStarted>(_onStarted);
    on<HomePersonalisationChanged>(_onPersonalisationChanged);
    _sub = _repo.personalisationChanges
        .listen((_) => add(const HomePersonalisationChanged()));
  }

  final RecipeRepository _repo;
  late final StreamSubscription<void> _sub;

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }

  void _onStarted(HomeStarted event, Emitter<HomeState> emit) {
    try {
      emit(HomeState(
        status: HomeStatus.ready,
        featured: _repo.featured,
        trending: _repo.trending,
        categories: _repo.categories,
        recent: _repo.recentlyViewed,
        forYou: _repo.forYou(),
      ));
    } catch (e) {
      emit(state.copyWith(status: HomeStatus.failure, error: '$e'));
    }
  }

  void _onPersonalisationChanged(
    HomePersonalisationChanged event,
    Emitter<HomeState> emit,
  ) {
    if (state.status != HomeStatus.ready) return;
    emit(state.copyWith(
      recent: _repo.recentlyViewed,
      forYou: _repo.forYou(),
    ));
  }
}
