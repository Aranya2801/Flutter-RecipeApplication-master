import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/recipe_model.dart';
import '../../../engine/text.dart';
import 'recipe_image.dart';

class RecipePickerSheet extends StatefulWidget {
  final List<RecipeModel> recipes;
  final String title;
  const RecipePickerSheet({super.key, required this.recipes, this.title = 'Pick a recipe'});

  /// Resolves with the chosen recipe, or null if the sheet was dismissed.
  static Future<RecipeModel?> show(BuildContext context, List<RecipeModel> recipes, {String? title}) =>
      showModalBottomSheet<RecipeModel>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => RecipePickerSheet(recipes: recipes, title: title ?? 'Pick a recipe'),
      );
  @override State<RecipePickerSheet> createState() => _RecipePickerSheetState();
}

class _RecipePickerSheetState extends State<RecipePickerSheet> {
  String _query = '';
  // Accent-insensitive, so "souffle" finds "Soufflé".
  List<RecipeModel> get _filtered {
    final q = foldAccents(_query.toLowerCase().trim());
    if (q.isEmpty) return widget.recipes;
    return widget.recipes
        .where((r) => foldAccents(r.title.toLowerCase()).contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).colorScheme.outline, borderRadius: BorderRadius.circular(2))),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(
                      hintText: 'Search...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: controller,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _filtered.length,
                itemBuilder: (_, i) {
                  final r = _filtered[i];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: RecipeImage(r.imageUrl, width: 52, height: 52, iconSize: 20),
                    ),
                    title: Text(r.title, style: Theme.of(context).textTheme.titleSmall),
                    subtitle: Text('${r.totalTimeMin} min • ${r.caloriesPerServing} cal',
                      style: Theme.of(context).textTheme.bodySmall),
                    trailing: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: AppTheme.brandPrimary.withValues(alpha: 0.1), shape: BoxShape.circle),
                      child: const Icon(Icons.add_rounded, color: AppTheme.brandPrimary, size: 18),
                    ),
                    onTap: () => Navigator.pop(context, r),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
