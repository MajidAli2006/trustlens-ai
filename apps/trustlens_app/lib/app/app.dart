import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'di/service_locator.dart';
import 'theme/theme_cubit.dart';

/// Root application widget: provides the theme cubit, applies the TrustLens
/// light/dark themes, and wires the router.
class TrustLensApp extends StatelessWidget {
  const TrustLensApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ThemeCubit>.value(
      value: sl<ThemeCubit>(),
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, mode) {
          return MaterialApp.router(
            title: 'TrustLens AI',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: mode,
            routerConfig: router,
            // Honour the platform text-size preference, but clamp the upper
            // bound so the densest surfaces (the gauge, stat tiles) stay legible
            // rather than overflowing at the largest accessibility scales.
            builder: (context, child) => MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }
}
