import 'package:equatable/equatable.dart';

/// Base type for all recoverable domain failures.
///
/// Failures are values (not exceptions) carried by `Result`. Each failure has a
/// human-readable [message] safe to show, and optionally the originating
/// [cause] for logging — never log the cause verbatim if it may contain
/// sensitive user content.
sealed class Failure extends Equatable {
  const Failure(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  List<Object?> get props => [message, cause];

  @override
  String toString() => '$runtimeType($message)';
}

/// Input failed validation before any processing began.
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.cause});
}

/// A network request failed (connectivity, timeout, non-2xx, parse error).
final class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {this.statusCode, super.cause});
  final int? statusCode;

  @override
  List<Object?> get props => [...super.props, statusCode];
}

/// The device has no usable internet connection.
final class OfflineFailure extends Failure {
  const OfflineFailure([super.message = 'No internet connection.']);
}

/// An operation exceeded its allotted time budget.
final class TimeoutFailure extends Failure {
  const TimeoutFailure([super.message = 'The operation timed out.']);
}

/// The analysis pipeline could not produce a usable assessment.
final class AnalysisFailure extends Failure {
  const AnalysisFailure(super.message, {super.cause});
}

/// Local persistence (secure storage, cache) failed.
final class StorageFailure extends Failure {
  const StorageFailure(super.message, {super.cause});
}

/// Capturing or decoding an image (e.g. reading a QR code) did not succeed.
final class CaptureFailure extends Failure {
  const CaptureFailure(super.message, {super.cause});
}

/// A catch-all for genuinely unexpected errors. Prefer a specific failure.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure({
    String message = 'Something went wrong.',
    super.cause,
  }) : super(message);
}
