import 'dart:async';

import '../../analysis/domain/models/analysis_record.dart';
import '../../analysis/domain/repositories/analysis_repository.dart';
import '../../invoice/domain/repositories/invoice_repository.dart';
import 'activity_item.dart';

/// Composes the scan and invoice histories into one time-ordered feed. The
/// dashboard and history list depend only on this feed, not on either
/// repository's record shape. It owns no storage: it reads through the
/// repositories and re-emits whenever either changes.
class ActivityFeed {
  ActivityFeed({
    required AnalysisRepository scans,
    required InvoiceRepository invoices,
  }) : _scans = scans,
       _invoices = invoices {
    _subscriptions
      ..add(_scans.watchHistory().listen((_) => _emit()))
      ..add(_invoices.watchHistory().listen((_) => _emit()));
  }

  final AnalysisRepository _scans;
  final InvoiceRepository _invoices;
  final _controller = StreamController<List<ActivityItem>>.broadcast();
  final List<StreamSubscription<void>> _subscriptions = [];

  /// The merged feed, most recent first.
  List<ActivityItem> get items => _merge();

  /// A reactive view of the merged feed for dashboards and lists.
  Stream<List<ActivityItem>> watch() => _controller.stream;

  /// Clears both underlying histories, emptying the feed.
  void clear() {
    _scans.clear();
    _invoices.clear();
  }

  void _emit() => _controller.add(_merge());

  List<ActivityItem> _merge() {
    final merged = <ActivityItem>[
      for (final record in _scans.history) _fromScan(record),
      for (final record in _invoices.history) _fromInvoice(record),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(merged);
  }

  static ActivityItem _fromScan(AnalysisRecord record) => ActivityItem(
    id: record.id,
    kind: ActivityKind.scan,
    title: record.title,
    subtitle: record.input.type.label,
    riskLevel: record.result.riskLevel,
    createdAt: record.result.createdAt,
    isDemo: record.isDemo,
  );

  static ActivityItem _fromInvoice(InvoiceRecord record) {
    final amount = record.result.invoice.amountText;
    return ActivityItem(
      id: record.id,
      kind: ActivityKind.invoice,
      title: record.title,
      subtitle: amount == null ? 'Invoice check' : 'Invoice · $amount',
      riskLevel: record.result.riskLevel,
      createdAt: record.result.createdAt,
      isDemo: record.isDemo,
    );
  }

  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _controller.close();
  }
}
