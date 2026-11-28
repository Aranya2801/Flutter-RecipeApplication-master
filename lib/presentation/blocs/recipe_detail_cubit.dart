import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/recipe_model.dart';
import '../../data/repositories/recipe_repository.dart';
import '../../engine/recommend/recipe_recommender.dart';

sealed class RecipeDetailState extends Equatable {
  const RecipeDetailState();

  @override
  List<Object?> get props => [];
}

class RecipeDetailLoading extends RecipeDetailState {
  const RecipeDetailLoading();
}

class RecipeDetailNotFound extends RecipeDetailState {
  const RecipeDetailNotFound(this.id);
  final String id;

  @override
  List<Object?> get props => [id];
}

class RecipeDetailLoaded extends RecipeDetailState {
  const RecipeDetailLoaded({
    required this.recipe,
    required this.servings,
    required this.similar,
  });

  final RecipeModel recipe;
  final int servings;
  final List<Recommendation> similar;

  List<Ingredient> get ingredients => recipe.ingredientsFor(servings);

  RecipeDetailLoaded withServings(int s) =>
      RecipeDetailLoaded(recipe: recipe, servings: s, similar: similar);

  @override
  List<Object?> get props => [recipe.id, servings];
}

/// One instance per detail page. The old app shared a single RecipeBloc
/// between home and detail, so opening a recipe replaced the home feed and
/// the "refresh home" call at the end replaced the detail page again.
class RecipeDetailCubit extends Cubit<RecipeDetailState> {
  RecipeDetailCubit(this._repo) : super(const RecipeDetailLoading());

  final RecipeRepository _repo;

  Future<void> load(String id) async {
    final recipe = _repo.byId(id);
    if (recipe == null) {
      emit(RecipeDetailNotFound(id));
      return;
    }
    emit(RecipeDetailLoaded(
      recipe: recipe,
      servings: recipe.servings,
      similar: _repo.similarTo(recipe),
    ));
    await _repo.markViewed(id);
  }

  void setServings(int servings) {
    final s = state;
    if (s is! RecipeDetailLoaded) return;
    emit(s.withServings(servings.clamp(1, AppConstants.maxServings)));
  }
}
