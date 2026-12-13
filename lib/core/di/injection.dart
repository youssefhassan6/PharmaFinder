import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../routing/app_router.dart';

final GetIt getIt = GetIt.instance;

/// Registers app-wide infrastructure only.
///
/// Feature dependencies belong in their feature-owned registration methods and
/// should be added here only when the application composes that feature.
Future<void> configureDependencies() async {
  if (!getIt.isRegistered<GoRouter>()) {
    getIt.registerSingleton<GoRouter>(createAppRouter());
  }
}
