import 'package:detection/detection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trustlens_app/features/analysis/domain/engine/analysis_engine.dart';
import 'package:trustlens_app/features/analysis/domain/models/analysis_result.dart';
import 'package:trustlens_app/features/demo/demo_scenarios.dart';

/// Risk levels that count as "flagged" — anything other than low observed risk
/// or inconclusive.
const _elevated = {RiskLevel.caution, RiskLevel.high, RiskLevel.critical};

void main() {
  final engine = AnalysisEngine();

  group('AnalysisEngine — deterministic behaviour', () {
    test('is deterministic across runs (same findings & index)', () {
      final a = engine.analyze(DemoScenarios.bankUrgency.toInput());
      final b = engine.analyze(DemoScenarios.bankUrgency.toInput());
      expect(a.riskIndex, b.riskIndex);
      expect(a.riskLevel, b.riskLevel);
      expect(a.findings.map((f) => f.code), b.findings.map((f) => f.code));
    });

    test('risk index is always bounded 0..100', () {
      for (final s in DemoScenarios.all) {
        final r = engine.analyze(s.toInput());
        if (r.riskIndex != null) {
          expect(r.riskIndex, inInclusiveRange(0, 100));
        }
      }
    });

    test('every finding carries a code, explanation and a source', () {
      final r = engine.analyze(DemoScenarios.familyImpersonation.toInput());
      expect(r.findings, isNotEmpty);
      for (final f in r.findings) {
        expect(f.code, isNotEmpty);
        expect(f.explanation, isNotEmpty);
        expect(f.source, isA<DetectionSource>());
      }
    });
  });

  group('AnalysisEngine — scenarios', () {
    test('bank urgency → elevated risk with bank/urgency/URL indicators', () {
      final r = engine.analyze(DemoScenarios.bankUrgency.toInput());
      expect(r.status, AnalysisStatus.completed);
      expect(_elevated, contains(r.riskLevel));
      final codes = r.findings.map((f) => f.code).toSet();
      expect(codes, contains('URGENCY'));
      expect(
        codes.intersection({'BANK_IMPERSONATION', 'URL_BRAND_LOOKALIKE'}),
        isNotEmpty,
      );
    });

    test('changed bank details → payment redirection flagged', () {
      final r = engine.analyze(DemoScenarios.invoiceBankChange.toInput());
      final codes = r.findings.map((f) => f.code).toSet();
      expect(codes, contains('PAYMENT_REDIRECTION'));
      expect(r.suspectedCategories, contains(ScamCategory.paymentRedirection));
      expect(_elevated, contains(r.riskLevel));
    });

    test('family impersonation → flagged with family indicator', () {
      final r = engine.analyze(DemoScenarios.familyImpersonation.toInput());
      final codes = r.findings.map((f) => f.code).toSet();
      expect(codes, contains('FAMILY_IMPERSONATION'));
      expect(_elevated, contains(r.riskLevel));
    });

    test('delivery scam → flagged with delivery/URL indicators', () {
      final r = engine.analyze(DemoScenarios.deliveryQr.toInput());
      final codes = r.findings.map((f) => f.code).toSet();
      expect(codes, contains('DELIVERY_FEE'));
      expect(_elevated, contains(r.riskLevel));
    });

    test(
      'legitimate message → low observed risk, no findings, no "safe" claim',
      () {
        final r = engine.analyze(DemoScenarios.legitimate.toInput());
        expect(r.riskLevel, RiskLevel.low);
        expect(r.findings, isEmpty);
        // It must never positively assert safety — only a "not a guarantee" caveat.
        expect(r.summary.toLowerCase(), contains('not a guarantee'));
      },
    );

    test('too-short input → inconclusive with a null index', () {
      final r = engine.analyze(DemoScenarios.inconclusive.toInput());
      expect(r.status, AnalysisStatus.inconclusive);
      expect(r.riskLevel, RiskLevel.inconclusive);
      expect(r.riskIndex, isNull);
    });
  });

  group('AnalysisEngine — evidence positions', () {
    test('match ranges fall within the analysed text', () {
      final r = engine.analyze(DemoScenarios.bankUrgency.toInput());
      final text = r.analysedText!;
      for (final f in r.findings) {
        for (final m in f.matches) {
          expect(m.start, inInclusiveRange(0, text.length));
          expect(m.end, inInclusiveRange(m.start, text.length));
        }
      }
    });
  });

  group('AnalysisResult — JSON contract', () {
    test('toJson/fromJson round-trips the assessment', () {
      final r = engine.analyze(DemoScenarios.bankUrgency.toInput());
      final restored = AnalysisResult.fromJson(r.toJson());
      expect(restored.riskLevel, r.riskLevel);
      expect(restored.riskIndex, r.riskIndex);
      expect(restored.findings.length, r.findings.length);
      expect(restored.suspectedCategories, r.suspectedCategories);
      expect(restored.scoreVersion, r.scoreVersion);
    });
  });
}
