import 'package:flutter_test/flutter_test.dart';
import 'package:trustlens_app/features/analysis/domain/engine/url_analyzer.dart';

void main() {
  final analyzer = UrlAnalyzer();

  List<String> codesFor(String url) =>
      analyzer.analyze(url).map((f) => f.code).toList();

  group('UrlAnalyzer brand look-alike', () {
    test(
      'does not flag genuine brand domains, including multi-label ccTLDs',
      () {
        const genuine = [
          'https://www.barclays.co.uk/login',
          'https://amazon.co.uk/orders',
          'https://www.hsbc.co.uk',
          'https://dpd.co.uk/track',
          'https://secure.barclays.co.uk/x',
          'https://paypal.com/signin',
          // A brand token as a loose substring must not match.
          'https://governor-example.com',
        ];
        for (final url in genuine) {
          expect(
            codesFor(url),
            isNot(contains('URL_BRAND_LOOKALIKE')),
            reason: url,
          );
        }
      },
    );

    test('flags look-alike domains that impersonate a brand', () {
      const lookalikes = [
        'https://hsbc-secure-verify.top/login',
        'https://barclays.secure-login.top',
        'https://amazon-refund.xyz',
        'http://paypal.account-verify.top',
      ];
      for (final url in lookalikes) {
        expect(codesFor(url), contains('URL_BRAND_LOOKALIKE'), reason: url);
      }
    });

    test('computes the registrable domain across public suffixes', () {
      final r = analyzer.extract('https://secure.barclays.co.uk/x').single;
      expect(r.registrableDomain, 'barclays.co.uk');
      final plain = analyzer.extract('https://foo.bar.example.com/').single;
      expect(plain.registrableDomain, 'example.com');
    });
  });

  group('UrlAnalyzer detection branches', () {
    test('flags a direct IP-address host', () {
      expect(codesFor('http://192.168.0.1/login'), contains('URL_IP_ADDRESS'));
    });

    test('flags a Punycode / internationalised host as a homograph risk', () {
      expect(codesFor('http://xn--pple-43d.com'), contains('URL_HOMOGRAPH'));
      // A non-ASCII (Cyrillic) look-alike host is caught too.
      expect(codesFor('https://аpple.com'), contains('URL_HOMOGRAPH'));
    });

    test('flags a known URL shortener', () {
      expect(codesFor('https://bit.ly/3xYz'), contains('URL_SHORTENER'));
    });

    test('flags a commonly-abused top-level domain', () {
      expect(
        codesFor('https://account-check.xyz/go'),
        contains('URL_SUSPICIOUS_TLD'),
      );
    });

    test('a plain, unremarkable link yields no findings', () {
      expect(
        analyzer.analyze('see https://example.com/help for details'),
        isEmpty,
      );
    });

    test(
      'bare domains without a scheme or www are not extracted (known scope)',
      () {
        // Documented limitation: extraction requires an http(s):// or www. prefix.
        expect(analyzer.extract('pay at evil-login.xyz now'), isEmpty);
      },
    );
  });
}
