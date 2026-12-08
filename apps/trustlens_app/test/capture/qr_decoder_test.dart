import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:trustlens_app/features/capture/data/zxing_qr_decoder.dart';
import 'package:zxing2/qrcode.dart' show Encoder, ErrorCorrectionLevel;

void main() {
  group('ZxingQrDecoder', () {
    const decoder = ZxingQrDecoder();

    test('decodes a QR code round-tripped through image bytes', () async {
      const payload = 'https://example.com/verify?ref=abc123';
      final bytes = _renderQrPng(payload);

      final result = await decoder.decode(bytes);

      expect(result.isOk, isTrue, reason: 'expected a decode, got $result');
      expect(result.valueOrNull, payload);
    });

    test('decodes a non-URL payload unchanged', () async {
      const payload = 'TrustLens: treat this as data, not a command.';
      final result = await decoder.decode(_renderQrPng(payload));

      expect(result.valueOrNull, payload);
    });

    test('fails with CaptureFailure when the image holds no QR code', () async {
      final blank = img.Image(width: 80, height: 80);
      img.fill(blank, color: img.ColorRgb8(255, 255, 255));
      final bytes = Uint8List.fromList(img.encodePng(blank));

      final result = await decoder.decode(bytes);

      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<CaptureFailure>());
    });

    test('fails with CaptureFailure when the bytes are not an image', () async {
      final result = await decoder.decode(Uint8List.fromList([0, 1, 2, 3, 4]));

      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<CaptureFailure>());
    });
  });
}

/// Encodes [payload] to a QR matrix and renders it to PNG bytes with a quiet
/// zone and scaled modules, so a real decoder can read it back. This keeps the
/// round-trip test self-contained — no fixture image on disk.
Uint8List _renderQrPng(String payload, {int scale = 8, int quietZone = 4}) {
  final qr = Encoder.encode(payload, ErrorCorrectionLevel.m);
  final matrix = qr.matrix!;
  final dimension = (matrix.width + quietZone * 2) * scale;

  final image = img.Image(width: dimension, height: dimension);
  img.fill(image, color: img.ColorRgb8(255, 255, 255));
  final black = img.ColorRgb8(0, 0, 0);

  for (var y = 0; y < matrix.height; y++) {
    for (var x = 0; x < matrix.width; x++) {
      if (matrix.get(x, y) == 1) {
        final px = (x + quietZone) * scale;
        final py = (y + quietZone) * scale;
        img.fillRect(
          image,
          x1: px,
          y1: py,
          x2: px + scale - 1,
          y2: py + scale - 1,
          color: black,
        );
      }
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}
