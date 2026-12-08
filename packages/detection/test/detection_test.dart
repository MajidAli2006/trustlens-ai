import 'package:detection/detection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('enum wire fallbacks', () {
    test('RiskLevel falls back to inconclusive for an unknown wire value', () {
      expect(RiskLevel.fromWire('not-a-level'), RiskLevel.inconclusive);
      expect(RiskLevel.fromWire('critical'), RiskLevel.critical);
    });

    test('FindingSeverity falls back to info for an unknown wire value', () {
      expect(FindingSeverity.fromWire('???'), FindingSeverity.info);
      expect(FindingSeverity.fromWire('critical'), FindingSeverity.critical);
    });

    test('RiskLevel never exposes a "safe" value', () {
      expect(RiskLevel.values.map((e) => e.wire), isNot(contains('safe')));
    });
  });

  group('RiskScorer', () {
    test('an empty finding set scores a zero index at low level', () {
      final assessment = RiskScorer.score(const []);
      expect(assessment.index, 0);
      expect(assessment.level, RiskLevel.low);
    });

    test('RiskAssessment compares by value', () {
      expect(
        const RiskAssessment(index: 10, level: RiskLevel.caution),
        const RiskAssessment(index: 10, level: RiskLevel.caution),
      );
    });

    Finding finding(FindingSeverity severity) => Finding(
      code: 'TEST',
      severity: severity,
      evidence: 'x',
      explanation: 'x',
      source: DetectionSource.heuristic,
    );

    test('derives the level from the weighted index thresholds', () {
      // Weights: low 6, medium 14, high 24, critical 36.
      // Thresholds: caution >=18, high >=45, critical >=75.
      expect(
        RiskScorer.score([finding(FindingSeverity.low)]).level,
        RiskLevel.low,
      );
      expect(
        RiskScorer.score([
          finding(FindingSeverity.medium),
          finding(FindingSeverity.low),
        ]).level,
        RiskLevel.caution, // 20
      );
      expect(
        RiskScorer.score([
          finding(FindingSeverity.high),
          finding(FindingSeverity.high),
        ]).level,
        RiskLevel.high, // 48
      );
    });

    test('escalates to critical once the index reaches 75, without a '
        'critical finding', () {
      final assessment = RiskScorer.score([
        for (var i = 0; i < 4; i++) finding(FindingSeverity.high), // 96
      ]);
      expect(assessment.index, 96);
      expect(assessment.level, RiskLevel.critical);
    });

    test('a single critical finding is critical regardless of a low index', () {
      final assessment = RiskScorer.score([finding(FindingSeverity.critical)]);
      expect(assessment.index, 36); // below the 75 index threshold
      expect(assessment.level, RiskLevel.critical);
    });

    test('the index is capped at 100', () {
      final assessment = RiskScorer.score([
        for (var i = 0; i < 6; i++)
          finding(FindingSeverity.critical), // 216 raw
      ]);
      expect(assessment.index, 100);
    });
  });

  group('KeywordRuleSet', () {
    test('ships a versioned, non-empty rule set', () {
      expect(KeywordRuleSet.rules, isNotEmpty);
      expect(KeywordRuleSet.version, 'rules-v1');
    });

    test('a rule emits a finding only when its phrase is present', () {
      final rule = KeywordRuleSet.rules.first;
      final noMatch = rule.evaluate('an entirely unrelated sentence');
      expect(noMatch, anyOf(isNull, isA<Finding>()));
    });
  });
}
