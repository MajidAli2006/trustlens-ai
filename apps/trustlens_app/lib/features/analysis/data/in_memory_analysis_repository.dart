import 'dart:async';

import 'package:core/core.dart';

import '../domain/analysis_provider.dart';
import '../domain/models/analysis_record.dart';
import '../domain/models/analysis_result.dart';
import '../domain/models/scan_input.dart';
import '../domain/repositories/analysis_repository.dart';

/// In-memory implementation of [AnalysisRepository].
///
/// Analyses are real (produced by the injected [AnalysisProvider]). The history
/// list lives in memory and is emitted on every change; it stays
/// persistence-agnostic, so the composition root seeds it from, and writes each
/// change back to, an `AnalysisHistoryStore`. History therefore survives a
/// restart without this class knowing how it is stored.
class InMemoryAnalysisRepository implements AnalysisRepository {
  InMemoryAnalysisRepository({
    required AnalysisProvider provider,
    List<AnalysisRecord> seed = const [],
    String Function(ScanInput input)? titleBuilder,
  }) : _provider = provider,
       _titleBuilder = titleBuilder ?? _defaultTitle,
       _records = List.of(seed);

  final AnalysisProvider _provider;
  final String Function(ScanInput input) _titleBuilder;
  final List<AnalysisRecord> _records;
  final _controller = StreamController<List<AnalysisRecord>>.broadcast();

  @override
  List<AnalysisRecord> get history => List.unmodifiable(_records);

  @override
  Stream<List<AnalysisRecord>> watchHistory() => _controller.stream;

  @override
  AnalysisRecord? recordById(String id) {
    for (final r in _records) {
      if (r.id == id) return r;
    }
    return null;
  }

  @override
  Future<Result<AnalysisResult, Failure>> analyze(ScanInput input) async {
    if (!input.isAnalysable) {
      return const Err(
        ValidationFailure('Please enter the message or content to check.'),
      );
    }
    final outcome = await _provider.analyze(input);
    if (outcome case Ok(:final value)) {
      _records.insert(
        0,
        AnalysisRecord(
          input: input,
          result: value,
          title: _titleBuilder(input),
        ),
      );
      _controller.add(history);
    }
    return outcome;
  }

  @override
  void clear() {
    _records.clear();
    _controller.add(history);
  }

  void dispose() => _controller.close();

  static String _defaultTitle(ScanInput input) {
    final normalised = input.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalised.isEmpty) return input.type.label;
    return normalised.length <= 48
        ? normalised
        : '${normalised.substring(0, 48)}…';
  }
}
