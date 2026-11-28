import 'package:material_ui/material_ui.dart';

import '../../../data/models/recipe_model.dart';

class CategoryChipCard extends StatelessWidget {
  final CategoryModel category;
  final VoidCallback onTap;
  const CategoryChipCard({super.key, required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = Color(category.colorValue);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        width: 90,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(category.icon, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 6),
            Text(
              category.name,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
              textAlign: TextAlign.center,
              maxLines: 1, overflow: TextOverflow.ellipsis,
            ),
            Text(
              category.recipeCount == 1 ? '1 recipe' : '${category.recipeCount} recipes',
              style: TextStyle(fontSize: 10, color: color.withValues(alpha: 0.7), fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
