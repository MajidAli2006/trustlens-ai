import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../analysis/domain/models/scan_enums.dart';

import '../../analysis/domain/repositories/analysis_repository.dart';
import '../../capture/data/qr_scanner.dart';
import '../../capture/data/text_scanner.dart';
import '../../capture/presentation/capture_source_sheet.dart';
import '../../demo/demo_scenarios.dart';
import 'cubit/scanner_cubit.dart';

/// Scam scanner: choose an input type, paste or capture content, and analyse
/// it. Content can be captured by decoding a QR code from an image (all
/// platforms) or reading text from a photo via OCR (mobile); both prefill the
/// field for review first.
class ScannerPage extends StatelessWidget {
  const ScannerPage({
    required this.repository,
    this.qrScanner,
    this.textScanner,
    super.key,
  });

  final AnalysisRepository repository;
  final QrScanner? qrScanner;
  final TextScanner? textScanner;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ScannerCubit(
        repository,
        qrScanner: qrScanner,
        textScanner: textScanner,
      ),
      child: const _ScannerView(),
    );
  }
}

class _ScannerView extends StatefulWidget {
  const _ScannerView();

  @override
  State<_ScannerView> createState() => _ScannerViewState();
}

class _ScannerViewState extends State<_ScannerView> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return BlocListener<ScannerCubit, ScannerState>(
      listenWhen: (p, c) => p.status != c.status || p.text != c.text,
      listener: (context, state) {
        if (_controller.text != state.text) {
          _controller.value = TextEditingValue(
            text: state.text,
            selection: TextSelection.collapsed(offset: state.text.length),
          );
        }
        if (state.status == ScannerStatus.success && state.resultId != null) {
          context.read<ScannerCubit>().acknowledge();
          context.push('/analysis/${state.resultId}');
        } else if (state.status == ScannerStatus.failure) {
          context.read<ScannerCubit>().acknowledge();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.failure?.message ?? 'Analysis failed.'),
            ),
          );
        }
      },
      child: SingleChildScrollView(
        child: ContentColumn(
          maxWidth: 820,
          padding: const EdgeInsets.all(DsSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Check something suspicious',
                style: context.texts.displaySmall,
              ),
              const SizedBox(height: DsSpacing.sm),
              Text(
                'Paste a message, email, letter or link. TrustLens explains what '
                'looks risky and how to verify it yourself.',
                style: context.texts.bodyLarge?.copyWith(
                  color: t.textSecondary,
                ),
              ),
              const SizedBox(height: DsSpacing.xl),
              const _InputTypeSelector(),
              const SizedBox(height: DsSpacing.lg),
              _InputField(controller: _controller),
              const SizedBox(height: DsSpacing.sm),
              const _CaptureRow(),
              const SizedBox(height: DsSpacing.md),
              const _AnalyzeBar(),
              const SizedBox(height: DsSpacing.xl),
              const _Examples(),
              const SizedBox(height: DsSpacing.xl),
              InfoBanner(
                message:
                    'Your content is analysed on-device in demo mode. TrustLens '
                    'never opens links or sends money, and treats everything you '
                    'submit as untrusted data.',
              ),
              const SizedBox(height: DsSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }
}

class _InputTypeSelector extends StatelessWidget {
  const _InputTypeSelector();

  static const _types = [
    ScanInputType.text,
    ScanInputType.sms,
    ScanInputType.messaging,
    ScanInputType.email,
    ScanInputType.url,
    ScanInputType.callDescription,
  ];

  @override
  Widget build(BuildContext context) {
    final selected = context.select((ScannerCubit c) => c.state.inputType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('What are you checking?', style: context.texts.titleSmall),
        const SizedBox(height: DsSpacing.sm),
        Wrap(
          spacing: DsSpacing.sm,
          runSpacing: DsSpacing.sm,
          children: [
            for (final type in _types)
              ChoiceChip(
                label: Text(type.label),
                selected: selected == type,
                onSelected: (_) =>
                    context.read<ScannerCubit>().setInputType(type),
              ),
          ],
        ),
      ],
    );
  }
}

class _InputField extends StatelessWidget {
  const _InputField({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      textField: true,
      label: 'Content to analyse',
      child: TextField(
        controller: controller,
        minLines: 6,
        maxLines: 14,
        textInputAction: TextInputAction.newline,
        onChanged: (v) => context.read<ScannerCubit>().setText(v),
        decoration: const InputDecoration(
          hintText:
              'Paste the message, email, letter text or link you want to check…',
          alignLabelWithHint: true,
        ),
      ),
    );
  }
}

/// Capture buttons that prefill the field for review: live camera QR, QR from
/// an image, and OCR. Each shows only where it is available (OCR is mobile).
class _CaptureRow extends StatelessWidget {
  const _CaptureRow();

  Future<void> _scanWithCamera(BuildContext context) async {
    final cubit = context.read<ScannerCubit>();
    final payload = await context.push<String>('/scan/camera');
    if (payload != null && payload.isNotEmpty) {
      cubit.applyCapturedText(payload, ScanInputType.qrCode);
    }
  }

  Future<void> _scanText(BuildContext context) async {
    final cubit = context.read<ScannerCubit>();
    final fromCamera = await showCaptureSourceSheet(context);
    if (fromCamera == null) return; // dismissed
    await cubit.scanText(fromCamera: fromCamera);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<ScannerCubit>();
    final state = cubit.state;
    final busy = state.isScanning || state.status == ScannerStatus.analyzing;

    return Wrap(
      spacing: DsSpacing.sm,
      runSpacing: DsSpacing.sm,
      children: [
        _CaptureButton(
          icon: Icons.photo_camera_outlined,
          idleLabel: 'Scan a QR code with the camera',
          enabled: !busy,
          onPressed: () => _scanWithCamera(context),
        ),
        if (cubit.canScanQr)
          _CaptureButton(
            icon: Icons.qr_code_scanner,
            idleLabel: 'Scan a QR-code image',
            busyLabel: 'Reading QR code…',
            active: state.isCapturing(CaptureKind.qr),
            enabled: !busy,
            onPressed: cubit.scanQrCode,
          ),
        if (cubit.canScanText)
          _CaptureButton(
            icon: Icons.document_scanner_outlined,
            idleLabel: 'Scan text from an image',
            busyLabel: 'Reading text…',
            active: state.isCapturing(CaptureKind.text),
            enabled: !busy,
            onPressed: () => _scanText(context),
          ),
      ],
    );
  }
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton({
    required this.icon,
    required this.idleLabel,
    required this.enabled,
    required this.onPressed,
    this.busyLabel,
    this.active = false,
  });

  final IconData icon;
  final String idleLabel;
  final bool enabled;
  final VoidCallback onPressed;

  /// Shown in place of [idleLabel] while [active]. Buttons that never report a
  /// busy state (the camera, which opens a full-screen scanner) omit both.
  final String? busyLabel;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return OutlinedButton.icon(
      onPressed: enabled ? onPressed : null,
      icon: active
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: t.accent),
            )
          : Icon(icon, size: 18),
      label: Text(active ? (busyLabel ?? idleLabel) : idleLabel),
    );
  }
}

class _AnalyzeBar extends StatelessWidget {
  const _AnalyzeBar();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ScannerCubit>().state;
    final analyzing = state.status == ScannerStatus.analyzing;
    return Row(
      children: [
        Expanded(
          child: TrustButton(
            label: analyzing ? 'Analysing…' : 'Analyse content',
            icon: Icons.shield_outlined,
            loading: analyzing,
            onPressed: state.canAnalyze
                ? () => context.read<ScannerCubit>().analyze()
                : null,
            expand: true,
          ),
        ),
        if (state.text.isNotEmpty) ...[
          const SizedBox(width: DsSpacing.sm),
          IconButton(
            tooltip: 'Clear',
            onPressed: analyzing
                ? null
                : () => context.read<ScannerCubit>().clear(),
            icon: const Icon(Icons.close),
          ),
        ],
      ],
    );
  }
}

class _Examples extends StatelessWidget {
  const _Examples();

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.auto_awesome_outlined, size: 18, color: t.accent),
            const SizedBox(width: DsSpacing.sm),
            Text('Try an example', style: context.texts.titleSmall),
          ],
        ),
        const SizedBox(height: DsSpacing.sm),
        Text(
          'Synthetic, safe demonstrations — tap one to load it, then analyse.',
          style: context.texts.bodySmall?.copyWith(color: t.textMuted),
        ),
        const SizedBox(height: DsSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth > 560;
            final width = twoCol
                ? (constraints.maxWidth - DsSpacing.md) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: DsSpacing.md,
              runSpacing: DsSpacing.md,
              children: [
                for (final s in DemoScenarios.all)
                  SizedBox(
                    width: width,
                    child: AppCard(
                      onTap: () => context.read<ScannerCubit>().loadScenario(s),
                      semanticLabel: 'Load example: ${s.title}',
                      padding: const EdgeInsets.all(DsSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.title, style: context.texts.titleSmall),
                          const SizedBox(height: DsSpacing.xxs),
                          Text(
                            s.subtitle,
                            style: context.texts.bodySmall?.copyWith(
                              color: t.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
