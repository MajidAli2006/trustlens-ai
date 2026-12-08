import 'package:detection/detection.dart';
import 'package:equatable/equatable.dart';

/// Which feature produced an activity entry. Each kind carries its wire name, a
/// human label and the route prefix its detail page lives at, so the UI can
/// render and navigate a mixed feed without special-casing.
enum ActivityKind {
  scan('scan', 'Scan', '/analysis'),
  invoice('invoice', 'Invoice', '/invoice');

  const ActivityKind(this.wire, this.label, this.routePrefix);

  final String wire;
  final String label;
  final String routePrefix;
}

/// A single, source-agnostic entry in the unified activity feed. It projects
/// the fields the dashboard and history list actually need from either an
/// [AnalysisRecord] or an [InvoiceRecord], so both read as one timeline. Pure
/// Dart: no Flutter, no design-system knowledge.
class ActivityItem extends Equatable {
  const ActivityItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.riskLevel,
    required this.createdAt,
    this.isDemo = false,
  });

  /// The underlying record id — also the path parameter of its detail route.
  final String id;
  final ActivityKind kind;
  final String title;

  /// A short secondary descriptor (the input type for scans, a brief invoice
  /// descriptor for invoices).
  final String subtitle;
  final RiskLevel riskLevel;
  final DateTime createdAt;
  final bool isDemo;

  /// The full route to this entry's detail page, e.g. `/analysis/<id>`.
  String get routePath => '${kind.routePrefix}/$id';

  @override
  List<Object?> get props => [
    id,
    kind,
    title,
    subtitle,
    riskLevel,
    createdAt,
    isDemo,
  ];
}
