import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/auth/domain/entities/user_session.dart';
import 'package:pharma_finder/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:pharma_finder/features/auth/presentation/pages/customer_profile_page.dart';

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
  testWidgets('guest profile offers a sign-in action', (tester) async {
    _useTallView(tester);
    final harness = buildAuthHarness();
    var signInTapped = false;

    await harness.cubit.initialize();
    await tester.pumpWidget(
      _host(
        CustomerProfilePage(onSignInRequested: () => signInTapped = true),
        harness.cubit,
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('auth-profile-guest')), findsOneWidget);
    expect(find.text('Browsing as a guest'), findsOneWidget);

    await tester.tap(find.byKey(const Key('auth-profile-sign-in')));
    expect(signInTapped, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await harness.session.dispose();
    });
  });

  testWidgets('authenticated profile shows session details and signs out', (
    tester,
  ) async {
    _useTallView(tester);
    final session = FakeUserSessionRepository(
      initialSession: authenticatedSession(
        userId: 'user-7',
        email: 'demo@example.com',
        displayName: 'Demo Customer',
      ),
    );
    final harness = buildAuthHarness(session: session);

    await harness.cubit.initialize();
    await tester.pumpWidget(_host(const CustomerProfilePage(), harness.cubit));
    await tester.pump();

    expect(find.byKey(const Key('auth-profile-authenticated')), findsOneWidget);
    expect(find.text('Demo Customer'), findsOneWidget);
    expect(find.text('demo@example.com'), findsOneWidget);
    expect(find.text('user-7'), findsOneWidget);

    await tester.tap(find.byKey(const Key('auth-profile-sign-out')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('auth-profile-sign-out-confirm')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('auth-profile-guest')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await session.dispose();
    });
  });

  testWidgets('sign-out failure is shown inline and session stays', (
    tester,
  ) async {
    _useTallView(tester);
    final session =
        FakeUserSessionRepository(initialSession: authenticatedSession())
          ..signOutResult = ResultFailure<void>(
            Failure('Blocked by policy.', category: FailureCategory.conflict),
          );
    final harness = buildAuthHarness(session: session);

    await harness.cubit.initialize();
    await tester.pumpWidget(_host(const CustomerProfilePage(), harness.cubit));
    await tester.pump();

    await tester.tap(find.byKey(const Key('auth-profile-sign-out')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('auth-profile-sign-out-confirm')));
    await tester.pump();
    await tester.pump();

    expect(
      find.byKey(const Key('auth-profile-sign-out-error')),
      findsOneWidget,
    );
    expect(find.text('Blocked by policy.'), findsOneWidget);
    expect(find.byKey(const Key('auth-profile-authenticated')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await session.dispose();
    });
  });

  testWidgets('profile shows loading and retryable error', (tester) async {
    _useTallView(tester);
    final session = FakeUserSessionRepository();
    session.getSessionGate = Completer<Result<UserSession>>()
      ..complete(
        ResultFailure<UserSession>(
          Failure('Offline.', category: FailureCategory.network),
        ),
      );
    final harness = buildAuthHarness(session: session);

    await harness.cubit.initialize();
    await tester.pumpWidget(_host(const CustomerProfilePage(), harness.cubit));
    await tester.pump();

    expect(find.byKey(const Key('auth-profile-error')), findsOneWidget);
    expect(find.text('Offline.'), findsOneWidget);

    session.getSessionGate = null;
    await tester.tap(find.byKey(const Key('auth-profile-retry')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('auth-profile-guest')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await session.dispose();
    });
  });
}
