import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/shared/models/async_state.dart';

void main() {
  test('AsyncState models the shared loading/success/failure convention', () {
    const AsyncState<String> loading = AsyncLoading<String>();
    const AsyncState<String> success = AsyncSuccess<String>('ready');
    const AsyncState<String> failure = AsyncFailure<String>(
      Failure('Unavailable'),
    );

    expect(loading, isA<AsyncLoading<String>>());
    expect((success as AsyncSuccess<String>).data, 'ready');
    expect((failure as AsyncFailure<String>).failure.message, 'Unavailable');
  });
}
