import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/recipe_model.dart';

class NutritionChart extends StatelessWidget {
  final NutritionInfo nutrition;
  const NutritionChart({super.key, required this.nutrition});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final split = nutrition.macroSplit;
    int dv(num value, num daily) => (value / daily * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nutrition Facts', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Per serving. Changing servings scales the ingredients, not this.',
            style: theme.textTheme.bodySmall),
        const SizedBox(height: 24),
        // Calories hero card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppTheme.brandGradient,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Calories', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  Text(
                    '${nutrition.calories}',
                    style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w800, height: 1),
                  ),
                  const Text('kcal', style: TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
              const Spacer(),
              SizedBox(
                width: 120, height: 120,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 30,
                    sections: [
                      PieChartSectionData(
                        value: nutrition.proteinG * 4,
                        color: Colors.white,
                        title: '',
                        radius: 20,
                      ),
                      PieChartSectionData(
                        value: nutrition.carbsG * 4,
                        color: Colors.white.withValues(alpha: 0.6),
                        title: '',
                        radius: 20,
                      ),
                      PieChartSectionData(
                        value: nutrition.fatG * 9,
                        color: Colors.white.withValues(alpha: 0.3),
                        title: '',
                        radius: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Macro breakdown
        Row(
          children: [
            _MacroCard(
              label: 'Protein',
              value: '${nutrition.proteinG.toStringAsFixed(0)}g',
              percentage: split.protein * 100,
              color: AppTheme.success,
              icon: '🥩',
            ),
            const SizedBox(width: 10),
            _MacroCard(
              label: 'Carbs',
              value: '${nutrition.carbsG.toStringAsFixed(0)}g',
              percentage: split.carbs * 100,
              color: AppTheme.brandSecondary,
              icon: '🍞',
            ),
            const SizedBox(width: 10),
            _MacroCard(
              label: 'Fat',
              value: '${nutrition.fatG.toStringAsFixed(0)}g',
              percentage: split.fat * 100,
              color: AppTheme.brandPrimary,
              icon: '🫒',
            ),
          ],
        ),
        const SizedBox(height: 20),
        // Detailed nutrient rows
        _NutrientRow(label: 'Calories', value: '${nutrition.calories} kcal', dailyPct: dv(nutrition.calories, AppConstants.dailyCaloriesDefault)),
        _NutrientRow(label: 'Protein', value: '${nutrition.proteinG.toStringAsFixed(0)}g', dailyPct: dv(nutrition.proteinG, AppConstants.dailyProteinG), higherIsBetter: true),
        _NutrientRow(label: 'Total fat', value: '${nutrition.fatG.toStringAsFixed(0)}g', dailyPct: dv(nutrition.fatG, AppConstants.dailyFatG)),
        _NutrientRow(label: 'Carbohydrate', value: '${nutrition.carbsG.toStringAsFixed(0)}g', dailyPct: dv(nutrition.carbsG, AppConstants.dailyCarbsG)),
        _NutrientRow(label: 'Dietary fiber', value: '${nutrition.fiberG.toStringAsFixed(0)}g', dailyPct: dv(nutrition.fiberG, AppConstants.dailyFiberG), higherIsBetter: true),
        _NutrientRow(label: 'Sugar', value: '${nutrition.sugarG.toStringAsFixed(0)}g', dailyPct: null),
        _NutrientRow(label: 'Sodium', value: '${nutrition.sodiumMg}mg', dailyPct: dv(nutrition.sodiumMg, AppConstants.dailySodiumMg)),
        _NutrientRow(label: 'Cholesterol', value: '${nutrition.cholesterolMg}mg', dailyPct: dv(nutrition.cholesterolMg, AppConstants.dailyCholesterolMg)),
        const SizedBox(height: 16),
        Text(
          'Percent Daily Values use the FDA reference amounts for a 2,000 kcal diet. Red marks 20% or more of a nutrient to limit in one serving; green marks 20% or more of protein or fiber.',
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 10,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}

class _MacroCard extends StatelessWidget {
  final String label, value, icon;
  final double percentage;
  final Color color;
  const _MacroCard({required this.label, required this.value, required this.percentage, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: color)),
            Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: percentage / 100,
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation(color),
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 4),
            Text('${percentage.toStringAsFixed(0)}% of energy', style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _NutrientRow extends StatelessWidget {
  final String label, value;
  final int? dailyPct;
  final bool higherIsBetter;
  const _NutrientRow({
    required this.label,
    required this.value,
    this.dailyPct,
    this.higherIsBetter = false,
  });

  // FDA guidance: 5% DV or less is low, 20% or more is high.
  Color? _pctColor(BuildContext context) {
    final pct = dailyPct;
    if (pct == null || pct < 20) {
      return Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);
    }
    return higherIsBetter ? AppTheme.success : AppTheme.error;
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            const Spacer(),
            Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            SizedBox(
              width: 52,
              child: dailyPct == null
                  ? null
                  : Text('$dailyPct%', textAlign: TextAlign.right, style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: _pctColor(context),
                    )),
            ),
          ],
        ),
      ),
    );
  }
}
