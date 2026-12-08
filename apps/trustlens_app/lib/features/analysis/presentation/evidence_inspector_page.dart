import 'package:design_system/design_system.dart';
import 'package:detection/detection.dart';
import 'package:flutter/material.dart';

import '../domain/models/analysis_result.dart';
import 'risk_view.dart';
import 'widgets/highlighted_text.dart';

/// The visual evidence inspector: shows the analysed text with a selected
/// finding's suspicious regions highlighted. When a finding has no positional
/// matches (e.g. an OCR-only region), its extracted evidence is shown in a
/// panel instead of inventing a highlight.
class EvidenceInspectorPage extends StatefulWidget {
  const EvidenceInspectorPage({
    required this.result,
    this.initialFindingIndex = -1,
    super.key,
  });

  final AnalysisResult result;

  /// -1 means "all findings".
  final int initialFindingIndex;

  @override
  State<EvidenceInspectorPage> createState() => _EvidenceInspectorPageState();
}

class _EvidenceInspectorPageState extends State<EvidenceInspectorPage> {
  late int _selected = widget.initialFindingIndex;

  List<Finding> get _findings => widget.result.findings;

  List<EvidenceMatch> get _activeHighlights {
    if (_selected < 0) {
      return [for (final f in _findings) ...f.matches];
    }
    return _findings[_selected].matches;
  }

  RiskTone get _activeTone {
    if (_selected < 0) return widget.result.riskLevel.tone;
    return _findings[_selected].severity.tone;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final text = widget.result.analysedText ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Evidence inspector')),
      body: ResponsiveBuilder(
        builder: (context, size) {
          final textPanel = _TextPanel(
            text: text,
            highlights: _activeHighlights,
            tone: _activeTone,
          );
          final selector = _FindingSelector(
            findings: _findings,
            selected: _selected,
            onSelect: (i) => setState(() => _selected = i),
          );

          if (size.hasSidebar) {
            return Padding(
              padding: const EdgeInsets.all(DsSpacing.xl),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: SingleChildScrollView(child: textPanel),
                  ),
                  const SizedBox(width: DsSpacing.xl),
                  Expanded(
                    flex: 2,
                    child: SingleChildScrollView(child: selector),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(DsSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                selector,
                const SizedBox(height: DsSpacing.lg),
                textPanel,
              ],
            ),
          );
        },
      ),
      backgroundColor: t.canvas,
    );
  }
}

class _TextPanel extends StatelessWidget {
  const _TextPanel({
    required this.text,
    required this.highlights,
    required this.tone,
  });

  final String text;
  final List<EvidenceMatch> highlights;
  final RiskTone tone;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return AppCard(
      padding: const EdgeInsets.all(DsSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.document_scanner_outlined,
                size: 18,
                color: t.textMuted,
              ),
              const SizedBox(width: DsSpacing.sm),
              Text('Submitted content', style: context.texts.titleSmall),
            ],
          ),
          const SizedBox(height: DsSpacing.md),
          if (text.isEmpty)
            Text(
              'The original content is not available.',
              style: context.texts.bodyMedium?.copyWith(color: t.textMuted),
            )
          else if (highlights.isEmpty)
            _NoHighlight(text: text)
          else
            HighlightedText(
              text: text,
              highlights: highlights,
              tone: tone,
              semanticsLabel:
                  'Submitted content with ${highlights.length} highlighted '
                  'suspicious region(s).',
            ),
        ],
      ),
    );
  }
}

class _NoHighlight extends StatelessWidget {
  const _NoHighlight({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InfoBanner(
          message:
              'This finding has no highlighted position in the text; its '
              'extracted evidence is shown below.',
        ),
        const SizedBox(height: DsSpacing.md),
        SelectableText(
          text,
          style: context.texts.bodyLarge?.copyWith(
            color: t.textPrimary,
            height: 1.6,
          ),
        ),
      ],
    );
  }
}

class _FindingSelector extends StatelessWidget {
  const _FindingSelector({
    required this.findings,
    required this.selected,
    required this.onSelect,
  });

  final List<Finding> findings;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Findings', style: context.texts.titleSmall),
        const SizedBox(height: DsSpacing.sm),
        Wrap(
          spacing: DsSpacing.sm,
          runSpacing: DsSpacing.sm,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: selected < 0,
              onSelected: (_) => onSelect(-1),
            ),
            for (var i = 0; i < findings.length; i++)
              ChoiceChip(
                label: Text(findings[i].code),
                selected: selected == i,
                onSelected: (_) => onSelect(i),
              ),
          ],
        ),
        const SizedBox(height: DsSpacing.lg),
        if (selected >= 0 && selected < findings.length)
          EvidenceCard(
            tone: findings[selected].severity.tone,
            severityLabel: findings[selected].severity.label,
            title: findings[selected].code,
            explanation: findings[selected].explanation,
            sourceLabel: findings[selected].source.label,
            evidence: findings[selected].evidence,
          )
        else
          InfoBanner(
            message:
                'Showing every highlighted region. Select a finding to '
                'focus on its evidence.',
          ),
      ],
    );
  }
}
