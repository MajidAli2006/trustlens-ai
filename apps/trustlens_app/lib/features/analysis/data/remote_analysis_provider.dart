import 'package:core/core.dart';
import 'package:dio/dio.dart';

import '../domain/analysis_provider.dart';
import '../domain/models/analysis_result.dart';
import '../domain/models/scan_input.dart';

/// An [AnalysisProvider] backed by the TrustLens FastAPI backend.
///
/// The backend runs the same deterministic engine and shares the JSON contract,
/// so results match [LocalAnalysisProvider]; this moves the computation
/// server-side.
///
/// Content is sent as untrusted data to a single analysis endpoint; no URLs are
/// ever opened by the client. Transport and decoding problems are returned as
/// typed [Failure]s.
class RemoteAnalysisProvider implements AnalysisProvider {
  RemoteAnalysisProvider({
    required String baseUrl,
    String apiKey = '',
    Dio? dio,
  }) : _apiKey = apiKey,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: '$baseUrl/api/v1',
               connectTimeout: const Duration(seconds: 5),
               receiveTimeout: const Duration(seconds: 15),
               sendTimeout: const Duration(seconds: 10),
               headers: const {'Content-Type': 'application/json'},
             ),
           );

  final Dio _dio;

  /// Sent in the `X-API-Key` header per request when the backend requires it.
  /// Applied per call rather than on the client so an injected [Dio] is not
  /// mutated.
  final String _apiKey;

  @override
  String get name => 'backend-rules';

  @override
  Future<Result<AnalysisResult, Failure>> analyze(ScanInput input) async {
    try {
      final response = await _dio.post<dynamic>(
        '/analyses',
        data: input.toJson(),
        options: _apiKey.isEmpty
            ? null
            : Options(headers: {'X-API-Key': _apiKey}),
      );

      final data = response.data;
      if (data == null) {
        return const Err(
          AnalysisFailure('The server returned an empty response.'),
        );
      }
      if (data is! Map<String, dynamic>) {
        return const Err(
          AnalysisFailure(
            'The analysis service returned an unexpected response.',
          ),
        );
      }

      final result = AnalysisResult.fromJson(data);
      // Backfill the analysed text from the submission so the evidence
      // inspector can highlight matches even if the server omits it.
      return Ok(
        result.analysedText == null
            ? result.copyWith(analysedText: input.content)
            : result,
      );
    } on DioException catch (e) {
      return Err(_failureFor(e));
    } on Object catch (e) {
      // A shape or type mismatch while decoding (e.g. a field of the wrong
      // type) raises an Error, not an Exception, so it is caught here and
      // returned as a value rather than escaping the repository.
      return Err(
        AnalysisFailure(
          'The analysis service returned an unreadable response.',
          cause: e,
        ),
      );
    }
  }

  static Failure _failureFor(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const TimeoutFailure(
          'The analysis service did not respond in time.',
        );
      case DioExceptionType.connectionError:
        return const NetworkFailure(
          'Could not reach the analysis service. Check your connection.',
        );
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        if (code == 401 || code == 403) {
          return NetworkFailure(
            'The analysis service requires a valid API key.',
            statusCode: code,
          );
        }
        return NetworkFailure(
          'The analysis service rejected the request (HTTP $code).',
          statusCode: code,
        );
      default:
        return const AnalysisFailure('The analysis could not be completed.');
    }
  }
}
