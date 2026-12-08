import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../domain/models/invoice.dart';
import '../domain/models/supplier_record.dart';
import '../domain/repositories/supplier_repository.dart';
import 'cubit/supplier_directory_cubit.dart';

/// Manage the trusted-supplier directory: the reference an incoming invoice is
/// checked against. Add the suppliers you pay, with their confirmed bank
/// details, so a quietly changed account is caught.
class SuppliersPage extends StatelessWidget {
  const SuppliersPage({required this.repository, super.key});

  final SupplierRepository repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SupplierDirectoryCubit(repository),
      child: const _SuppliersView(),
    );
  }
}

class _SuppliersView extends StatelessWidget {
  const _SuppliersView();

  @override
  Widget build(BuildContext context) {
    final suppliers = context.watch<SupplierDirectoryCubit>().state;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trusted suppliers'),
        actions: [
          IconButton(
            tooltip: 'Add supplier',
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/suppliers/new'),
          ),
          const SizedBox(width: DsSpacing.xs),
        ],
      ),
      body: suppliers.isEmpty
          ? StatusView.empty(
              icon: Icons.badge_outlined,
              title: 'No suppliers yet',
              message:
                  'Add the suppliers you pay so TrustLens can check invoices '
                  'against their confirmed bank details.',
              actionLabel: 'Add a supplier',
              onAction: () => context.push('/suppliers/new'),
            )
          : SingleChildScrollView(
              child: ContentColumn(
                maxWidth: 820,
                padding: const EdgeInsets.all(DsSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invoices are matched to these suppliers by name or email '
                      'domain, then their bank details are compared. You control '
                      'this list — it stays on this device.',
                      style: context.texts.bodyMedium?.copyWith(
                        color: context.trust.textSecondary,
                      ),
                    ),
                    const SizedBox(height: DsSpacing.lg),
                    for (final supplier in suppliers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: DsSpacing.md),
                        child: _SupplierCard(supplier: supplier),
                      ),
                    const SizedBox(height: DsSpacing.xxl),
                  ],
                ),
              ),
            ),
    );
  }
}

class _SupplierCard extends StatelessWidget {
  const _SupplierCard({required this.supplier});

  final SupplierRecord supplier;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final bank = supplier.bankDetails;

    return AppCard(
      padding: const EdgeInsets.all(DsSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user_outlined, size: 20, color: t.accent),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                child: Text(supplier.name, style: context.texts.titleSmall),
              ),
              // Full 48px targets (no compact density) so both clear the
              // minimum interactive size.
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () => context.push('/suppliers/edit/${supplier.id}'),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => _confirmDelete(context, supplier),
              ),
            ],
          ),
          if (supplier.emailDomains.isNotEmpty) ...[
            const SizedBox(height: DsSpacing.sm),
            Wrap(
              spacing: DsSpacing.sm,
              runSpacing: DsSpacing.xs,
              children: [
                for (final domain in supplier.emailDomains)
                  StatusChip(label: domain, icon: Icons.alternate_email),
              ],
            ),
          ],
          if (bank.hasAny) ...[
            const SizedBox(height: DsSpacing.sm),
            _BankLine(bank: bank),
          ],
          if (supplier.note != null && supplier.note!.isNotEmpty) ...[
            const SizedBox(height: DsSpacing.sm),
            Text(
              supplier.note!,
              style: context.texts.bodySmall?.copyWith(color: t.textMuted),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    SupplierRecord supplier,
  ) async {
    final cubit = context.read<SupplierDirectoryCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final danger = context.trust.riskCriticalFg;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove ${supplier.name}?'),
        content: const Text(
          'Invoices from this supplier will no longer be checked against a '
          'known-good reference. You can add them again later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await cubit.delete(supplier.id);
      messenger.showSnackBar(
        SnackBar(content: Text('${supplier.name} removed.')),
      );
    }
  }
}

class _BankLine extends StatelessWidget {
  const _BankLine({required this.bank});

  final BankDetails bank;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final sortCode = bank.sortCode;
    final account = bank.accountNumber;
    final iban = bank.iban;
    final parts = <String>[
      if (sortCode != null) 'Sort $sortCode',
      if (account != null) 'Acct ${_mask(account)}',
      if (iban != null) 'IBAN ${_mask(iban)}',
    ];
    return Row(
      children: [
        Icon(Icons.account_balance_outlined, size: 16, color: t.textMuted),
        const SizedBox(width: DsSpacing.xs),
        Expanded(
          child: Text(
            parts.join('  ·  '),
            style: context.texts.labelMedium?.copyWith(
              color: t.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  /// Shows only the last four characters of a sensitive value.
  static String _mask(String value) {
    final trimmed = value.replaceAll(' ', '');
    if (trimmed.length <= 4) return trimmed;
    return '••••${trimmed.substring(trimmed.length - 4)}';
  }
}
