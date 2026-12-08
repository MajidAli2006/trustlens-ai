import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/activity/domain/activity_feed.dart';
import '../../features/analysis/domain/repositories/analysis_repository.dart';
import '../../features/analysis/presentation/analysis_result_page.dart';
import '../../features/capture/data/qr_scanner.dart';
import '../../features/capture/data/text_recognizer_factory.dart';
import '../../features/capture/data/text_scanner.dart';
import '../../features/capture/presentation/camera_qr_scanner_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/history/presentation/history_page.dart';
import '../../features/invoice/domain/repositories/invoice_repository.dart';
import '../../features/invoice/domain/repositories/supplier_repository.dart';
import '../../features/invoice/presentation/invoice_page.dart';
import '../../features/invoice/presentation/invoice_result_page.dart';
import '../../features/invoice/presentation/supplier_form_page.dart';
import '../../features/invoice/presentation/suppliers_page.dart';
import '../../features/scanner/presentation/scanner_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../di/service_locator.dart';
import '../shell/app_shell.dart';

/// Central route table. The four primary sections live in a stateful shell so
/// each keeps its own navigation stack; the analysis result opens as a
/// full-screen route above the shell.
GoRouter buildRouter() {
  final repository = sl<AnalysisRepository>();
  final invoiceRepository = sl<InvoiceRepository>();
  final supplierRepository = sl<SupplierRepository>();
  final qrScanner = sl<QrScanner>();
  // OCR is offered only where an on-device engine exists (mobile); elsewhere the
  // Scanner simply omits the affordance.
  final textScanner = textRecognitionSupported ? sl<TextScanner>() : null;
  final activityFeed = sl<ActivityFeed>();

  return GoRouter(
    initialLocation: '/',
    errorBuilder: (context, state) => const _NotFoundPage(),
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => DashboardPage(feed: activityFeed),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/scan',
                builder: (context, state) => ScannerPage(
                  repository: repository,
                  qrScanner: qrScanner,
                  textScanner: textScanner,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/invoice',
                builder: (context, state) => InvoicePage(
                  repository: invoiceRepository,
                  supplierRepository: supplierRepository,
                  textScanner: textScanner,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (context, state) => HistoryPage(feed: activityFeed),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => SettingsPage(feed: activityFeed),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/scan/camera',
        pageBuilder: (context, state) =>
            _detailPage(context, state, const CameraQrScannerPage()),
      ),
      GoRoute(
        path: '/analysis/:id',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          final record = repository.recordById(id);
          final child = record == null
              ? const _NotFoundPage()
              : AnalysisResultPage(result: record.result, title: record.title);
          return _detailPage(context, state, child);
        },
      ),
      GoRoute(
        path: '/invoice/:id',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          final record = invoiceRepository.recordById(id);
          final child = record == null
              ? const _NotFoundPage()
              : InvoiceResultPage(result: record.result, title: record.title);
          return _detailPage(context, state, child);
        },
      ),
      GoRoute(
        path: '/suppliers',
        pageBuilder: (context, state) => _detailPage(
          context,
          state,
          SuppliersPage(repository: supplierRepository),
        ),
        routes: [
          GoRoute(
            path: 'new',
            pageBuilder: (context, state) => _detailPage(
              context,
              state,
              SupplierFormPage(repository: supplierRepository),
            ),
          ),
          GoRoute(
            path: 'edit/:id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id']!;
              return _detailPage(
                context,
                state,
                SupplierFormPage(
                  repository: supplierRepository,
                  existing: supplierRepository.byId(id),
                ),
              );
            },
          ),
        ],
      ),
    ],
  );
}

/// A full-screen route that reveals with a tokenised fade-through (a soft fade
/// plus a short upward settle), collapsing to an instant cut when the platform
/// asks for reduced motion.
CustomTransitionPage<void> _detailPage(
  BuildContext context,
  GoRouterState state,
  Widget child,
) {
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: DsMotion.resolve(
      DsMotion.medium,
      reduceMotion: reduceMotion,
    ),
    reverseTransitionDuration: DsMotion.resolve(
      DsMotion.fast,
      reduceMotion: reduceMotion,
    ),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: DsMotion.decelerate,
        reverseCurve: DsMotion.standard,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Not found')),
      body: StatusView(
        icon: Icons.help_outline,
        title: 'Page not found',
        message:
            'This page could not be found. It may have moved or no longer '
            'exists.',
        actionLabel: 'Back to dashboard',
        onAction: () => context.go('/'),
      ),
    );
  }
}
