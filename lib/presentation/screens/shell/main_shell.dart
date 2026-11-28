import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.child});

  final Widget child;

  static const _tabs = [
    _Tab(Icons.home_outlined, Icons.home_rounded, 'Home', '/home'),
    _Tab(Icons.search_outlined, Icons.search_rounded, 'Search', '/search'),
    _Tab(Icons.favorite_outline_rounded, Icons.favorite_rounded, 'Saved', '/favorites'),
    _Tab(Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Plan', '/plan'),
    _Tab(Icons.person_outline_rounded, Icons.person_rounded, 'Profile', '/profile'),
  ];

  int _indexFor(String location) {
    final i = _tabs.indexWhere((t) => location.startsWith(t.path));
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context) {
    final index = _indexFor(GoRouterState.of(context).matchedLocation);
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => context.go(_tabs[i].path),
        indicatorColor: AppTheme.brandPrimary.withValues(alpha: 0.12),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final t in _tabs)
            NavigationDestination(
              icon: Icon(t.icon),
              selectedIcon: Icon(t.activeIcon, color: AppTheme.brandPrimary),
              label: t.label,
            ),
        ],
      ),
    );
  }
}

class _Tab {
  const _Tab(this.icon, this.activeIcon, this.label, this.path);

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String path;
}
