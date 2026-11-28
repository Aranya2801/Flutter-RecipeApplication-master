import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/datasources/recipe_asset_source.dart';
import 'data/datasources/user_store.dart';
import 'data/repositories/recipe_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final prefs = await SharedPreferences.getInstance();
  final repository = await RecipeRepository.load(
    RecipeAssetSource(),
    UserStore(prefs),
  );

  runApp(SaveurApp(repository: repository));
}
