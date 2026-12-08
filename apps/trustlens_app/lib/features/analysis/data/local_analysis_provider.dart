import 'package:core/core.dart';

import '../domain/analysis_provider.dart';
import '../domain/engine/analysis_engine.dart';
import '../domain/models/analysis_result.dart';
import '../domain/models/scan_input.dart';

/// An [AnalysisProvider] backed by the on-device deterministic [AnalysisEngine].
///
/// This is the default provider for demo and offline use: it needs no network,
/// no credentials and no external services, yet runs the real rules pipeline.
/// A small artificial latency is added so loading states are exercised; set it
/// to [Duration.zero] in tests.
class LocalAnalysisProvider implements AnalysisProvider {
  LocalAnalysisProvider({
    AnalysisEngine? engine,
    this.latency = const Duration(milliseconds: 650),
  }) : _engine = engine ?? AnalysisEngine();

  final AnalysisEngine _engine;
  final Duration latency;

  @override
  String get name => 'local-rules';

  @override
  Future<Result<AnalysisResult, Failure>> analyze(ScanInput input) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    return Ok(_engine.analyze(input));
  }
}
