import 'dart:io';

import 'package:flutter_recipe_app/data/datasources/recipe_asset_source.dart';
import 'package:flutter_recipe_app/data/datasources/user_store.dart';
import 'package:flutter_recipe_app/data/models/recipe_model.dart';
import 'package:flutter_recipe_app/data/repositories/recipe_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tests run against the real bundled dataset, read straight from disk
/// (flutter test runs from the project root).
RecipeCatalog loadCatalog() =>
    RecipeCatalog.fromJsonString(File('assets/data/recipes.json').readAsStringSync());

RecipeModel recipe(RecipeCatalog c, String id) => c.byId(id)!;

Future<RecipeRepository> testRepository([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final store = UserStore(await SharedPreferences.getInstance());
  return RecipeRepository(loadCatalog(), store);
}
