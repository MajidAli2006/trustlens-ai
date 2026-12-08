import 'package:core/core.dart';

import 'models/analysis_result.dart';
import 'models/scan_input.dart';

/// Abstraction over how an analysis is produced, so the app is independent of
/// provider: an on-device deterministic engine, a mock, or a remote backend.
abstract interface class AnalysisProvider {
  /// A short identifier for provenance/telemetry, e.g. `local-rules`.
  String get name;

  /// Produces a structured assessment. Transport and decoding problems are
  /// returned as a [Failure], consistent with the rest of the data layer.
  Future<Result<AnalysisResult, Failure>> analyze(ScanInput input);
}
