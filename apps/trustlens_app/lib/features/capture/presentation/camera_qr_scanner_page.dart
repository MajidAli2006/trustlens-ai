import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Full-screen live camera QR scanner. Pops with the first decoded payload, or
/// null if dismissed. The payload is untrusted data: the caller prefills it for
/// review; it is never opened or followed.
///
/// Deliberate exception to the "no raw colours in features" rule: the overlay
/// sits on top of a live camera feed, not an app surface, so its scrim and
/// reticle are fixed black/white regardless of the active theme rather than
/// semantic `context.trust` tokens.
class CameraQrScannerPage extends StatefulWidget {
  const CameraQrScannerPage({super.key});

  @override
  State<CameraQrScannerPage> createState() => _CameraQrScannerPageState();
}

class _CameraQrScannerPageState extends State<CameraQrScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    String? payload;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value != null && value.isNotEmpty) {
        payload = value;
        break;
      }
    }
    if (payload == null) return;

    _handled = true;
    Navigator.of(context).pop(payload);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan a QR code'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [_TorchButton(controller: _controller)],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) =>
                _CameraError(message: error.errorDetails?.message),
          ),
          const _Viewfinder(),
          const Positioned(
            left: DsSpacing.lg,
            right: DsSpacing.lg,
            bottom: DsSpacing.xxl,
            child: _Guidance(),
          ),
        ],
      ),
    );
  }
}

/// Torch toggle that mirrors the camera's live torch state, and hides itself on
/// devices without a torch.
class _TorchButton extends StatelessWidget {
  const _TorchButton({required this.controller});

  final MobileScannerController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MobileScannerState>(
      valueListenable: controller,
      builder: (context, state, _) {
        final torch = state.torchState;
        if (torch == TorchState.unavailable) {
          return const SizedBox.shrink();
        }
        final isOn = torch == TorchState.on;
        return IconButton(
          tooltip: isOn ? 'Turn torch off' : 'Turn torch on',
          isSelected: isOn,
          onPressed: controller.toggleTorch,
          icon: const Icon(Icons.flashlight_off_outlined),
          selectedIcon: const Icon(Icons.flashlight_on),
        );
      },
    );
  }
}

/// Centred viewfinder to aim the code into.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 240,
        height: 240,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white70, width: 2),
          borderRadius: BorderRadius.circular(DsRadii.lg),
        ),
      ),
    );
  }
}

class _Guidance extends StatelessWidget {
  const _Guidance();

  static const _text =
      'Point the camera at a QR code. TrustLens reads it and lets you review '
      'the content; it never opens the link.';

  @override
  Widget build(BuildContext context) {
    // A scrim keeps the guidance legible over any camera background.
    return Semantics(
      label: _text,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(DsRadii.md),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DsSpacing.lg,
            vertical: DsSpacing.md,
          ),
          child: Text(
            _text,
            textAlign: TextAlign.center,
            style: context.texts.bodyMedium?.copyWith(color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DsSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_outlined, color: Colors.white70),
            const SizedBox(height: DsSpacing.md),
            Text(
              message?.isNotEmpty == true
                  ? message!
                  : 'The camera could not be started. Check camera permission, '
                        'or scan a QR-code image instead.',
              textAlign: TextAlign.center,
              style: context.texts.bodyMedium?.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
