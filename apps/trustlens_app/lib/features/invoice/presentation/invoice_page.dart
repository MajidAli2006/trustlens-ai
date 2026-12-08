import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../capture/data/text_scanner.dart';
import '../../capture/presentation/capture_source_sheet.dart';
import '../demo/invoice_demos.dart';
import '../domain/repositories/invoice_repository.dart';
import '../domain/repositories/supplier_repository.dart';
import 'cubit/invoice_cubit.dart';
import 'cubit/supplier_directory_cubit.dart';

/// Invoice-fraud verification: paste or photograph an invoice or payment email
/// and check its bank details against the trusted supplier directory. The main
/// guard is payment redirection: a known supplier whose account has changed.
class InvoicePage extends StatelessWidget {
  const InvoicePage({
    required this.repository,
    required this.supplierRepository,
    this.textScanner,
    super.key,
  });

  final InvoiceRepository repository;
  final SupplierRepository supplierRepository;
  final TextScanner? textScanner;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => InvoiceCubit(repository, textScanner: textScanner),
        ),
        BlocProvider(create: (_) => SupplierDirectoryCubit(supplierRepository)),
      ],
      child: const _InvoiceView(),
    );
  }
}

class _InvoiceView extends StatefulWidget {
  const _InvoiceView();

  @override
  State<_InvoiceView> createState() => _InvoiceViewState();
}

class _InvoiceViewState extends State<_InvoiceView> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return BlocListener<InvoiceCubit, InvoiceState>(
      listenWhen: (p, c) => p.status != c.status || p.text != c.text,
      listener: (context, state) {
        if (_controller.text != state.text) {
          _controller.value = TextEditingValue(
            text: state.text,
            selection: TextSelection.collapsed(offset: state.text.length),
          );
        }
        if (state.status == InvoiceStatus.success && state.resultId != null) {
          context.read<InvoiceCubit>().acknowledge();
          context.push('/invoice/${state.resultId}');
        } else if (state.status == InvoiceStatus.failure) {
          context.read<InvoiceCubit>().acknowledge();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.failure?.message ?? 'Verification failed.'),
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
              Text('Verify an invoice', style: context.texts.displaySmall),
              const SizedBox(height: DsSpacing.sm),
              Text(
                'Paste an invoice or payment email. TrustLens compares the bank '
                'details to your trusted supplier directory and flags changed '
                'accounts — the hallmark of invoice-redirection fraud.',
                style: context.texts.bodyLarge?.copyWith(
                  color: t.textSecondary,
                ),
              ),
              const SizedBox(height: DsSpacing.xl),
              _InputField(controller: _controller),
              const SizedBox(height: DsSpacing.sm),
              const _PhotoCaptureRow(),
              const SizedBox(height: DsSpacing.md),
              const _VerifyBar(),
              const SizedBox(height: DsSpacing.xl),
              const _DirectoryCard(),
              const SizedBox(height: DsSpacing.xl),
              const _Examples(),
              const SizedBox(height: DsSpacing.xl),
              InfoBanner(
                message:
                    'Invoices are checked on-device in demo mode. TrustLens '
                    'never opens links, contacts a supplier or moves money, and '
                    'treats everything you paste as untrusted data.',
              ),
              const SizedBox(height: DsSpacing.xxl),
            ],
          ),
        ),
      ),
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
      label: 'Invoice text to verify',
      child: TextField(
        controller: controller,
        minLines: 7,
        maxLines: 16,
        textInputAction: TextInputAction.newline,
        onChanged: (v) => context.read<InvoiceCubit>().setText(v),
        decoration: const InputDecoration(
          hintText:
              'Paste the invoice or payment email here — including the supplier '
              'name, amount and bank details…',
          alignLabelWithHint: true,
        ),
      ),
    );
  }
}

/// Button to read an invoice from a photo (OCR) and prefill the field. Hidden
/// where OCR is unavailable (web, desktop).
class _PhotoCaptureRow extends StatelessWidget {
  const _PhotoCaptureRow();

  Future<void> _scan(BuildContext context) async {
    final cubit = context.read<InvoiceCubit>();
    final fromCamera = await showCaptureSourceSheet(context);
    if (fromCamera == null) return; // dismissed
    await cubit.scanPhoto(fromCamera: fromCamera);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<InvoiceCubit>();
    if (!cubit.canScanPhoto) return const SizedBox.shrink();

    final t = context.trust;
    final scanning = cubit.state.isScanning;
    final busy = scanning || cubit.state.status == InvoiceStatus.verifying;

    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: busy ? null : () => _scan(context),
        icon: scanning
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: t.accent,
                ),
              )
            : const Icon(Icons.document_scanner_outlined, size: 18),
        label: Text(scanning ? 'Reading invoice…' : 'Scan an invoice photo'),
      ),
    );
  }
}

class _VerifyBar extends StatelessWidget {
  const _VerifyBar();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<InvoiceCubit>().state;
    final verifying = state.status == InvoiceStatus.verifying;
    return Row(
      children: [
        Expanded(
          child: TrustButton(
            label: verifying ? 'Verifying…' : 'Verify invoice',
            icon: Icons.fact_check_outlined,
            loading: verifying,
            onPressed: state.canVerify
                ? () => context.read<InvoiceCubit>().verify()
                : null,
            expand: true,
          ),
        ),
        if (state.text.isNotEmpty) ...[
          const SizedBox(width: DsSpacing.sm),
          IconButton(
            tooltip: 'Clear',
            onPressed: verifying
                ? null
                : () => context.read<InvoiceCubit>().clear(),
            icon: const Icon(Icons.close),
          ),
        ],
      ],
    );
  }
}

class _DirectoryCard extends StatelessWidget {
  const _DirectoryCard();

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final suppliers = context.watch<SupplierDirectoryCubit>().state;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.badge_outlined, size: 18, color: t.accent),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                child: Text(
                  'Your trusted suppliers',
                  style: context.texts.titleSmall,
                ),
              ),
              TextButton.icon(
                onPressed: () => context.push('/suppliers'),
                icon: const Icon(Icons.tune, size: 16),
                label: const Text('Manage'),
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.xs),
          Text(
            'Invoices are matched to these by name or email domain, then their '
            'bank details are compared.',
            style: context.texts.bodySmall?.copyWith(color: t.textMuted),
          ),
          const SizedBox(height: DsSpacing.md),
          if (suppliers.isEmpty)
            Text(
              'No suppliers yet — add the ones you pay so their bank details '
              'can be checked.',
              style: context.texts.bodySmall?.copyWith(color: t.textSecondary),
            )
          else
            Wrap(
              spacing: DsSpacing.sm,
              runSpacing: DsSpacing.sm,
              children: [
                for (final s in suppliers)
                  StatusChip(label: s.name, icon: Icons.verified_user_outlined),
              ],
            ),
        ],
      ),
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
          'Synthetic, safe sample invoices — tap one to load it, then verify.',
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
                for (final d in InvoiceDemos.all)
                  SizedBox(
                    width: width,
                    child: AppCard(
                      onTap: () => context.read<InvoiceCubit>().loadDemo(d),
                      semanticLabel: 'Load example: ${d.title}',
                      padding: const EdgeInsets.all(DsSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.title, style: context.texts.titleSmall),
                          const SizedBox(height: DsSpacing.xxs),
                          Text(
                            d.subtitle,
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
