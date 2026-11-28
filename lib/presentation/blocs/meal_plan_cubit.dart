import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/meal_plan.dart';
import '../../data/models/recipe_model.dart';
import '../../data/repositories/recipe_repository.dart';
import '../../engine/planner/plan_nutrition.dart';

class MealPlanState extends Equatable {
  MealPlanState(this.plan, RecipeModel? Function(String) lookup)
      : nutrition = PlanNutrition.of(plan, lookup);

  final WeekPlan plan;
  final PlanNutrition nutrition;

  @override
  List<Object?> get props => [plan];
}

/// The weekly plan. Every change is written straight to storage; the old
/// bloc kept the plan only in memory, so it was gone after a restart.
class MealPlanCubit extends Cubit<MealPlanState> {
  MealPlanCubit(this._repo)
      : super(MealPlanState(_repo.loadPlan(), _repo.byId));

  final RecipeRepository _repo;
  int _shuffleSeed = DateTime.now().millisecondsSinceEpoch;

  RecipeModel? recipeAt(int day, MealSlot slot) {
    final id = state.plan.recipeAt(day, slot);
    return id == null ? null : _repo.byId(id);
  }

  Future<void> assign(int day, MealSlot slot, RecipeModel recipe) =>
      _update(state.plan.assign(day, slot, recipe.id));

  Future<void> remove(int day, MealSlot slot) =>
      _update(state.plan.remove(day, slot));

  Future<void> clearWeek() => _update(state.plan.cleared());

  Future<void> setHouseholdSize(int people) =>
      _update(state.plan.withHouseholdSize(people));

  /// Fills empty breakfast/lunch/dinner slots. Calling it again on a full
  /// week does nothing; clear first to get a new suggestion.
  Future<void> autoFill() =>
      _update(_repo.autoFill(state.plan, seed: _shuffleSeed++));

  Future<void> _update(WeekPlan plan) async {
    emit(MealPlanState(plan, _repo.byId));
    await _repo.savePlan(plan);
  }
}
