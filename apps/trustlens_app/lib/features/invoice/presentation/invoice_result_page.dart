import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../analysis/presentation/risk_view.dart';
import '../domain/models/invoice_verification_result.dart';
import 'widgets/comparison_table.dart';

/// The invoice result screen. Leads with the risk gauge and, when a supplier
/// matched, the field-by-field payment-details comparison that makes a changed
/// bank account easy to spot.
class InvoiceResultPage extends StatefulWidget {
  const InvoiceResultPage({required this.result, this.title, super.key});

  final InvoiceVerificationResult result;
  final String? title;

  @override
  State<InvoiceResultPage> createState() => _InvoiceResultPageState();
}

class _InvoiceResultPageState extends State<InvoiceResultPage> {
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
      appBar: AppBar(title: Text(title ?? 'Invoice check')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ContentColumn(
            maxWidth: 820,
            padding: const EdgeInsets.all(DsSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RiskHero(result: result),
                if (result.hasBankDetailChange) ...[
                  const SizedBox(height: DsSpacing.lg),
                  InfoBanner(
                    tone: RiskTone.critical,
                    icon: Icons.report_gmailerrorred_outlined,
                    title: 'Bank details differ from your records',
                    message:
                        'Do not pay using the account on this invoice until you '
                        'have confirmed the change by phone, using a number you '
                        'already hold for the supplier.',
                  ),
                ],
                const SizedBox(height: DsSpacing.lg),
                InfoBanner(
                  title: 'Decision support, not a verdict',
                  message:
                      'TrustLens compares this invoice to your directory and '
                      'highlights risk. It cannot confirm the invoice is genuine '
                      '— the final decision is yours.',
                ),
                if (result.matchedSupplier != null) ...[
                  const SizedBox(height: DsSpacing.xl),
                  _SectionHeader('Payment details comparison'),
                  const SizedBox(height: DsSpacing.md),
                  ComparisonTable(
                    comparisons: result.comparisons,
                    supplierName: result.matchedSupplier!.name,
                    supplierNote: result.matchedSupplier!.note,
                  ),
                ],
                const SizedBox(height: DsSpacing.xl),
                _SectionHeader('Extracted invoice details'),
                const SizedBox(height: DsSpacing.md),
                _ExtractedDetails(result: result),
                if (result.findings.isNotEmpty) ...[
                  const SizedBox(height: DsSpacing.xl),
                  _SectionHeader('What we found (${result.findings.length})'),
                  const SizedBox(height: DsSpacing.md),
                  for (final f in result.findings) ...[
                    EvidenceCard(
                      tone: f.severity.tone,
                      severityLabel: f.severity.label,
                      title: f.code,
                      explanation: f.explanation,
                      sourceLabel: f.source.label,
                      evidence: f.evidence,
                    ),
                    const SizedBox(height: DsSpacing.md),
                  ],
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
}

class _RiskHero extends StatelessWidget {
  const _RiskHero({required this.result});
  final InvoiceVerificationResult result;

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

class _ExtractedDetails extends StatelessWidget {
  const _ExtractedDetails({required this.result});
  final InvoiceVerificationResult result;

  @override
  Widget build(BuildContext context) {
    final inv = result.invoice;
    final rows = <(String, String?)>[
      ('Supplier', inv.supplierName),
      ('Invoice number', inv.invoiceNumber),
      ('Amount', inv.amountText),
      ('Sender', inv.contactEmail),
      ('Sort code', inv.bankDetails.sortCode),
      ('Account number', inv.bankDetails.accountNumber),
      ('IBAN', inv.bankDetails.iban),
    ].where((r) => r.$2 != null).toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpacing.xxs),
              child: _DetailLine(label: r.$1, value: r.$2!),
            ),
          if (rows.isEmpty)
            Text(
              'No structured fields could be read from this text.',
              style: context.texts.bodyMedium?.copyWith(
                color: context.trust.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: context.texts.labelMedium?.copyWith(color: t.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: context.texts.bodyMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _VerificationList extends StatelessWidget {
  const _VerificationList({required this.result});
  final InvoiceVerificationResult result;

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
  final InvoiceVerificationResult result;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return AppCard(
      background: t.surfaceVariant,
      elevation: CardElevation.flat,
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
  final InvoiceVerificationResult result;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final when = DateFormat(
      'd MMM yyyy, HH:mm',
    ).format(result.createdAt.toLocal());
    return Row(
      children: [
        Icon(Icons.verified_outlined, size: 14, color: t.textMuted),
        const SizedBox(width: DsSpacing.xs),
        Expanded(
          child: Text(
            'Checked $when · deterministic on-device verification '
            '(${result.scoreVersion})',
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
