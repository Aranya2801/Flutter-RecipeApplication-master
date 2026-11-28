import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/recipe_repository.dart';
import '../../../engine/shopping/shopping_list_builder.dart';
import '../../blocs/meal_plan_cubit.dart';

/// Everything needed for the planned week, merged and grouped by aisle.
/// Ticks are kept for the lifetime of the screen only; the list itself is
/// always rebuilt from the plan so it can't go stale.
class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  final Set<String> _done = {};

  String _asText(Map<Aisle, List<ShoppingItem>> list) {
    final buf = StringBuffer('Shopping list\n');
    list.forEach((aisle, items) {
      buf.writeln('\n${aisle.label}');
      for (final i in items) {
        if (_done.contains(i.key)) continue;
        buf.writeln('- ${i.name}${i.quantity.isEmpty ? '' : ', ${i.quantity}'}');
      }
    });
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final plan = context.watch<MealPlanCubit>().state.plan;
    final list = context.read<RecipeRepository>().shoppingList(plan);
    final total = list.values.fold<int>(0, (a, l) => a + l.length);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping list'),
        actions: [
          IconButton(
            tooltip: 'Share list',
            onPressed: list.isEmpty ? null : () => Share.share(_asText(list)),
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: list.isEmpty
          ? const Center(child: Text('Plan some meals first.'))
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Text(
                    '${plan.plannedCount} meals for ${plan.householdSize} '
                    '${plan.householdSize == 1 ? 'person' : 'people'} · '
                    '${_done.length} of $total ticked',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                for (final entry in list.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                    child: Text(
                      entry.key.label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppTheme.brandPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  for (final item in entry.value)
                    CheckboxListTile(
                      value: _done.contains(item.key),
                      onChanged: (v) => setState(() {
                        if (v ?? false) {
                          _done.add(item.key);
                        } else {
                          _done.remove(item.key);
                        }
                      }),
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        item.name,
                        style: _done.contains(item.key)
                            ? const TextStyle(decoration: TextDecoration.lineThrough)
                            : null,
                      ),
                      subtitle: item.recipeTitles.length > 1
                          ? Text('For ${item.recipeTitles.length} recipes')
                          : null,
                      secondary: Text(
                        item.quantity,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}
