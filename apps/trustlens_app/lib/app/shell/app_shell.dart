import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../theme/theme_cubit.dart';

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _destinations = [
  _Destination('Home', Icons.space_dashboard_outlined, Icons.space_dashboard),
  _Destination('Scan', Icons.shield_outlined, Icons.shield),
  _Destination('Invoice', Icons.fact_check_outlined, Icons.fact_check),
  _Destination('History', Icons.history_outlined, Icons.history),
  _Destination('Settings', Icons.settings_outlined, Icons.settings),
];

/// Responsive application shell. Uses a bottom navigation bar on compact
/// viewports and a persistent navigation rail/sidebar on wider ones — adapting
/// to the available width rather than the device type.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _go(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      builder: (context, size) {
        if (size.hasSidebar) {
          return _WideLayout(navigationShell: navigationShell, onSelect: _go);
        }
        return _CompactLayout(navigationShell: navigationShell, onSelect: _go);
      },
    );
  }
}

class _CompactLayout extends StatelessWidget {
  const _CompactLayout({required this.navigationShell, required this.onSelect});
  final StatefulNavigationShell navigationShell;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const _TopBar(),
      body: SafeArea(child: navigationShell),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: onSelect,
        destinations: [
          for (final d in _destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

class _WideLayout extends StatelessWidget {
  const _WideLayout({required this.navigationShell, required this.onSelect});
  final StatefulNavigationShell navigationShell;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            Container(
              width: 236,
              color: t.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(
                      DsSpacing.lg,
                      DsSpacing.xl,
                      DsSpacing.lg,
                      DsSpacing.lg,
                    ),
                    child: _Wordmark(),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DsSpacing.sm,
                      ),
                      children: [
                        for (var i = 0; i < _destinations.length; i++)
                          _RailItem(
                            destination: _destinations[i],
                            selected: navigationShell.currentIndex == i,
                            onTap: () => onSelect(i),
                          ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(DsSpacing.lg),
                    child: _ThemeToggle(),
                  ),
                ],
              ),
            ),
            VerticalDivider(width: 1, color: t.border),
            Expanded(child: navigationShell),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DsSpacing.xxs),
      child: Material(
        color: selected ? t.accent.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(DsRadii.sm),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DsRadii.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DsSpacing.md,
              vertical: DsSpacing.md,
            ),
            child: Row(
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 20,
                  color: selected ? t.accent : t.textSecondary,
                ),
                const SizedBox(width: DsSpacing.md),
                Text(
                  destination.label,
                  style: context.texts.labelLarge?.copyWith(
                    color: selected ? t.textPrimary : t.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget implements PreferredSizeWidget {
  const _TopBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const _Wordmark(),
      actions: const [
        _ThemeToggle(iconOnly: true),
        SizedBox(width: DsSpacing.sm),
      ],
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.verified_user, color: t.accent, size: 24),
        const SizedBox(width: DsSpacing.sm),
        Text(
          'TrustLens',
          style: context.texts.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(' AI', style: context.texts.titleLarge?.copyWith(color: t.accent)),
      ],
    );
  }
}

class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle({this.iconOnly = false});
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<ThemeCubit>().state;
    final icon = switch (mode) {
      ThemeMode.system => Icons.brightness_auto_outlined,
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
    };
    if (iconOnly) {
      return IconButton(
        tooltip: 'Theme: ${mode.name}',
        icon: Icon(icon),
        onPressed: () => context.read<ThemeCubit>().cycle(),
      );
    }
    return OutlinedButton.icon(
      onPressed: () => context.read<ThemeCubit>().cycle(),
      icon: Icon(icon, size: 18),
      label: Text('Theme: ${mode.name}'),
    );
  }
}
