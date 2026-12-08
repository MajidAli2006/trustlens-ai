import 'package:detection/detection.dart';

/// A URL located in the analysed text, with its parsed parts.
class ExtractedUrl {
  ExtractedUrl({
    required this.raw,
    required this.start,
    required this.end,
    required this.host,
    required this.scheme,
  });

  final String raw;
  final int start;
  final int end;
  final String host;
  final String scheme;

  EvidenceMatch get match => EvidenceMatch(start: start, end: end);

  bool get isIpHost =>
      RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(host) ||
      host.contains(':') &&
          RegExp(r'^[0-9a-f:]+$', caseSensitive: false).hasMatch(host);

  bool get hasPunycode => host.contains('xn--');

  /// Non-ASCII characters in the host can be used for homograph attacks.
  bool get hasNonAscii => host.runes.any((r) => r > 127);

  String get registrableDomain {
    final parts = host.split('.');
    if (parts.length <= 2) return host;
    final lastTwo = parts.sublist(parts.length - 2).join('.');
    if (_multiLabelSuffixes.contains(lastTwo) && parts.length >= 3) {
      return parts.sublist(parts.length - 3).join('.');
    }
    return lastTwo;
  }

  String get tld {
    final parts = host.split('.');
    return parts.isEmpty ? '' : parts.last;
  }

  /// Host labels, split on dots and hyphens, so a brand is matched as a whole
  /// label (`barclays` in `barclays-secure.top`) rather than as a loose
  /// substring (which would match `gov` inside `governor.com`).
  Set<String> get labels =>
      host.split(RegExp(r'[.\-]')).where((l) => l.isNotEmpty).toSet();
}

/// Multi-label public suffixes, so the registrable domain of `barclays.co.uk`
/// is `barclays.co.uk` rather than `co.uk`. Offline and curated (no network);
/// small and UK-centric to match the brand list. Not a full Public Suffix List.
const _multiLabelSuffixes = {
  'co.uk',
  'org.uk',
  'gov.uk',
  'ac.uk',
  'me.uk',
  'ltd.uk',
  'plc.uk',
  'net.uk',
  'sch.uk',
  'nhs.uk',
  'police.uk',
  'mod.uk',
  'com.au',
  'net.au',
  'org.au',
  'co.jp',
  'co.nz',
  'co.za',
  'com.br',
};

/// Static, offline URL inspection. Performs no network requests — it never
/// resolves, opens or follows any URL (SSRF-safe by construction). It only
/// reasons about the literal string.
class UrlAnalyzer {
  static final _urlPattern = RegExp(
    r'\b((?:https?://|www\.)[^\s<>()\[\]"]+)',
    caseSensitive: false,
  );

  static const _suspiciousTlds = {
    'zip',
    'mov',
    'top',
    'xyz',
    'link',
    'click',
    'country',
    'gq',
    'work',
    'review',
    'kim',
    'loan',
    'rest',
  };

  static const _shorteners = {
    'bit.ly',
    'tinyurl.com',
    't.co',
    'goo.gl',
    'ow.ly',
    'is.gd',
    'buff.ly',
    'rebrand.ly',
    'cutt.ly',
    'shorturl.at',
  };

  /// Well-known brands frequently impersonated, mapped to the official
  /// registrable domains each is allowed to appear on. A link mentioning the
  /// brand on any other registrable domain is flagged as a look-alike for
  /// independent verification — never to assert a site is genuine. The official
  /// set includes a brand's real alternates so genuine sites are not flagged.
  static const _brandDomains = {
    'hmrc': {'gov.uk'},
    'dvla': {'gov.uk'},
    'royalmail': {'royalmail.com'},
    'dpd': {'dpd.co.uk', 'dpd.com'},
    'evri': {'evri.com'},
    'paypal': {'paypal.com'},
    'netflix': {'netflix.com'},
    'amazon': {'amazon.co.uk', 'amazon.com'},
    'barclays': {'barclays.co.uk', 'barclays.com'},
    'natwest': {'natwest.com'},
    'hsbc': {'hsbc.co.uk', 'hsbc.com'},
    'lloyds': {'lloydsbank.com', 'lloyds.com'},
    'monzo': {'monzo.com'},
  };

  List<ExtractedUrl> extract(String text) {
    final urls = <ExtractedUrl>[];
    for (final m in _urlPattern.allMatches(text)) {
      final raw = m.group(1)!;
      final hasScheme = raw.toLowerCase().startsWith('http');
      final scheme = hasScheme ? raw.split('://').first.toLowerCase() : 'http';
      var rest = hasScheme ? raw.split('://').last : raw;
      if (rest.toLowerCase().startsWith('www.')) rest = rest.substring(4);
      final host = rest.split(RegExp(r'[/?#]')).first.toLowerCase();
      urls.add(
        ExtractedUrl(
          raw: raw,
          start: m.start,
          end: m.end,
          host: host,
          scheme: scheme,
        ),
      );
    }
    return urls;
  }

  List<Finding> analyze(String text) {
    final findings = <Finding>[];
    for (final url in extract(text)) {
      if (url.host.isEmpty) continue;

      if (url.isIpHost) {
        findings.add(
          Finding(
            code: 'URL_IP_ADDRESS',
            severity: FindingSeverity.high,
            evidence: url.raw,
            explanation:
                'The link points directly to a numeric IP address rather than a '
                'named domain. Legitimate organisations rarely do this.',
            source: DetectionSource.staticUrlAnalysis,
            category: ScamCategory.phishing,
            matches: [url.match],
          ),
        );
      }

      if (url.hasPunycode || url.hasNonAscii) {
        findings.add(
          Finding(
            code: 'URL_HOMOGRAPH',
            severity: FindingSeverity.high,
            evidence: url.raw,
            explanation:
                'The web address uses internationalised or Punycode characters '
                '(xn--), which can disguise a look-alike domain.',
            source: DetectionSource.staticUrlAnalysis,
            category: ScamCategory.phishing,
            matches: [url.match],
          ),
        );
      }

      if (_shorteners.contains(url.registrableDomain)) {
        findings.add(
          Finding(
            code: 'URL_SHORTENER',
            severity: FindingSeverity.medium,
            evidence: url.raw,
            explanation:
                'The link uses a URL shortener, so its true destination is '
                'hidden until opened.',
            source: DetectionSource.staticUrlAnalysis,
            category: ScamCategory.phishing,
            matches: [url.match],
          ),
        );
      }

      if (_suspiciousTlds.contains(url.tld)) {
        findings.add(
          Finding(
            code: 'URL_SUSPICIOUS_TLD',
            severity: FindingSeverity.low,
            evidence: url.raw,
            explanation:
                'The domain ends in ".${url.tld}", a top-level domain commonly '
                'abused in fraudulent campaigns.',
            source: DetectionSource.staticUrlAnalysis,
            matches: [url.match],
          ),
        );
      }

      _checkBrandLookalike(url, findings);
    }
    return findings;
  }

  void _checkBrandLookalike(ExtractedUrl url, List<Finding> findings) {
    final labels = url.labels;
    for (final entry in _brandDomains.entries) {
      final brand = entry.key;
      final officials = entry.value;
      if (labels.contains(brand) &&
          !officials.contains(url.registrableDomain)) {
        findings.add(
          Finding(
            code: 'URL_BRAND_LOOKALIKE',
            severity: FindingSeverity.high,
            evidence: url.raw,
            explanation:
                'The address mentions "$brand" but its registrable domain is '
                '"${url.registrableDomain}", not the official "${officials.first}". '
                'This is a common impersonation technique.',
            source: DetectionSource.staticUrlAnalysis,
            category: ScamCategory.bankImpersonation,
            matches: [url.match],
          ),
        );
        return;
      }
    }
  }
}
