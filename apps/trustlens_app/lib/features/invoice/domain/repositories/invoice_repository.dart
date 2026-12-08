import 'package:core/core.dart';
import 'package:equatable/equatable.dart';

import '../models/invoice_verification_result.dart';

/// A stored invoice verification, with a display title and a demo flag.
class InvoiceRecord extends Equatable {
  const InvoiceRecord({
    required this.result,
    required this.title,
    this.isDemo = false,
  });

  final InvoiceVerificationResult result;
  final String title;
  final bool isDemo;

  String get id => result.id;

  /// Serialises the whole record for local persistence.
  Map<String, dynamic> toJson() => {
    'result': result.toJson(),
    'title': title,
    'is_demo': isDemo,
  };

  factory InvoiceRecord.fromJson(Map<String, dynamic> json) => InvoiceRecord(
    result: InvoiceVerificationResult.fromJson(
      json['result'] as Map<String, dynamic>,
    ),
    title: json['title'] as String,
    isDemo: json['is_demo'] as bool? ?? false,
  );

  @override
  List<Object?> get props => [result, title, isDemo];
}

/// Contract for verifying invoices and retaining their history. The presentation
/// layer depends only on this interface.
abstract interface class InvoiceRepository {
  /// Parses [rawText], matches a supplier (or uses [supplierId] when given),
  /// verifies it and stores the record. Returns the result or a typed [Failure].
  Future<Result<InvoiceVerificationResult, Failure>> verify(
    String rawText, {
    String? supplierId,
  });

  /// Verification history, most recent first.
  List<InvoiceRecord> get history;

  /// A reactive view of the history.
  Stream<List<InvoiceRecord>> watchHistory();

  /// Looks up a stored record by its id.
  InvoiceRecord? recordById(String id);

  /// Removes all stored history, including any seeded demo records.
  void clear();
}
