import 'package:equatable/equatable.dart';

/// The outcome of an optional external provider (threat-intelligence, URL
/// reputation, LLM). Surfaced so the UI can distinguish a clean result from one
/// where a provider was unavailable or skipped.
class ProviderStatus extends Equatable {
  const ProviderStatus({required this.name, required this.status, this.detail});

  final String name;

  /// e.g. `ok`, `skipped`, `unavailable`, `error`.
  final String status;
  final String? detail;

  Map<String, dynamic> toJson() => {
    'name': name,
    'status': status,
    if (detail != null) 'detail': detail,
  };

  factory ProviderStatus.fromJson(Map<String, dynamic> json) => ProviderStatus(
    name: json['name'] as String,
    status: json['status'] as String,
    detail: json['detail'] as String?,
  );

  @override
  List<Object?> get props => [name, status, detail];
}
