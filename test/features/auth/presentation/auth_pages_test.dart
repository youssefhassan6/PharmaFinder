import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_finder/core/error/failure.dart';
import 'package:pharma_finder/core/error/result.dart';
import 'package:pharma_finder/features/auth/domain/entities/user_session.dart';
import 'package:pharma_finder/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:pharma_finder/features/auth/presentation/pages/password_reset_page.dart';
import 'package:pharma_finder/features/auth/presentation/pages/sign_in_page.dart';
import 'package:pharma_finder/features/auth/presentation/pages/sign_up_page.dart';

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
  testWidgets('sign-in validates, loads, succeeds, and reports errors', (
    tester,
  ) async {
    _useTallView(tester);
    final auth = FakeAuthenticationRepository()
      ..signInGate = Completer<Result<UserSession>>();
    final harness = buildAuthHarness(auth: auth);
    UserSession? signedIn;

    await tester.pumpWidget(
      _host(
        SignInPage(
          onSignedIn: (session) => signedIn = session,
          onSignUpRequested: () {},
          onForgotPasswordRequested: () {},
        ),
        harness.cubit,
      ),
    );

    await tester.tap(find.byKey(const Key('auth-sign-in-submit')));
    await tester.pump();
    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(auth.lastSignInRequest, isNull);

    await tester.enterText(
      find.byKey(const Key('auth-sign-in-email')),
      '  customer@example.com  ',
    );
    await tester.enterText(
      find.byKey(const Key('auth-sign-in-password')),
      'secret',
    );
    await tester.tap(find.byKey(const Key('auth-sign-in-submit')));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(auth.lastSignInRequest?.email, 'customer@example.com');

    auth.signInGate!.complete(
      ResultSuccess<UserSession>(authenticatedSession()),
    );
    await tester.pump();
    await tester.pump();

    expect(signedIn, isNotNull);
    expect(find.byKey(const Key('auth-sign-in-submit')), findsOneWidget);

    auth.signInGate = null;
    auth.signInResult = ResultFailure<UserSession>(
      Failure('Wrong credentials.', code: 'auth.test'),
    );
    await tester.tap(find.byKey(const Key('auth-sign-in-submit')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('auth-sign-in-error')), findsOneWidget);
    expect(find.text('Wrong credentials.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await harness.session.dispose();
    });
  });

  testWidgets('sign-up trims optional display name and reports success', (
    tester,
  ) async {
    _useTallView(tester);
    final auth = FakeAuthenticationRepository();
    final harness = buildAuthHarness(auth: auth);
    UserSession? signedUp;

    await tester.pumpWidget(
      _host(
        SignUpPage(
          onSignedUp: (session) => signedUp = session,
          onSignInRequested: () {},
        ),
        harness.cubit,
      ),
    );

    await tester.enterText(
      find.byKey(const Key('auth-sign-up-display-name')),
      '  New Name  ',
    );
    await tester.enterText(
      find.byKey(const Key('auth-sign-up-email')),
      'new@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-sign-up-password')),
      'secret',
    );
    await tester.tap(find.byKey(const Key('auth-sign-up-submit')));
    await tester.pump();
    await tester.pump();

    expect(auth.lastSignUpRequest?.displayName, 'New Name');
    expect(signedUp, isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await harness.session.dispose();
    });
  });

  testWidgets('sign-up shows a failure banner', (tester) async {
    _useTallView(tester);
    final auth = FakeAuthenticationRepository(
      signUpResult: ResultFailure<UserSession>(
        Failure('Account exists.', code: 'auth.test'),
      ),
    );
    final harness = buildAuthHarness(auth: auth);

    await tester.pumpWidget(_host(const SignUpPage(), harness.cubit));

    await tester.enterText(
      find.byKey(const Key('auth-sign-up-email')),
      'new@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-sign-up-password')),
      'secret',
    );
    await tester.tap(find.byKey(const Key('auth-sign-up-submit')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('auth-sign-up-error')), findsOneWidget);
    expect(find.text('Account exists.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await harness.session.dispose();
    });
  });

  testWidgets('password reset shows a non-enumerating success', (tester) async {
    _useTallView(tester);
    final harness = buildAuthHarness();

    await tester.pumpWidget(_host(const PasswordResetPage(), harness.cubit));

    await tester.enterText(
      find.byKey(const Key('auth-password-reset-email')),
      'who@example.com',
    );
    await tester.tap(find.byKey(const Key('auth-password-reset-submit')));
    await tester.pump();
    await tester.pump();

    expect(
      find.byKey(const Key('auth-password-reset-success')),
      findsOneWidget,
    );
    expect(
      find.textContaining('If an account exists for that email'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await harness.session.dispose();
    });
  });

  testWidgets('password reset shows a failure banner', (tester) async {
    _useTallView(tester);
    final auth = FakeAuthenticationRepository(
      passwordResetResult: ResultFailure<void>(
        Failure('Try later.', category: FailureCategory.serviceUnavailable),
      ),
    );
    final harness = buildAuthHarness(auth: auth);

    await tester.pumpWidget(_host(const PasswordResetPage(), harness.cubit));

    await tester.enterText(
      find.byKey(const Key('auth-password-reset-email')),
      'who@example.com',
    );
    await tester.tap(find.byKey(const Key('auth-password-reset-submit')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('auth-password-reset-error')), findsOneWidget);
    expect(find.text('Try later.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await harness.session.dispose();
    });
  });

  testWidgets('auth forms render at compact and wide sizes', (tester) async {
    final harness = buildAuthHarness();

    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_host(const SignInPage(), harness.cubit));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('auth-sign-in-email')), findsOneWidget);

    tester.view.physicalSize = const Size(1400, 900);
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('auth-sign-in-submit')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await harness.cubit.close();
      await harness.session.dispose();
    });
  });
}
