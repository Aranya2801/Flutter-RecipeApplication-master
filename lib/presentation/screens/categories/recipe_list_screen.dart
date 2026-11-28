import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/models/recipe_model.dart';
import '../../widgets/recipe/recipe_card.dart';

/// Plain list used for a cuisine, "Chef's picks" and "Trending now".
class RecipeListScreen extends StatelessWidget {
  const RecipeListScreen({super.key, required this.title, required this.recipes});

  final String title;
  final List<RecipeModel> recipes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: recipes.isEmpty
          ? const Center(child: Text('No recipes here yet.'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              itemCount: recipes.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (_, i) => RecipeCard(
                recipe: recipes[i],
                onTap: () => context.push('/recipe/${recipes[i].id}'),
              ),
            ),
    );
  }
}
