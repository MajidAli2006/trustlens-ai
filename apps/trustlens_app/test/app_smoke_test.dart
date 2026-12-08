import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trustlens_app/app/app.dart';
import 'package:trustlens_app/app/di/service_locator.dart';
import 'package:trustlens_app/app/router/app_router.dart';

void main() {
  testWidgets('boots to the dashboard with seeded demo history', (
    tester,
  ) async {
    await sl.reset();
    await configureDependencies(store: InMemoryKeyValueStore());

    await tester.pumpWidget(TrustLensApp(router: buildRouter()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('TrustLens'), findsWidgets);
    expect(find.text('Your safety overview'), findsOneWidget);
  });
}
