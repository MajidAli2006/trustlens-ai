import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../domain/models/field_comparison.dart';

/// The signature invoice widget: a field-by-field comparison of the supplier on
/// file against the incoming invoice. A changed bank field is rendered in the
/// critical tone — the single most important thing this screen surfaces.
class ComparisonTable extends StatelessWidget {
  const ComparisonTable({
    required this.comparisons,
    required this.supplierName,
    this.supplierNote,
    super.key,
  });

  final List<FieldComparison> comparisons;
  final String supplierName;
  final String? supplierNote;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user_outlined, size: 20, color: t.accent),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Checked against your directory',
                      style: context.texts.labelSmall?.copyWith(
                        color: t.textMuted,
                      ),
                    ),
                    Text(supplierName, style: context.texts.titleSmall),
                  ],
                ),
              ),
            ],
          ),
          if (supplierNote != null) ...[
            const SizedBox(height: DsSpacing.xs),
            Text(
              supplierNote!,
              style: context.texts.bodySmall?.copyWith(color: t.textMuted),
            ),
          ],
          const SizedBox(height: DsSpacing.md),
          for (final c in comparisons)
            Padding(
              padding: const EdgeInsets.only(bottom: DsSpacing.sm),
              child: _ComparisonRow(comparison: c),
            ),
        ],
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({required this.comparison});
  final FieldComparison comparison;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final tone = _tone(comparison);
    final fg = t.riskForeground(tone);
    final bg = t.riskBackground(tone);
    final emphasiseInvoice = comparison.status == ComparisonStatus.changed;

    return Container(
      padding: const EdgeInsets.all(DsSpacing.md),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(DsRadii.md),
        border: Border(left: BorderSide(color: fg, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(comparison.label, style: context.texts.titleSmall),
              ),
              _StatusPill(status: comparison.status, fg: fg, icon: _icon(tone)),
            ],
          ),
          const SizedBox(height: DsSpacing.sm),
          _ValueLine(label: 'On file', value: comparison.onFile),
          const SizedBox(height: DsSpacing.xxs),
          _ValueLine(
            label: 'On this invoice',
            value: comparison.onInvoice,
            color: emphasiseInvoice ? fg : null,
            bold: emphasiseInvoice,
          ),
        ],
      ),
    );
  }

  RiskTone _tone(FieldComparison c) => switch (c.status) {
    ComparisonStatus.match => RiskTone.low,
    ComparisonStatus.changed =>
      c.isBankField ? RiskTone.critical : RiskTone.caution,
    ComparisonStatus.newOnInvoice => RiskTone.caution,
    ComparisonStatus.missingOnInvoice => RiskTone.inconclusive,
  };

  IconData _icon(RiskTone tone) => switch (tone) {
    RiskTone.low => Icons.check_circle_outline,
    RiskTone.critical => Icons.error_outline,
    RiskTone.caution => Icons.warning_amber_rounded,
    _ => Icons.remove_circle_outline,
  };
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.status,
    required this.fg,
    required this.icon,
  });
  final ComparisonStatus status;
  final Color fg;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DsSpacing.sm,
        vertical: DsSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(DsRadii.pill),
        border: Border.all(color: fg.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: DsSpacing.xxs),
          Text(
            status.label,
            style: context.texts.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ValueLine extends StatelessWidget {
  const _ValueLine({
    required this.label,
    this.value,
    this.color,
    this.bold = false,
  });
  final String label;
  final String? value;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: context.texts.labelSmall?.copyWith(color: t.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value ?? '—',
            style: context.texts.bodyMedium?.copyWith(
              color: color ?? t.textPrimary,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
