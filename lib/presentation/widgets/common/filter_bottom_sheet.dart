import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../engine/search/search_filters.dart';

/// Returns the new filters through Navigator.pop, or null if dismissed.
///
/// Time and calorie sliders start at their maximum, which means "any". The
/// old sheet showed the sliders but never passed their values on.
class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({
    super.key,
    required this.initial,
    required this.cuisines,
  });

  final SearchFilters initial;
  final List<String> cuisines;

  static Future<SearchFilters?> show(
    BuildContext context, {
    required SearchFilters initial,
    required List<String> cuisines,
  }) =>
      showModalBottomSheet<SearchFilters>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => FilterBottomSheet(initial: initial, cuisines: cuisines),
      );

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  static const _timeSteps = [15, 30, 45, 60, 90, 120, 180, 240];
  static const _anyTime = 999;
  static const _calorieMax = 1000;

  late String? _difficulty = widget.initial.difficulty;
  late String? _category = widget.initial.category;
  late int _maxTime = widget.initial.maxTotalMinutes ?? _anyTime;
  late int _maxCalories = widget.initial.maxCalories ?? _calorieMax;
  late Set<String> _tags = {...widget.initial.tags};
  late SearchSort _sort = widget.initial.sort;

  void _reset() => setState(() {
        _difficulty = null;
        _category = null;
        _maxTime = _anyTime;
        _maxCalories = _calorieMax;
        _tags = {};
        _sort = SearchSort.relevance;
      });

  SearchFilters get _result => SearchFilters(
        difficulty: _difficulty,
        category: _category,
        maxTotalMinutes: _maxTime == _anyTime ? null : _maxTime,
        maxCalories: _maxCalories >= _calorieMax ? null : _maxCalories,
        tags: _tags,
        sort: _sort,
      );

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeIndex = _maxTime == _anyTime
        ? _timeSteps.length
        : _timeSteps.indexWhere((t) => t >= _maxTime).clamp(0, _timeSteps.length);

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 12, 0),
            child: Row(
              children: [
                Text(
                  'Filter recipes',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                TextButton(onPressed: _reset, child: const Text('Reset')),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Section(
                    title: 'Sort by',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in SearchSort.values)
                          ChoiceChip(
                            label: Text(s.label),
                            selected: _sort == s,
                            onSelected: (_) => setState(() => _sort = s),
                          ),
                      ],
                    ),
                  ),
                  _Section(
                    title: 'Difficulty',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final d in AppConstants.difficulties)
                          FilterChip(
                            label: Text(_cap(d)),
                            selected: _difficulty == d,
                            onSelected: (_) => setState(
                              () => _difficulty = _difficulty == d ? null : d,
                            ),
                          ),
                      ],
                    ),
                  ),
                  _Section(
                    title: 'Diet & style',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in AppConstants.dietaryFilters)
                          FilterChip(
                            label: Text(_cap(t)),
                            selected: _tags.contains(t),
                            onSelected: (on) => setState(() {
                              _tags = on ? {..._tags, t} : ({..._tags}..remove(t));
                            }),
                          ),
                      ],
                    ),
                  ),
                  _Section(
                    title: 'Cuisine',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in widget.cuisines)
                          FilterChip(
                            label: Text(c),
                            selected: _category == c,
                            onSelected: (_) => setState(
                              () => _category = _category == c ? null : c,
                            ),
                          ),
                      ],
                    ),
                  ),
                  _Section(
                    title: _maxTime == _anyTime
                        ? 'Total time: any'
                        : 'Total time: up to $_maxTime min',
                    child: Slider(
                      value: timeIndex.toDouble(),
                      max: _timeSteps.length.toDouble(),
                      divisions: _timeSteps.length,
                      activeColor: AppTheme.brandPrimary,
                      onChanged: (v) => setState(() {
                        final i = v.round();
                        _maxTime = i >= _timeSteps.length ? _anyTime : _timeSteps[i];
                      }),
                    ),
                  ),
                  _Section(
                    title: _maxCalories >= _calorieMax
                        ? 'Calories per serving: any'
                        : 'Calories per serving: up to $_maxCalories',
                    child: Slider(
                      value: _maxCalories.toDouble(),
                      min: 200,
                      max: _calorieMax.toDouble(),
                      divisions: 16,
                      activeColor: AppTheme.brandPrimary,
                      onChanged: (v) => setState(() => _maxCalories = v.round()),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, _result),
                      child: const Text('Show recipes'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
