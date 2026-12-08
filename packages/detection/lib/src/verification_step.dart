import 'package:equatable/equatable.dart';

/// A concrete, independent action the user can take to verify the content
/// themselves. Deterministic and curated, never an instruction to contact a
/// specific party automatically.
class VerificationStep extends Equatable {
  const VerificationStep({
    required this.id,
    required this.description,
    this.detail,
  });

  final String id;
  final String description;
  final String? detail;

  Map<String, dynamic> toJson() => {
    'id': id,
    'description': description,
    if (detail != null) 'detail': detail,
  };

  factory VerificationStep.fromJson(Map<String, dynamic> json) =>
      VerificationStep(
        id: json['id'] as String,
        description: json['description'] as String,
        detail: json['detail'] as String?,
      );

  @override
  List<Object?> get props => [id, description, detail];
}
