import 'detection_enums.dart';
import 'finding.dart';
import 'verification_step.dart';

/// Builds a curated, deterministic set of independent verification actions from
/// the findings. These are guidance the user performs themselves; TrustLens
/// never contacts a bank, authority or any third party automatically.
abstract final class VerificationCatalog {
  /// The baseline step that applies whenever anything suspicious is found (and
  /// to inconclusive results): verify through a channel you source yourself.
  static const independent = VerificationStep(
    id: 'verify_independently',
    description:
        'Contact the organisation using a number or website you find '
        'yourself (e.g. the number on your bank card), not the details in this '
        'message.',
  );

  static const _dontClick = VerificationStep(
    id: 'do_not_click',
    description:
        'Do not tap any links or scan any QR codes in the message until you '
        'have verified it independently.',
  );

  static const _byCode = <String, VerificationStep>{
    'OTP_REQUEST': VerificationStep(
      id: 'never_share_otp',
      description:
          'Never share a one-time passcode. No genuine bank or company will '
          'ask you to read one out or type it into a link.',
    ),
    'PAYMENT_REDIRECTION': VerificationStep(
      id: 'confirm_bank_change',
      description:
          'Call the supplier on a previously known number to confirm any change '
          'of bank details before paying. Treat changed details as unverified.',
    ),
    'REMOTE_ACCESS': VerificationStep(
      id: 'no_remote_software',
      description:
          'Do not install any remote-access or "support" software. Hang up and '
          'contact the company through an official channel.',
    ),
    'UNUSUAL_PAYMENT': VerificationStep(
      id: 'question_payment_method',
      description:
          'Be very cautious of gift cards, cryptocurrency or wire transfers — '
          'these are chosen by fraudsters because they are hard to reverse.',
    ),
    'FAMILY_IMPERSONATION': VerificationStep(
      id: 'call_known_number',
      description:
          'Call your relative on their existing, saved number — or ask a '
          'question only they could answer — before sending anything.',
    ),
  };

  static const _urlCheck = VerificationStep(
    id: 'inspect_url',
    description:
        'Check the web address carefully for look-alike spellings and unexpected '
        'domains. When in doubt, type the official address in yourself.',
  );

  static List<VerificationStep> build(List<Finding> findings) {
    final steps = <String, VerificationStep>{};
    final hasUrlFinding = findings.any(
      (f) => f.source == DetectionSource.staticUrlAnalysis,
    );

    if (findings.isNotEmpty) {
      steps[independent.id] = independent;
      steps[_dontClick.id] = _dontClick;
    }
    if (hasUrlFinding) steps[_urlCheck.id] = _urlCheck;

    for (final f in findings) {
      final step = _byCode[f.code];
      if (step != null) steps[step.id] = step;
    }
    return steps.values.toList(growable: false);
  }
}
