import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result', () {
    test('Ok folds to the success branch and carries the value', () {
      const Result<int, Failure> r = Ok(42);
      expect(r.isOk, isTrue);
      expect(r.valueOrNull, 42);
      expect(r.fold((v) => 'ok:$v', (f) => 'err'), 'ok:42');
    });

    test('Err folds to the failure branch and carries the failure', () {
      const failure = ValidationFailure('bad');
      const Result<int, Failure> r = Err(failure);
      expect(r.isErr, isTrue);
      expect(r.failureOrNull, failure);
      expect(r.fold((v) => 'ok', (f) => 'err:${f.message}'), 'err:bad');
    });

    test('map transforms Ok and preserves Err', () {
      const Result<int, Failure> ok = Ok(2);
      expect(ok.map((v) => v * 10).valueOrNull, 20);

      const Result<int, Failure> err = Err(ValidationFailure('x'));
      expect(err.map((v) => v * 10).isErr, isTrue);
    });

    test('equality is by contents', () {
      expect(const Ok<int, Failure>(1), const Ok<int, Failure>(1));
      expect(
        const Err<int, Failure>(ValidationFailure('a')),
        const Err<int, Failure>(ValidationFailure('a')),
      );
    });
  });
}
