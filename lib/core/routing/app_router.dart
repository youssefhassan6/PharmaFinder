import 'package:go_router/go_router.dart';

import '../../shared/widgets/home_page.dart';

abstract final class AppRoutes {
  static const home = '/';
}

abstract final class AppRouteNames {
  static const home = 'home';
}

GoRouter createAppRouter({String initialLocation = AppRoutes.home}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.home,
        name: AppRouteNames.home,
        builder: (context, state) => const HomePage(),
      ),
    ],
  );
}
