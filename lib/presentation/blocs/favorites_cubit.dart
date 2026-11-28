import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/recipe_model.dart';
import '../../data/repositories/recipe_repository.dart';

class FavoritesState extends Equatable {
  const FavoritesState(this.recipes);

  final List<RecipeModel> recipes;

  bool contains(String id) => recipes.any((r) => r.id == id);

  @override
  List<Object?> get props => [recipes];
}

class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit(this._repo) : super(FavoritesState(_repo.favorites));

  final RecipeRepository _repo;

  Future<void> toggle(RecipeModel recipe) async {
    // Update the UI first; storage is local and effectively never fails.
    final current = state.recipes;
    final next = state.contains(recipe.id)
        ? current.where((r) => r.id != recipe.id).toList()
        : [recipe, ...current];
    emit(FavoritesState(next));
    await _repo.toggleFavorite(recipe.id);
  }
}
