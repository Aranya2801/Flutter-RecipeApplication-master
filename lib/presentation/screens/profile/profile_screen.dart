import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/recipe_repository.dart';
import '../../blocs/favorites_cubit.dart';
import '../../blocs/meal_plan_cubit.dart';
import '../../blocs/search_bloc.dart';
import '../../blocs/theme_cubit.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  RecipeRepository get _repo => context.read<RecipeRepository>();

  Future<void> _editCalorieGoal() async {
    var value = _repo.store.dailyCalorieGoal.toDouble();
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Daily calorie goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${value.round()} kcal', style: Theme.of(ctx).textTheme.headlineSmall),
              Slider(
                value: value,
                min: 1200,
                max: 3500,
                divisions: 46,
                onChanged: (v) => setLocal(() => value = v),
              ),
              Text(
                'Used by "Fill my week" to size meals. 2,000 kcal is the '
                'reference on food labels, not a personal target.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, value.round()), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (result != null) {
      await _repo.store.setDailyCalorieGoal(result);
      if (mounted) setState(() {});
    }
  }

  Future<void> _clearHistory() async {
    final messenger = ScaffoldMessenger.of(context);
    final search = context.read<SearchBloc>();
    await _repo.clearHistory();
    search.add(const SearchHistoryCleared());
    if (!mounted) return;
    setState(() {});
    messenger.showSnackBar(const SnackBar(content: Text('History cleared')));
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.select<FavoritesCubit, int>((c) => c.state.recipes.length);
    final planned = context.select<MealPlanCubit, int>((c) => c.state.plan.plannedCount);
    final viewed = _repo.recentlyViewed.length;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            const SizedBox(height: 24),
            Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  gradient: AppTheme.brandGradient,
                  shape: BoxShape.circle,
                  boxShadow: AppTheme.elevatedShadow,
                ),
                child: const Icon(Icons.restaurant_rounded, color: Colors.white, size: 40),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text('Your kitchen',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 20),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Theme.of(context).colorScheme.outline),
              ),
              child: Row(
                children: [
                  _StatItem(value: '$saved', label: 'Saved', icon: Icons.favorite_rounded, color: AppTheme.error),
                  _StatItem(value: '$planned', label: 'Planned', icon: Icons.calendar_month_rounded, color: AppTheme.success),
                  _StatItem(value: '$viewed', label: 'Viewed', icon: Icons.visibility_rounded, color: AppTheme.brandSecondary),
                ],
              ),
            ),
            _Section(
              title: 'Appearance',
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: BlocBuilder<ThemeCubit, ThemeMode>(
                    builder: (ctx, mode) => SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_outlined)),
                        ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                        ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
                      ],
                      selected: {mode},
                      onSelectionChanged: (s) => ctx.read<ThemeCubit>().setMode(s.first),
                    ),
                  ),
                ),
              ],
            ),
            _Section(
              title: 'Planning',
              children: [
                _Tile(
                  icon: Icons.local_fire_department_outlined,
                  title: 'Daily calorie goal',
                  subtitle: '${_repo.store.dailyCalorieGoal} kcal',
                  onTap: _editCalorieGoal,
                ),
              ],
            ),
            _Section(
              title: 'Data',
              children: [
                _Tile(
                  icon: Icons.history_rounded,
                  title: 'Clear viewing and search history',
                  subtitle: 'Also resets the "For you" suggestions that came from it',
                  onTap: _clearHistory,
                ),
                const _Tile(
                  icon: Icons.lock_outline_rounded,
                  title: 'Stored on this device only',
                  subtitle: 'Nothing is uploaded. Recipes ship with the app; only photos load from the web.',
                ),
              ],
            ),
            const _Section(
              title: 'About',
              children: [
                _Tile(
                  icon: Icons.info_outline_rounded,
                  title: '${AppConstants.appName} ${AppConstants.appVersion}',
                  subtitle: 'Search, recommendations and planning all run on device',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.value, required this.label, required this.icon, required this.color});

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, this.subtitle, this.onTap});

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppTheme.brandPrimary),
      title: Text(title, style: Theme.of(context).textTheme.titleSmall),
      subtitle: subtitle == null ? null : Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded),
    );
  }
}
