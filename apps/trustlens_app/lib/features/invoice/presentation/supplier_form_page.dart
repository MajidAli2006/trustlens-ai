import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../domain/models/invoice.dart';
import '../domain/models/supplier_record.dart';
import '../domain/repositories/supplier_repository.dart';

/// Add a new trusted supplier, or edit an existing one. Only the name is
/// required; the bank details are what an invoice is later compared against, so
/// enter the ones you have confirmed as genuine.
class SupplierFormPage extends StatefulWidget {
  const SupplierFormPage({required this.repository, this.existing, super.key});

  final SupplierRepository repository;
  final SupplierRecord? existing;

  @override
  State<SupplierFormPage> createState() => _SupplierFormPageState();
}

class _SupplierFormPageState extends State<SupplierFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _domains;
  late final TextEditingController _sortCode;
  late final TextEditingController _account;
  late final TextEditingController _iban;
  late final TextEditingController _note;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    _name = TextEditingController(text: s?.name ?? '');
    _domains = TextEditingController(text: s?.emailDomains.join(', ') ?? '');
    _sortCode = TextEditingController(text: s?.bankDetails.sortCode ?? '');
    _account = TextEditingController(text: s?.bankDetails.accountNumber ?? '');
    _iban = TextEditingController(text: s?.bankDetails.iban ?? '');
    _note = TextEditingController(text: s?.note ?? '');
  }

  @override
  void dispose() {
    for (final c in [_name, _domains, _sortCode, _account, _iban, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final router = GoRouter.of(context);

    final record = SupplierRecord(
      id: widget.existing?.id ?? uuidV4(),
      name: _name.text.trim(),
      emailDomains: _parseDomains(_domains.text),
      bankDetails: BankDetails(
        iban: _nullIfBlank(_iban.text)?.toUpperCase().replaceAll(' ', ''),
        accountNumber: _nullIfBlank(_account.text),
        sortCode: _nullIfBlank(_sortCode.text),
      ),
      note: _nullIfBlank(_note.text),
    );

    await widget.repository.upsert(record);
    if (mounted) router.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit supplier' : 'Add supplier'),
      ),
      body: SingleChildScrollView(
        child: ContentColumn(
          maxWidth: 640,
          padding: const EdgeInsets.all(DsSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Field(
                  controller: _name,
                  label: 'Supplier name',
                  hint: 'e.g. Northwind Supplies Ltd',
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter the supplier name.'
                      : null,
                ),
                _Field(
                  controller: _domains,
                  label: 'Email domains',
                  hint: 'northwind-supplies.co.uk, billing.northwind.com',
                  helper:
                      'Comma-separated. Used to match the invoice sender. '
                      'Optional.',
                  keyboardType: TextInputType.emailAddress,
                ),
                const _SectionLabel('Confirmed bank details'),
                _Field(
                  controller: _sortCode,
                  label: 'Sort code',
                  hint: '40-11-22',
                  keyboardType: TextInputType.number,
                ),
                _Field(
                  controller: _account,
                  label: 'Account number',
                  hint: '10029384',
                  keyboardType: TextInputType.number,
                ),
                _Field(
                  controller: _iban,
                  label: 'IBAN',
                  hint: 'GB29NWBK60161331926819',
                  textCapitalization: TextCapitalization.characters,
                ),
                _Field(
                  controller: _note,
                  label: 'Note',
                  hint: 'e.g. Details confirmed by phone, March 2025',
                  maxLines: 2,
                ),
                const SizedBox(height: DsSpacing.lg),
                TrustButton(
                  label: _isEditing ? 'Save changes' : 'Add supplier',
                  icon: Icons.check,
                  onPressed: _save,
                  expand: true,
                ),
                const SizedBox(height: DsSpacing.lg),
                InfoBanner(
                  icon: Icons.lock_outline,
                  title: 'Stays on this device',
                  message:
                      'Supplier details are stored locally for comparison only. '
                      'TrustLens never uses them to move money or contact anyone.',
                ),
                const SizedBox(height: DsSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static List<String> _parseDomains(String raw) => raw
      .split(RegExp(r'[,\s]+'))
      .map((d) => d.trim().toLowerCase())
      .where((d) => d.isNotEmpty)
      .toList();

  static String? _nullIfBlank(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.hint,
    this.helper,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? helper;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.md),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        textCapitalization: textCapitalization,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: helper,
          helperMaxLines: 2,
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.sm, bottom: DsSpacing.md),
      child: Text(
        text,
        style: context.texts.titleSmall?.copyWith(
          color: context.trust.textSecondary,
        ),
      ),
    );
  }
}
