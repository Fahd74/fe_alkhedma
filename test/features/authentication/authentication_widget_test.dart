import 'dart:async';

import 'package:fe_alkhedma/core/theme/app_theme.dart';
import 'package:fe_alkhedma/features/authentication/application/auth_cubit.dart';
import 'package:fe_alkhedma/features/authentication/data/auth_repository.dart';
import 'package:fe_alkhedma/features/authentication/domain/auth_models.dart';
import 'package:fe_alkhedma/features/authentication/presentation/auth_gate_screen.dart';
import 'package:fe_alkhedma/features/authentication/presentation/otp_screens.dart';
import 'package:fe_alkhedma/features/authentication/presentation/registration_screen.dart';
import 'package:fe_alkhedma/features/authentication/presentation/sign_in_screen.dart';
import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/core/network/api_models.dart';
import 'package:fe_alkhedma/features/notifications/application/notification_auth_lifecycle_adapter.dart';
import 'package:fe_alkhedma/features/notifications/application/notification_permission_login_adapter.dart';
import 'package:fe_alkhedma/features/notifications/application/notification_registration_coordinator.dart';
import 'package:fe_alkhedma/features/notifications/data/device_registration_repository.dart';
import 'package:fe_alkhedma/features/notifications/data/installation_device_id_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sign-in form validates required email and password', (
    tester,
  ) async {
    final repository = _FakeAuthOperations();
    final cubit = AuthCubit(repository);
    final router = _router('/auth/sign-in');
    addTearDown(router.dispose);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit, router));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await tester.pumpAndSettle();

    expect(find.text('البريد الإلكتروني مطلوب.'), findsOneWidget);
    expect(find.text('كلمة المرور مطلوبة.'), findsOneWidget);
    expect(repository.signInCalls, 0);
  });

  testWidgets('registration requires role details and customer address', (
    tester,
  ) async {
    final cubit = AuthCubit(_FakeAuthOperations());
    final router = _router('/auth/register');
    addTearDown(router.dispose);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit, router));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('إرسال رمز التحقق'));
    await tester.tap(find.widgetWithText(FilledButton, 'إرسال رمز التحقق'));
    await tester.pumpAndSettle();

    expect(find.text('الاسم بالكامل مطلوب.'), findsOneWidget);
    expect(find.text('اختار المحافظة.'), findsOneWidget);
    expect(find.text('المدينة أو المنطقة مطلوب.'), findsOneWidget);
    expect(find.text('الشارع مطلوب.'), findsOneWidget);
    expect(find.text('رقم المبنى مطلوب.'), findsOneWidget);
  });

  testWidgets('existing account registration error stays on registration', (
    tester,
  ) async {
    final repository = _FakeAuthOperations()
      ..registrationBehavior = (_) async {
        throw const AuthRepositoryException('REGISTRATION_ACCOUNT_EXISTS');
      };
    final cubit = AuthCubit(repository);
    final router = _router('/auth/register');
    addTearDown(router.dispose);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit, router));
    await tester.pump(const Duration(seconds: 1));
    await cubit.startRegistration(
      const RegistrationDraft(
        fullName: 'منى حسن',
        email: 'mona@example.com',
        password: 'password123',
        role: 'provider',
      ),
    );
    await tester.pump();

    expect(find.byType(RegistrationScreen), findsOneWidget);
    expect(
      find.text(
        'تعذر بدء التسجيل. لو كان لديك حساب، سجّل الدخول أو استخدم استعادة كلمة المرور.',
      ),
      findsOneWidget,
    );
    expect(find.text('أهلًا منى حسن'), findsNothing);
    expect(cubit.state.account, isNull);
    expect(cubit.state.registrationChallengeSent, isFalse);
  });

  testWidgets('OTP rate limit uses the server retry interval', (tester) async {
    final repository = _FakeAuthOperations()
      ..registrationBehavior = (_) async {
        throw const ApiException(
          message: 'English backend message',
          statusCode: 429,
          retryAfterSeconds: 3300,
        );
      };
    final cubit = AuthCubit(repository);
    final router = _router('/auth/register');
    addTearDown(router.dispose);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit, router));
    await cubit.startRegistration(
      const RegistrationDraft(
        fullName: 'منى حسن',
        email: 'mona@example.com',
        password: 'password123',
        role: 'provider',
      ),
    );
    await tester.pump();

    expect(
      find.text('طلبت رموزًا كثيرة. انتظر 55 دقيقة قبل إعادة المحاولة.'),
      findsOneWidget,
    );
    expect(find.text('انتظر دقيقة'), findsNothing);
    expect(find.text('English backend message'), findsNothing);
  });

  testWidgets(
    'protected provider route stays closed without a verified account',
    (tester) async {
      final cubit = AuthCubit(_FakeAuthOperations());
      final router = _router('/provider-setup');
      addTearDown(router.dispose);
      addTearDown(cubit.close);

      await tester.pumpWidget(_app(cubit, router));
      await tester.pumpAndSettle();

      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.text('محتوى مقدم الخدمة المحمي'), findsNothing);
    },
  );

  testWidgets('customer account cannot enter the provider setup flow', (
    tester,
  ) async {
    final repository = _FakeAuthOperations()
      ..restoredAccount = _customerAccount;
    final cubit = AuthCubit(repository);
    final router = _router('/provider-setup');
    addTearDown(router.dispose);
    addTearDown(cubit.close);
    await cubit.restoreSession();

    await tester.pumpWidget(_app(cubit, router));
    await tester.pumpAndSettle();

    expect(find.text('هذه الصفحة متاحة لمقدمي الخدمة فقط.'), findsOneWidget);
    expect(find.text('محتوى مقدم الخدمة المحمي'), findsNothing);
  });

  testWidgets('provider account cannot enter customer active bookings', (
    tester,
  ) async {
    final repository = _FakeAuthOperations()
      ..restoredAccount = _providerAccount;
    final cubit = AuthCubit(repository);
    final router = _router('/customer-active-bookings');
    addTearDown(router.dispose);
    addTearDown(cubit.close);
    await cubit.restoreSession();

    await tester.pumpWidget(_app(cubit, router));
    await tester.pumpAndSettle();

    expect(find.text('هذه الصفحة متاحة للعملاء فقط.'), findsOneWidget);
    expect(find.text('محتوى حجوزات العميل'), findsNothing);
  });

  testWidgets(
    'home explains notifications and requests permission after login',
    (tester) async {
      final remote = _NotificationDeviceRemote();
      final permissionSession = _FakeNotificationPermissionSession();
      final lifecycle = NotificationAuthLifecycleAdapter(
        NotificationRegistrationCoordinator(
          deviceIdStore: _NotificationDeviceIdStore(),
          repository: DeviceRegistrationRepository(remote),
          tokenSource: _NotificationTokenSource(),
        ),
        permissionAdapter: NotificationPermissionLoginAdapter(
          permissionSession,
        ),
      );
      final repository = _FakeAuthOperations()
        ..restoredAccount = _customerAccount;
      final cubit = AuthCubit(repository, notificationLifecycle: lifecycle);
      final router = _router('/');
      addTearDown(router.dispose);
      addTearDown(cubit.close);

      await tester.pumpWidget(_app(cubit, router));
      await tester.pumpAndSettle();

      expect(find.text('إشعارات تحديثات الحجوزات'), findsOneWidget);
      expect(
        find.text(
          'فعّل الإشعارات لتعرف التحديثات المهمة عن طلبات الخدمات وحالة '
          'الحجز. يمكنك تغيير الإذن لاحقًا من إعدادات Android.',
        ),
        findsOneWidget,
      );
      expect(permissionSession.permissionRequested, isFalse);

      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();

      expect(permissionSession.permissionRequested, isTrue);
      expect(remote.registeredTokens, ['fcm-token']);
    },
  );

  testWidgets('provider account can enter the provider setup flow', (
    tester,
  ) async {
    final repository = _FakeAuthOperations()
      ..restoredAccount = _providerAccount;
    final cubit = AuthCubit(repository);
    final router = _router('/provider-setup');
    addTearDown(router.dispose);
    addTearDown(cubit.close);
    await cubit.restoreSession();

    await tester.pumpWidget(_app(cubit, router));
    await tester.pumpAndSettle();

    expect(find.text('محتوى مقدم الخدمة المحمي'), findsOneWidget);
    expect(find.text('هذه الصفحة متاحة لمقدمي الخدمة فقط.'), findsNothing);
  });

  testWidgets('password reset uses the email OTP flow and returns to sign-in', (
    tester,
  ) async {
    final repository = _FakeAuthOperations();
    final cubit = AuthCubit(repository);
    final router = _router('/auth/forgot-password');
    addTearDown(router.dispose);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit, router));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'mona@example.com',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'إرسال رمز الاستعادة'));
    await tester.pumpAndSettle();

    expect(find.text('تعيين كلمة مرور جديدة'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '123456');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'new-password-123',
    );
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'new-password-123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'تغيير كلمة المرور'));
    await tester.pumpAndSettle();

    expect(find.byType(SignInScreen), findsOneWidget);
    expect(repository.passwordResetEmails, ['mona@example.com']);
    expect(repository.completedPasswordResets, [
      {
        'email': 'mona@example.com',
        'code': '123456',
        'newPassword': 'new-password-123',
      },
    ]);
  });

  testWidgets('sign-in shows loading then safe API error', (tester) async {
    final completion = Completer<AuthAccount?>();
    final repository = _FakeAuthOperations()
      ..signInBehavior = (_, _) => completion.future;
    final cubit = AuthCubit(repository);
    final router = _router('/auth/sign-in');
    addTearDown(router.dispose);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit, router));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'user@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    completion.completeError(
      const ApiException(
        message: 'internal diagnostic',
        code: 'SERVICE_UNAVAILABLE',
        statusCode: 503,
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(
      find.text('الخدمة غير متاحة مؤقتًا. حاول مرة أخرى لاحقًا.'),
      findsOneWidget,
    );
    expect(find.text('internal diagnostic'), findsNothing);
  });

  testWidgets('registration OTP retry reuses its key and opens the app', (
    tester,
  ) async {
    final repository = _FakeAuthOperations();
    final cubit = AuthCubit(repository);
    final draft = RegistrationDraft(
      fullName: 'منى حسن',
      email: 'mona@example.com',
      password: 'long-password',
      role: 'provider',
    );
    await cubit.startRegistration(draft);
    repository.verifyRegistrationBehavior = (draft, code, key) async {
      repository.verificationKeys.add(key);
      if (repository.verificationKeys.length == 1) {
        throw const ApiException(
          message: 'temporary failure',
          code: 'SERVICE_UNAVAILABLE',
          statusCode: 503,
        );
      }
      return _providerAccount;
    };
    final router = _router('/auth/verify-email');
    addTearDown(router.dispose);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit, router));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField).first, '012345');
    await tester.tap(find.widgetWithText(FilledButton, 'تأكيد وإنشاء الحساب'));
    await tester.pump();
    await tester.pump();

    expect(
      find.text('الخدمة غير متاحة مؤقتًا. حاول مرة أخرى لاحقًا.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'تأكيد وإنشاء الحساب'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(repository.verificationKeys, hasLength(2));
    expect(repository.verificationKeys.first, repository.verificationKeys.last);
    expect(find.text('أهلًا منى حسن'), findsOneWidget);
    expect(find.text('حساب مقدم خدمة'), findsOneWidget);
    expect(find.text('تقييمات العملاء والردود'), findsOneWidget);

    await tester.ensureVisible(find.text('تقييمات العملاء والردود'));
    await tester.tap(find.text('تقييمات العملاء والردود'));
    await tester.pumpAndSettle();
    expect(find.text('ملف مقدم الخدمة provider-1'), findsOneWidget);
  });
}

Widget _app(AuthCubit cubit, GoRouter router) => BlocProvider.value(
  value: cubit,
  child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
);

GoRouter _router(String initialLocation) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: '/', builder: (context, state) => const AuthGateScreen()),
    GoRoute(
      path: '/auth/sign-in',
      builder: (context, state) => const SignInScreen(),
    ),
    GoRoute(
      path: '/auth/register',
      builder: (context, state) => const RegistrationScreen(),
    ),
    GoRoute(
      path: '/auth/verify-email',
      builder: (context, state) => const RegistrationVerificationScreen(),
    ),
    GoRoute(
      path: '/auth/forgot-password',
      builder: (context, state) => const PasswordResetRequestScreen(),
    ),
    GoRoute(
      path: '/auth/reset-password',
      builder: (context, state) => const PasswordResetScreen(),
    ),
    GoRoute(
      path: '/provider-setup',
      builder: (context, state) => const AuthenticatedAppRoute(
        providerOnly: true,
        child: Text('محتوى مقدم الخدمة المحمي'),
      ),
    ),
    GoRoute(
      path: '/providers/:providerId',
      builder: (context, state) =>
          Text('ملف مقدم الخدمة ${state.pathParameters['providerId']}'),
    ),
    GoRoute(
      path: '/customer-active-bookings',
      builder: (context, state) => const AuthenticatedAppRoute(
        customerOnly: true,
        child: Text('محتوى حجوزات العميل'),
      ),
    ),
  ],
);

class _FakeAuthOperations implements AuthOperations {
  int signInCalls = 0;
  final List<String> verificationKeys = [];
  final List<String> passwordResetEmails = [];
  final List<Map<String, String>> completedPasswordResets = [];
  AuthAccount? restoredAccount;
  Future<void> Function(RegistrationDraft draft)? registrationBehavior;
  Future<AuthAccount?> Function(String email, String password)? signInBehavior;
  Future<AuthAccount> Function(
    RegistrationDraft draft,
    String code,
    String idempotencyKey,
  )?
  verifyRegistrationBehavior;

  @override
  Future<void> signOut() async {}

  @override
  Future<AuthAccount?> restoreSession() async => restoredAccount;

  @override
  Future<AuthAccount?> signIn(String email, String password) {
    signInCalls++;
    return signInBehavior?.call(email, password) ??
        Future.value(_customerAccount);
  }

  @override
  Future<void> startRegistration(RegistrationDraft draft) =>
      registrationBehavior?.call(draft) ?? Future<void>.value();

  @override
  Future<void> resendRegistrationOtp(String email) async {}

  @override
  Future<AuthAccount> verifyRegistration(
    RegistrationDraft draft,
    String code,
    String idempotencyKey,
  ) =>
      verifyRegistrationBehavior?.call(draft, code, idempotencyKey) ??
      Future.value(_providerAccount);

  @override
  Future<void> requestPasswordResetOtp(String email) async {
    passwordResetEmails.add(email);
  }

  @override
  Future<void> resendPasswordResetOtp(String email) async {}

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
    required String idempotencyKey,
  }) async {
    completedPasswordResets.add({
      'email': email,
      'code': code,
      'newPassword': newPassword,
    });
  }
}

class _FakeNotificationPermissionSession
    implements NotificationPermissionSession {
  bool permissionRequested = false;

  @override
  Future<void> initialize() async {}

  @override
  bool get shouldExplainPermission => true;

  @override
  Future<void> markExplanationPresented() async {}

  @override
  Future<void> requestPermission() async => permissionRequested = true;
}

class _NotificationDeviceIdStore implements DeviceIdStore {
  @override
  Future<String?> read() async => 'installation-1';

  @override
  Future<String> getOrCreate() async => 'installation-1';
}

class _NotificationTokenSource implements FcmTokenSource {
  @override
  Future<String?> getToken() async => 'fcm-token';

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
}

class _NotificationDeviceRemote implements DeviceRegistrationRemoteDataSource {
  final registeredTokens = <String>[];

  @override
  Future<Map<String, dynamic>> register(
    String path,
    Map<String, Object?> body, {
    required RequestOptions options,
  }) async {
    registeredTokens.add(body['fcmToken']! as String);
    return const {'deviceId': 'installation-1', 'active': true};
  }

  @override
  Future<Map<String, dynamic>> deactivate(
    String path, {
    required RequestOptions options,
  }) async => const {'deviceId': 'installation-1', 'active': false};
}

const _customerAccount = AuthAccount(
  accountId: 'customer-1',
  fullName: 'منى حسن',
  email: 'mona@example.com',
  role: 'customer',
);

const _providerAccount = AuthAccount(
  accountId: 'provider-1',
  fullName: 'منى حسن',
  email: 'mona@example.com',
  role: 'provider',
);
