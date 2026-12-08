import '../analysis/domain/engine/analysis_engine.dart';
import '../analysis/domain/models/analysis_record.dart';
import '../analysis/domain/models/scan_enums.dart';
import '../analysis/domain/models/scan_input.dart';

/// A ready-made, synthetic example a recruiter or client can run instantly.
///
/// The [content] is crafted test data (never a real victim's message and never
/// a live malicious link). Running it through the real [AnalysisEngine]
/// produces a genuine, non-hardcoded assessment — the demo exercises the actual
/// pipeline rather than showing a canned screenshot.
class DemoScenario {
  const DemoScenario({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.inputType,
    required this.content,
    required this.expectation,
  });

  final String id;
  final String title;
  final String subtitle;
  final ScanInputType inputType;
  final String content;

  /// A short note on what the scenario is designed to demonstrate.
  final String expectation;

  ScanInput toInput() => ScanInput(type: inputType, content: content);
}

abstract final class DemoScenarios {
  static const bankUrgency = DemoScenario(
    id: 'bank_urgency',
    title: 'Suspicious bank message',
    subtitle: 'Urgency, account threat and an unverified look-alike link',
    inputType: ScanInputType.sms,
    content:
        'HSBC: We have detected unusual activity on your account. Your account '
        'will be suspended within 30 minutes unless you verify your account '
        'now. Confirm your identity here: http://hsbc-secure-verify.top/login',
    expectation:
        'Expected: high or critical risk — bank impersonation, '
        'urgency and a look-alike domain.',
  );

  static const deliveryQr = DemoScenario(
    id: 'delivery_qr',
    title: 'Fake delivery notification',
    subtitle: 'A "redelivery fee" and a QR code link on an odd domain',
    inputType: ScanInputType.sms,
    content:
        'ROYAL MAIL: Your parcel is waiting. We were unable to deliver your '
        'package due to an unpaid shipping fee of £1.99. Reschedule your '
        'delivery and pay the fee here: https://royalmail-redelivery.xyz/pay '
        'or scan the QR code in this message.',
    expectation:
        'Expected: elevated risk — delivery-fee lure and a '
        'suspicious domain.',
  );

  static const invoiceBankChange = DemoScenario(
    id: 'invoice_bank_change',
    title: 'Supplier invoice — changed bank details',
    subtitle: 'An invoice email asking you to pay a new account urgently',
    inputType: ScanInputType.email,
    content:
        'Hi, please find attached invoice INV-20418 for £4,250 for the March '
        'work. Please note our bank details have changed — please use the new '
        'account for this payment: sort code 20-00-00, account 55512345. '
        'Payment is due immediately to avoid disruption.',
    expectation:
        'Expected: high risk — payment-redirection pattern. Best '
        'reviewed with the invoice verification tool.',
  );

  static const familyImpersonation = DemoScenario(
    id: 'family_impersonation',
    title: 'Family member in trouble',
    subtitle: 'A "new number" message asking for urgent money and secrecy',
    inputType: ScanInputType.messaging,
    content:
        'Hi mum it\'s me, I lost my phone so this is my new number. I\'m in a '
        'bit of trouble and need money urgently — can you send £350 to this '
        'account today? Please don\'t tell anyone, I\'ll explain later.',
    expectation:
        'Expected: high or critical risk — family impersonation with '
        'urgency, an unusual payment request and secrecy.',
  );

  static const legitimate = DemoScenario(
    id: 'legitimate_message',
    title: 'An ordinary message',
    subtitle: 'A genuine, low-risk note with no fraud indicators',
    inputType: ScanInputType.messaging,
    content:
        'Hi Sam, thanks so much for coming to the team lunch yesterday — it was '
        'lovely to catch up. I\'ve shared the photos in the group album. See '
        'you at the office on Monday!',
    expectation:
        'Expected: low observed risk — no indicators (not a guarantee '
        'of safety).',
  );

  static const inconclusive = DemoScenario(
    id: 'inconclusive',
    title: 'Not enough to go on',
    subtitle: 'A very short message with insufficient evidence',
    inputType: ScanInputType.sms,
    content: 'Call me',
    expectation: 'Expected: inconclusive — too little information to assess.',
  );

  static const all = <DemoScenario>[
    bankUrgency,
    deliveryQr,
    invoiceBankChange,
    familyImpersonation,
    legitimate,
    inconclusive,
  ];

  /// Builds seed history so the dashboard is populated on first launch. These
  /// records are produced by the real engine and flagged [AnalysisRecord.isDemo]
  /// so the UI can label them as demonstration data.
  static List<AnalysisRecord> seedRecords(AnalysisEngine engine) {
    const seeds = [bankUrgency, invoiceBankChange, legitimate];
    return [
      for (final s in seeds)
        AnalysisRecord(
          input: s.toInput(),
          result: engine.analyze(s.toInput()),
          title: s.title,
          isDemo: true,
        ),
    ];
  }
}
