import 'package:flutter/material.dart';

/// Visual severity tones used by risk indicators, evidence cards and status
/// chips. This is a *presentation* concept: feature code maps its domain risk
/// level onto a [RiskTone], keeping the design system free of domain knowledge.
///
/// Every tone is paired with an [icon] and a human label so status is never
/// conveyed by colour alone (WCAG 1.4.1).
enum RiskTone {
  low(label: 'Low observed risk', icon: Icons.verified_user_outlined),
  caution(label: 'Caution advised', icon: Icons.info_outline),
  high(label: 'High risk', icon: Icons.warning_amber_rounded),
  critical(label: 'Critical risk', icon: Icons.dangerous_outlined),
  inconclusive(label: 'Inconclusive', icon: Icons.help_outline),
  neutral(label: 'Informational', icon: Icons.circle_outlined);

  const RiskTone({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
