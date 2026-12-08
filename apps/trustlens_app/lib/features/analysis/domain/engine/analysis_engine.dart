import 'dart:math';

import 'package:core/core.dart';
import 'package:detection/detection.dart';

import '../models/analysis_result.dart';
import '../models/provider_status.dart';
import '../models/scan_input.dart';
import 'url_analyzer.dart';

/// Deterministic, offline analysis engine. Shares its rules, scoring and JSON
/// contract with the Python backend so a scan reads the same on device and on
/// the server.
///
/// The pipeline validates the input, runs the deterministic keyword rules and
/// static URL analysis, scores the findings, and derives categories,
/// verification steps and limitations. It makes no network calls and runs no
/// model inference. All matching runs on the original text so evidence offsets
/// stay valid for the inspector.
class AnalysisEngine {
  AnalysisEngine({
    UrlAnalyzer? urlAnalyzer,
    List<KeywordRule>? rules,
    Random? random,
    DateTime Function()? clock,
  }) : _urlAnalyzer = urlAnalyzer ?? UrlAnalyzer(),
       _rules = rules ?? KeywordRuleSet.rules,
       _random = random,
       _clock = clock ?? DateTime.now;

  final UrlAnalyzer _urlAnalyzer;
  final List<KeywordRule> _rules;
  final Random? _random;
  final DateTime Function() _clock;

  static const int _minAnalysableLength = 12;

  AnalysisResult analyze(ScanInput input) {
    final text = input.content;
    final id = uuidV4(random: _random);
    final now = _clock();

    if (!input.isAnalysable) {
      return _inconclusive(
        id: id,
        now: now,
        text: text,
        reason: 'There was not enough text to analyse.',
      );
    }

    final findings = <Finding>[
      for (final rule in _rules)
        if (rule.evaluate(text) case final Finding f) f,
      ..._urlAnalyzer.analyze(text),
    ]..sort((a, b) => b.severity.weight.compareTo(a.severity.weight));

    // Insufficient evidence: very short content with no triggered rules can't
    // be meaningfully assessed either way.
    if (findings.isEmpty &&
        InputSanitizer.normalizeWhitespace(text).length <
            _minAnalysableLength) {
      return _inconclusive(
        id: id,
        now: now,
        text: text,
        reason:
            'The content was too short or generic to assess with confidence.',
      );
    }

    final assessment = RiskScorer.score(findings);
    final categories = _categories(findings);
    final steps = VerificationCatalog.build(findings);

    return AnalysisResult(
      analysisId: id,
      status: AnalysisStatus.completed,
      riskLevel: assessment.level,
      riskIndex: assessment.index,
      scoreVersion: KeywordRuleSet.version,
      summary: _summary(assessment.level, findings.length, categories),
      suspectedCategories: categories,
      findings: findings,
      verificationSteps: steps,
      limitations: _limitations(findings),
      providerStatus: const [
        ProviderStatus(
          name: 'local-rules',
          status: 'ok',
          detail: 'Deterministic on-device analysis (no external providers).',
        ),
      ],
      createdAt: now,
      analysedText: text,
    );
  }

  AnalysisResult _inconclusive({
    required String id,
    required DateTime now,
    required String text,
    required String reason,
  }) {
    return AnalysisResult(
      analysisId: id,
      status: AnalysisStatus.inconclusive,
      riskLevel: RiskLevel.inconclusive,
      riskIndex: null,
      scoreVersion: KeywordRuleSet.version,
      summary: reason,
      limitations: const [
        'Not enough evidence was available to reach an assessment.',
        'This is not a statement that the content is safe.',
      ],
      verificationSteps: const [VerificationCatalog.independent],
      createdAt: now,
      analysedText: text,
    );
  }

  List<ScamCategory> _categories(List<Finding> findings) {
    final seen = <ScamCategory>{};
    for (final f in findings) {
      final c = f.category;
      if (c != null) seen.add(c);
    }
    return seen.take(4).toList(growable: false);
  }

  String _summary(RiskLevel level, int count, List<ScamCategory> categories) {
    if (level == RiskLevel.low && count == 0) {
      return 'No significant risk indicators were observed in the information '
          'provided. This is not a guarantee that the content is safe.';
    }
    final plural = count == 1 ? 'indicator was' : 'indicators were';
    final base = '$count suspicious $plural identified.';
    if (categories.isEmpty) return base;
    final labels = categories
        .take(2)
        .map((c) => c.label.toLowerCase())
        .join(', ');
    return '$base The pattern is consistent with $labels.';
  }

  List<String> _limitations(List<Finding> findings) {
    final limitations = <String>[
      'Sender identity has not been independently verified.',
    ];
    if (findings.any((f) => f.source == DetectionSource.staticUrlAnalysis)) {
      limitations.add(
        'Links were inspected statically only; no live reputation lookup was '
        'performed.',
      );
    }
    limitations.add(
      'This assessment is based on deterministic rules, not a machine-learning '
      'model or external threat intelligence.',
    );
    return limitations;
  }
}
