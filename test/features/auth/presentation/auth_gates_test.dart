import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/auth/domain/entities/user_session.dart';
import 'package:pharma_finder/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:pharma_finder/features/auth/presentation/widgets/auth_session_gate.dart';
import 'package:pharma_finder/features/auth/presentation/widgets/protected_action_gate.dart';

import '../support/auth_test_doubles.dart';

Widget _host(Widget child, AuthCubit cubit) {
  return MaterialApp(
    home: BlocProvider.value(value: cubit, child: child),
  );
}

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('session gate shows guest and authenticated branches', (
    tester,
  ) async {
    _useTallView(tester);
    final guestHarness = buildAuthHarness();
    await guestHarness.cubit.initialize();
    await tester.pumpWidget(
      _host(
        AuthSessionGate(
          authenticatedBuilder: (context, session) =>
              const Text('Authenticated area'),
        ),
        guestHarness.cubit,
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('auth-session-guest')), findsOneWidget);
    expect(find.text('Sign in required'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await guestHarness.cubit.close();
      await guestHarness.session.dispose();
    });

    final session = FakeUserSessionRepository(
      initialSession: authenticatedSession(),
    );
    final authenticatedHarness = buildAuthHarness(session: session);
    await authenticatedHarness.cubit.initialize();
    await tester.pumpWidget(
      _host(
        AuthSessionGate(
          authenticatedBuilder: (context, value) =>
              Text('Hello ${value.userId}'),
        ),
        authenticatedHarness.cubit,
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('auth-session-authenticated')), findsOneWidget);
    expect(find.text('Hello user-1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await authenticatedHarness.cubit.close();
      await session.dispose();
    });
  });

  testWidgets('session gate shows loading then a retryable error', (
    tester,
  ) async {
    _useTallView(tester);
    final session = FakeUserSessionRepository();
    session.getSessionGate = Completer<Result<UserSession>>();
    final harness = buildAuthHarness(session: session);

    await tester.pumpWidget(
      _host(
        AuthSessionGate(
          authenticatedBuilder: (context, value) => const Text('Private'),
        ),
        harness.cubit,
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('auth-session-loading')), findsOneWidget);

    session.getSessionGate!.complete(
      ResultFailure<UserSession>(
        Failure('Offline.', category: FailureCategory.network),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('auth-session-error')), findsOneWidget);

    session.getSessionGate = null;
    await tester.tap(find.byKey(const Key('auth-session-retry')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('auth-session-guest')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await session.dispose();
    });
  });

  testWidgets('protected action gate hides the action from guests', (
    tester,
  ) async {
    _useTallView(tester);
    final harness = buildAuthHarness();
    await harness.cubit.initialize();
    var signInTapped = false;

    await tester.pumpWidget(
      _host(
        ProtectedActionGate(
          onSignInRequested: () => signInTapped = true,
          child: const Text('Protected action'),
        ),
        harness.cubit,
      ),
    );
    await harness.cubit.initialize();
    await tester.pump();

    expect(find.byKey(const Key('auth-protected-guest')), findsOneWidget);
    expect(find.text('Protected action'), findsNothing);

    await tester.tap(find.byKey(const Key('auth-protected-sign-in')));
    expect(signInTapped, isTrue);

    harness.session.setSession(authenticatedSession());
    await tester.pump();
    expect(find.text('Protected action'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await harness.session.dispose();
    });
  });
}
