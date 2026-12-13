import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/routing/app_router.dart';
import 'package:pharma_finder/core/theme/app_theme.dart';
import 'package:pharma_finder/main.dart';

void main() {
  testWidgets('renders the foundation home page', (tester) async {
    await tester.pumpWidget(PharmaFinderApp(router: createAppRouter()));

    expect(find.text('PharmaFinder'), findsOneWidget);
    expect(find.text('Foundation ready'), findsOneWidget);
  });

  test('configures a named home route', () {
    final router = createAppRouter();

    expect(router.namedLocation(AppRouteNames.home), AppRoutes.home);
    router.dispose();
  });

  test('defines a Material 3 light theme', () {
    expect(AppTheme.light.useMaterial3, isTrue);
    expect(AppTheme.light.colorScheme.primary, isNotNull);
  });
}
