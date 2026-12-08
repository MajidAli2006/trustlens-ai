/// TrustLens AI core foundation.
///
/// Framework-agnostic building blocks shared by every feature: an explicit
/// [Result] type for modelling success/failure without exceptions, a typed
/// [Failure] hierarchy for domain errors, and small utilities.
library;

export 'src/failures/failure.dart';
export 'src/result/result.dart';
export 'src/storage/key_value_store.dart';
export 'src/utils/input_sanitizer.dart';
export 'src/utils/uuid.dart';
