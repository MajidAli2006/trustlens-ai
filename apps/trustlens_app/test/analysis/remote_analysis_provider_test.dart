import 'dart:convert';
import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trustlens_app/features/analysis/data/remote_analysis_provider.dart';
import 'package:trustlens_app/features/analysis/domain/engine/analysis_engine.dart';
import 'package:trustlens_app/features/analysis/domain/models/scan_enums.dart';
import 'package:trustlens_app/features/analysis/domain/models/scan_input.dart';

/// A canned [HttpClientAdapter] that returns a fixed body/status for any
/// request, so the provider can be tested without a live server.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.body, {this.statusCode = 200, this.throwError});

  final String body;
  final int statusCode;
  final DioExceptionType? throwError;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    if (throwError != null) {
      throw DioException(requestOptions: options, type: throwError!);
    }
    return ResponseBody.fromString(
      body,
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  // A real engine result, serialised exactly as the backend would send it,
  // but with analysed_text omitted to exercise the backfill path.
  final engine = AnalysisEngine();
  const input = ScanInput(
    type: ScanInputType.sms,
    content: 'Confirm your password and share the one-time code we sent.',
  );
  final serverJson = engine.analyze(input).toJson()..remove('analysed_text');

  Dio dioWith(_FakeAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1'));
    dio.httpClientAdapter = adapter;
    return dio;
  }

  test('parses the backend response into an AnalysisResult', () async {
    final adapter = _FakeAdapter(jsonEncode(serverJson));
    final provider = RemoteAnalysisProvider(
      baseUrl: 'http://test.local',
      dio: dioWith(adapter),
    );

    final outcome = await provider.analyze(input);
    final result = outcome.valueOrNull;

    expect(result, isNotNull);
    expect(result!.scoreVersion, 'rules-v1');
    expect(result.findings, isNotEmpty);
    expect(adapter.lastRequest?.path, '/analyses');
  });

  test(
    'backfills analysedText from the submission when server omits it',
    () async {
      final provider = RemoteAnalysisProvider(
        baseUrl: 'http://test.local',
        dio: dioWith(_FakeAdapter(jsonEncode(serverJson))),
      );

      final outcome = await provider.analyze(input);

      expect(outcome.valueOrNull?.analysedText, input.content);
    },
  );

  test('maps a connection error to a NetworkFailure', () async {
    final provider = RemoteAnalysisProvider(
      baseUrl: 'http://test.local',
      dio: dioWith(
        _FakeAdapter('', throwError: DioExceptionType.connectionError),
      ),
    );

    final outcome = await provider.analyze(input);

    expect(outcome.isErr, isTrue);
    expect(outcome.failureOrNull, isA<NetworkFailure>());
  });

  test('maps a timeout to a TimeoutFailure', () async {
    final provider = RemoteAnalysisProvider(
      baseUrl: 'http://test.local',
      dio: dioWith(
        _FakeAdapter('', throwError: DioExceptionType.receiveTimeout),
      ),
    );

    final outcome = await provider.analyze(input);

    expect(outcome.failureOrNull, isA<TimeoutFailure>());
  });

  test('sends the X-API-Key header when a key is configured', () async {
    final adapter = _FakeAdapter(jsonEncode(serverJson));
    final provider = RemoteAnalysisProvider(
      baseUrl: 'http://test.local',
      apiKey: 'secret-key',
      dio: dioWith(adapter),
    );

    await provider.analyze(input);

    expect(adapter.lastRequest?.headers['X-API-Key'], 'secret-key');
  });

  test('omits the X-API-Key header when no key is configured', () async {
    final adapter = _FakeAdapter(jsonEncode(serverJson));
    final provider = RemoteAnalysisProvider(
      baseUrl: 'http://test.local',
      dio: dioWith(adapter),
    );

    await provider.analyze(input);

    expect(adapter.lastRequest?.headers.containsKey('X-API-Key'), isFalse);
  });

  test('maps a 401 to a NetworkFailure carrying the status code', () async {
    final provider = RemoteAnalysisProvider(
      baseUrl: 'http://test.local',
      dio: dioWith(_FakeAdapter('{"detail":"unauthorized"}', statusCode: 401)),
    );

    final outcome = await provider.analyze(input);

    expect(outcome.failureOrNull, isA<NetworkFailure>());
    expect((outcome.failureOrNull as NetworkFailure).statusCode, 401);
  });

  test('returns a Failure (not a thrown Error) on a malformed body', () async {
    // Missing/typed-wrong fields make fromJson's casts throw a TypeError,
    // which is an Error, not an Exception. It must be caught and returned.
    final provider = RemoteAnalysisProvider(
      baseUrl: 'http://test.local',
      dio: dioWith(_FakeAdapter('{"analysis_id": 123}')),
    );

    final outcome = await provider.analyze(input);

    expect(outcome.isErr, isTrue);
    expect(outcome.failureOrNull, isA<AnalysisFailure>());
  });

  test('returns a Failure when the body is not a JSON object', () async {
    final provider = RemoteAnalysisProvider(
      baseUrl: 'http://test.local',
      dio: dioWith(_FakeAdapter('[1, 2, 3]')),
    );

    final outcome = await provider.analyze(input);

    expect(outcome.failureOrNull, isA<AnalysisFailure>());
  });

  test('advertises the backend provider name for provenance', () {
    final provider = RemoteAnalysisProvider(baseUrl: 'http://test.local');
    expect(provider.name, 'backend-rules');
  });
}
