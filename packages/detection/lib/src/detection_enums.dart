/// Shared assessment and detection enumerations. Each value carries its wire
/// name (the snake_case string used in the JSON API contract) and, where shown,
/// a human label. Pure Dart with no Flutter or design-system knowledge, so both
/// the analysis and invoice features depend on them.
library;

enum AnalysisStatus {
  queued('queued'),
  processing('processing'),
  completed('completed'),
  failed('failed'),
  inconclusive('inconclusive');

  const AnalysisStatus(this.wire);
  final String wire;

  static AnalysisStatus fromWire(String value) => values.firstWhere(
    (e) => e.wire == value,
    orElse: () => AnalysisStatus.failed,
  );
}

/// Overall explainable assessment state. Note there is deliberately no "safe"
/// value: the lowest level is "low observed risk".
enum RiskLevel {
  low('low', 'Low observed risk'),
  caution('caution', 'Caution advised'),
  high('high', 'High risk'),
  critical('critical', 'Critical risk'),
  inconclusive('inconclusive', 'Inconclusive');

  const RiskLevel(this.wire, this.label);
  final String wire;
  final String label;

  static RiskLevel fromWire(String value) => values.firstWhere(
    (e) => e.wire == value,
    orElse: () => RiskLevel.inconclusive,
  );
}

enum FindingSeverity {
  info('info', 'Info', 0),
  low('low', 'Low', 6),
  medium('medium', 'Medium', 14),
  high('high', 'High', 24),
  critical('critical', 'Critical', 36);

  const FindingSeverity(this.wire, this.label, this.weight);
  final String wire;
  final String label;

  /// Points this severity contributes to the rules-based risk index.
  /// Documented in docs/risk-scoring.md.
  final int weight;

  static FindingSeverity fromWire(String value) => values.firstWhere(
    (e) => e.wire == value,
    orElse: () => FindingSeverity.info,
  );
}

/// Where a finding came from. Keeping this explicit lets the UI distinguish
/// deterministic observations from model inferences and external look-ups.
enum DetectionSource {
  deterministicRule('deterministic_rule', 'Deterministic rule'),
  staticUrlAnalysis('static_url_analysis', 'Static URL analysis'),
  threatIntelligence('threat_intelligence', 'Threat intelligence'),
  llmReasoning('llm_reasoning', 'Model-based reasoning'),
  ocr('ocr', 'Text extraction (OCR)'),
  heuristic('heuristic', 'Heuristic');

  const DetectionSource(this.wire, this.label);
  final String wire;
  final String label;

  static DetectionSource fromWire(String value) => values.firstWhere(
    (e) => e.wire == value,
    orElse: () => DetectionSource.heuristic,
  );
}

enum ScamCategory {
  phishing('phishing', 'Phishing'),
  smishing('smishing', 'Smishing (SMS phishing)'),
  bankImpersonation('bank_impersonation', 'Bank impersonation'),
  governmentImpersonation(
    'government_impersonation',
    'Government impersonation',
  ),
  deliveryScam('delivery_scam', 'Delivery scam'),
  fakeJobOffer('fake_job_offer', 'Fake job offer'),
  recruitmentScam('recruitment_scam', 'Recruitment scam'),
  investmentScam('investment_scam', 'Investment scam'),
  romanceScam('romance_scam', 'Romance scam'),
  marketplaceScam('marketplace_scam', 'Marketplace scam'),
  rentalScam('rental_scam', 'Rental scam'),
  invoiceFraud('invoice_fraud', 'Invoice fraud'),
  paymentRedirection('payment_redirection', 'Payment redirection'),
  familyImpersonation('family_impersonation', 'Family impersonation'),
  credentialRequest('credential_request', 'Credential request'),
  otpRequest('otp_request', 'One-time passcode request'),
  remoteAccessRequest('remote_access_request', 'Remote-access request'),
  unusualPaymentMethod('unusual_payment_method', 'Unusual payment method'),
  urgencyPressure('urgency_pressure', 'Urgency and pressure');

  const ScamCategory(this.wire, this.label);
  final String wire;
  final String label;

  static ScamCategory fromWire(String value) => values.firstWhere(
    (e) => e.wire == value,
    orElse: () => ScamCategory.phishing,
  );
}
