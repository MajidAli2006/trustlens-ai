import 'package:design_system/design_system.dart';
import 'package:detection/detection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../domain/models/analysis_result.dart';
import 'evidence_inspector_page.dart';
import 'risk_view.dart';

/// The scan result screen. Presents the risk index, a plain summary, the
/// supporting findings (each with evidence and source), independent
/// verification steps, and the limitations of the assessment.
class AnalysisResultPage extends StatefulWidget {
  const AnalysisResultPage({required this.result, this.title, super.key});

  final AnalysisResult result;
  final String? title;

  @override
  State<AnalysisResultPage> createState() => _AnalysisResultPageState();
}

class _AnalysisResultPageState extends State<AnalysisResultPage> {
  @override
  void initState() {
    super.initState();
    // A single tactile pulse when a high or critical outcome lands, so the
    // result registers physically as well as visually.
    final tone = widget.result.riskLevel.tone;
    if (tone == RiskTone.high || tone == RiskTone.critical) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) HapticFeedback.mediumImpact();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final result = widget.result;
    final title = widget.title;
    return Scaffold(
      backgroundColor: t.canvas,
      appBar: AppBar(title: Text(title ?? 'Risk assessment')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ContentColumn(
            maxWidth: 820,
            padding: const EdgeInsets.all(DsSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RiskHero(result: result),
                const SizedBox(height: DsSpacing.lg),
                InfoBanner(
                  title: 'Decision support, not a verdict',
                  message:
                      'TrustLens helps you spot risk and verify independently. '
                      'It cannot confirm who really sent this. The final '
                      'decision is yours.',
                ),
                if (result.suspectedCategories.isNotEmpty) ...[
                  const SizedBox(height: DsSpacing.xl),
                  _SectionHeader('Suspected categories'),
                  const SizedBox(height: DsSpacing.md),
                  Wrap(
                    spacing: DsSpacing.sm,
                    runSpacing: DsSpacing.sm,
                    children: [
                      for (final c in result.suspectedCategories)
                        StatusChip(label: c.label, icon: Icons.label_outline),
                    ],
                  ),
                ],
                if (result.findings.isNotEmpty) ...[
                  const SizedBox(height: DsSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: _SectionHeader(
                          'What we found (${result.findings.length})',
                        ),
                      ),
                      if (result.analysedText != null)
                        TextButton.icon(
                          onPressed: () => _openInspector(context, -1),
                          icon: const Icon(
                            Icons.highlight_alt_outlined,
                            size: 18,
                          ),
                          label: const Text('Inspect evidence'),
                        ),
                    ],
                  ),
                  const SizedBox(height: DsSpacing.md),
                  for (var i = 0; i < result.findings.length; i++) ...[
                    EvidenceCard(
                      tone: result.findings[i].severity.tone,
                      severityLabel: result.findings[i].severity.label,
                      title: result.findings[i].code,
                      explanation: result.findings[i].explanation,
                      sourceLabel: result.findings[i].source.label,
                      evidence: result.findings[i].evidence,
                      onTap: result.analysedText == null
                          ? null
                          : () => _openInspector(context, i),
                    ),
                    const SizedBox(height: DsSpacing.md),
                  ],
                ] else if (result.status != AnalysisStatus.inconclusive) ...[
                  const SizedBox(height: DsSpacing.xl),
                  _SectionHeader('What we found'),
                  const SizedBox(height: DsSpacing.md),
                  InfoBanner(
                    tone: RiskTone.low,
                    message:
                        'No specific risk indicators were detected. This is not '
                        'a guarantee that the content is safe — stay alert.',
                  ),
                ],
                if (result.verificationSteps.isNotEmpty) ...[
                  const SizedBox(height: DsSpacing.xl),
                  _SectionHeader('How to check it yourself'),
                  const SizedBox(height: DsSpacing.md),
                  _VerificationList(result: result),
                ],
                const SizedBox(height: DsSpacing.xl),
                _SectionHeader('Limitations'),
                const SizedBox(height: DsSpacing.md),
                _Limitations(result: result),
                const SizedBox(height: DsSpacing.xl),
                _Provenance(result: result),
                const SizedBox(height: DsSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openInspector(BuildContext context, int findingIndex) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EvidenceInspectorPage(
          result: widget.result,
          initialFindingIndex: findingIndex,
        ),
      ),
    );
  }
}

class _RiskHero extends StatelessWidget {
  const _RiskHero({required this.result});
  final AnalysisResult result;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final tone = result.riskLevel.tone;
    final toneFg = t.riskForeground(tone);

    final meter = SizedBox(
      width: 184,
      height: 184,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft tone-coloured halo behind the gauge.
          Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: DsShadows.glow(toneFg, opacity: 0.26),
            ),
          ),
          RiskMeter(
            tone: tone,
            levelLabel: result.riskLevel.label,
            index: result.riskIndex,
          ),
        ],
      ),
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        RiskBadge(tone: tone, label: result.riskLevel.label),
        const SizedBox(height: DsSpacing.md),
        Text(
          result.summary,
          style: context.texts.titleLarge?.copyWith(height: 1.3),
        ),
        const SizedBox(height: DsSpacing.sm),
        Text(
          result.riskIndex == null
              ? 'No risk index (inconclusive) · ${result.scoreVersion}'
              : 'Transparent rules index · ${result.scoreVersion} · '
                    'not a probability of fraud',
          style: context.texts.labelSmall?.copyWith(color: t.textMuted),
        ),
      ],
    );

    final toneBg = t.riskBackground(tone);
    final radius = BorderRadius.circular(DsRadii.lg);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: t.border),
        boxShadow: DsShadows.raised(Theme.of(context).brightness),
        // A subtle tone-tinted wash at the top, fading into the surface —
        // reinforces the badge and gauge without relying on colour alone.
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(toneBg.withValues(alpha: 0.55), t.surface),
            t.surface,
          ],
          stops: const [0.0, 0.72],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DsSpacing.xl),
        child: ResponsiveBuilder(
          builder: (context, size) {
            if (size.isCompact) {
              return Column(
                children: [
                  Center(child: meter),
                  const SizedBox(height: DsSpacing.lg),
                  details,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                meter,
                const SizedBox(width: DsSpacing.xl),
                Expanded(child: details),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _VerificationList extends StatelessWidget {
  const _VerificationList({required this.result});
  final AnalysisResult result;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return AppCard(
      child: Column(
        children: [
          for (var i = 0; i < result.verificationSteps.length; i++) ...[
            if (i > 0) const Divider(height: DsSpacing.xl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: context.texts.labelMedium?.copyWith(
                      color: t.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: DsSpacing.md),
                Expanded(
                  child: Text(
                    result.verificationSteps[i].description,
                    style: context.texts.bodyMedium,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Limitations extends StatelessWidget {
  const _Limitations({required this.result});
  final AnalysisResult result;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return AppCard(
      background: t.surfaceVariant,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in result.limitations)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 16, color: t.textMuted),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: Text(
                      l,
                      style: context.texts.bodySmall?.copyWith(
                        color: t.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Provenance extends StatelessWidget {
  const _Provenance({required this.result});
  final AnalysisResult result;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final when = DateFormat(
      'd MMM yyyy, HH:mm',
    ).format(result.createdAt.toLocal());
    final providers = result.providerStatus
        .map((p) => '${p.name} (${p.status})')
        .join(', ');
    return Row(
      children: [
        Icon(Icons.verified_outlined, size: 14, color: t.textMuted),
        const SizedBox(width: DsSpacing.xs),
        Expanded(
          child: Text(
            'Analysed $when · ${providers.isEmpty ? 'local analysis' : providers}',
            style: context.texts.labelSmall?.copyWith(color: t.textMuted),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: context.texts.titleMedium);
}
