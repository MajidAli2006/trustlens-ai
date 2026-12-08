import 'package:core/core.dart';

import '../models/analysis_record.dart';
import '../models/analysis_result.dart';
import '../models/scan_input.dart';

/// Contract for running analyses and retaining scan history. The presentation
/// layer depends only on this interface, not on any concrete data source.
abstract interface class AnalysisRepository {
  /// Analyses [input], stores the resulting record, and returns the assessment
  /// or a typed [Failure].
  Future<Result<AnalysisResult, Failure>> analyze(ScanInput input);

  /// The current history, most recent first.
  List<AnalysisRecord> get history;

  /// A reactive view of the history for dashboards and lists.
  Stream<List<AnalysisRecord>> watchHistory();

  /// Looks up a stored record by its analysis id.
  AnalysisRecord? recordById(String id);

  /// Removes all stored history, including any seeded demo records.
  void clear();
}
