import 'dart:async';

import 'package:fe_alkhedma/core/di/injection_container.dart';
import 'package:fe_alkhedma/core/network/api_models.dart';
import 'package:fe_alkhedma/features/authentication/application/auth_cubit.dart';
import 'package:fe_alkhedma/features/authentication/data/auth_repository.dart';
import 'package:fe_alkhedma/features/authentication/domain/auth_models.dart';
import 'package:fe_alkhedma/features/booking/data/booking_draft_repository.dart';
import 'package:fe_alkhedma/features/booking/data/booking_request_repository.dart';
import 'package:fe_alkhedma/features/booking/presentation/booking_request_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:fe_alkhedma/features/discovery/application/discovery_cubit.dart';
import 'package:fe_alkhedma/features/discovery/application/provider_details_cubit.dart';
import 'package:fe_alkhedma/features/discovery/domain/discovery_models.dart';
import 'package:fe_alkhedma/features/discovery/domain/discovery_repository.dart';
import 'package:fe_alkhedma/features/discovery/presentation/customer_shell_screen.dart';
import 'package:fe_alkhedma/features/discovery/presentation/discovery_screen.dart';
import 'package:fe_alkhedma/features/discovery/presentation/provider_card.dart';
import 'package:fe_alkhedma/features/discovery/presentation/provider_details_screen.dart';
import 'package:fe_alkhedma/features/reviews/presentation/review_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'discovery_test_fakes.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

/// ProviderDetailsRouteScreen watches AuthCubit (provided at the app root
/// in production) to decide owner-only reply access.
Future<AuthCubit> _customerAuthCubit() async {
  final cubit = AuthCubit(
    _FakeAuthOperations(
      const AuthAccount(
        accountId: 'customer-1',
        fullName: 'عميل',
        email: 'customer@example.test',
        role: 'customer',
      ),
    ),
  );
  await cubit.restoreSession();
  return cubit;
}

const _defaultAddress = CustomerDefaultAddress(
  governorateId: 'gov-cairo',
  cityArea: 'Nasr City',
  street: 'Example',
  buildingNumber: '12',
);

void main() {
  testWidgets('discovery shows cards with approved fields and stale banner', (
    tester,
  ) async {
    final repository = FakeDiscoveryRepository(
      defaultAddress: _defaultAddress,
      searchPages: [
        DiscoverySearchPage(
          items: [
            testCard(),
            testCard(
              id: 'provider-2',
              name: 'محمد علي',
              rating: null,
              reviewCount: 0,
            ),
          ],
          hasMore: false,
          isStale: true,
          lastSyncedAt: DateTime.utc(2026, 12, 20, 5),
        ),
      ],
    );
    ProviderCardData? selected;
    await tester.pumpWidget(
      _wrap(
        BlocProvider(
          create: (_) => DiscoveryCubit(repository),
          child: DiscoveryScreen(
            catalogue: testCatalogue(),
            repository: repository,
            onProviderSelected: (card) => selected = card,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('أحمد محمد'), findsOneWidget);
    expect(find.text('سباكة'), findsWidgets);
    expect(find.textContaining('يبدأ من 150'), findsWidgets);
    expect(find.textContaining('لا مراجعات بعد'), findsOneWidget);
    expect(find.textContaining('بيانات محفوظة'), findsOneWidget);
    expect(find.textContaining('نهاية النتائج'), findsOneWidget);

    await tester.tap(find.text('أحمد محمد'));
    expect(selected!.providerId, 'provider-1');
  });

  testWidgets('category filter and sort controls re-search', (tester) async {
    final repository = FakeDiscoveryRepository(
      defaultAddress: _defaultAddress,
      searchPages: [
        const DiscoverySearchPage(items: [], hasMore: false),
        DiscoverySearchPage(items: [testCard()], hasMore: false),
        DiscoverySearchPage(items: [testCard()], hasMore: false),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        BlocProvider(
          create: (_) => DiscoveryCubit(repository),
          child: DiscoveryScreen(
            catalogue: testCatalogue(),
            repository: repository,
            onProviderSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('لا توجد نتائج مطابقة'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'سباكة'));
    await tester.pumpAndSettle();
    expect(repository.searchCalls.last.categoryId, 'cat-plumbing');
    expect(find.text('أحمد محمد'), findsOneWidget);
  });

  testWidgets('details shows design sections, reviews and request action', (
    tester,
  ) async {
    final repository = FakeDiscoveryRepository(
      reviewsPages: [
        DiscoveryReviewsPage(items: [testReview()], hasMore: false),
      ],
    );
    ProviderDetailsData? requested;
    await tester.pumpWidget(
      _wrap(
        BlocProvider(
          create: (_) =>
              ProviderDetailsCubit(repository, providerId: 'provider-1'),
          child: ProviderDetailsScreen(
            catalogue: testCatalogue(),
            repository: repository,
            onRequestService: (details) => requested = details,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('أحمد محمد'), findsOneWidget);
    expect(find.textContaining('32 تقييم'), findsOneWidget);
    expect(find.text('الخدمة والسعر الاسترشادي'), findsOneWidget);
    expect(find.text('مناطق العمل'), findsOneWidget);
    expect(find.text('القاهرة'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('آخر التقييمات'), 200);
    expect(find.text('عمل شغل نظيف وسريع.'), findsOneWidget);
    expect(find.text('رد مقدم الخدمة'), findsOneWidget);

    await tester.tap(find.text('طلب خدمة'));
    expect(requested!.providerId, 'provider-1');
    expect(requested!.serviceCategoryId, 'cat-plumbing');
  });

  testWidgets('details with no reviews shows empty reviews state', (
    tester,
  ) async {
    final repository = FakeDiscoveryRepository();
    await tester.pumpWidget(
      _wrap(
        BlocProvider(
          create: (_) =>
              ProviderDetailsCubit(repository, providerId: 'provider-1'),
          child: ProviderDetailsScreen(
            catalogue: testCatalogue(),
            repository: repository,
            onRequestService: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('لا توجد تقييمات بعد'), 200);
    expect(find.text('لا توجد تقييمات بعد'), findsOneWidget);
  });

  testWidgets('provider owner can reply to an unreplied review', (
    tester,
  ) async {
    final repository = FakeDiscoveryRepository(
      reviewsPages: [
        DiscoveryReviewsPage(
          items: [testReview(withReply: false)],
          hasMore: false,
        ),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        BlocProvider(
          create: (_) =>
              ProviderDetailsCubit(repository, providerId: 'provider-1'),
          child: ProviderDetailsScreen(
            catalogue: testCatalogue(),
            repository: repository,
            isProviderOwner: true,
            onRequestService: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('الرد على التقييم'), 200);

    expect(find.text('الرد على التقييم'), findsOneWidget);
    expect(find.text('طلب خدمة'), findsNothing);
  });

  testWidgets('provider owner cannot reply a second time', (tester) async {
    final repository = FakeDiscoveryRepository(
      reviewsPages: [
        DiscoveryReviewsPage(items: [testReview()], hasMore: false),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        BlocProvider(
          create: (_) =>
              ProviderDetailsCubit(repository, providerId: 'provider-1'),
          child: ProviderDetailsScreen(
            catalogue: testCatalogue(),
            repository: repository,
            isProviderOwner: true,
            onRequestService: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('رد مقدم الخدمة'), 200);

    expect(find.text('رد مقدم الخدمة'), findsOneWidget);
    expect(find.text('الرد على التقييم'), findsNothing);
  });

  testWidgets('non-owner cannot reply to an unreplied review', (tester) async {
    final repository = FakeDiscoveryRepository(
      reviewsPages: [
        DiscoveryReviewsPage(
          items: [testReview(withReply: false)],
          hasMore: false,
        ),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        BlocProvider(
          create: (_) =>
              ProviderDetailsCubit(repository, providerId: 'provider-1'),
          child: ProviderDetailsScreen(
            catalogue: testCatalogue(),
            repository: repository,
            isProviderOwner: false,
            onRequestService: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('عمل شغل نظيف وسريع.'), 200);

    expect(find.text('الرد على التقييم'), findsNothing);
    expect(find.text('طلب خدمة'), findsOneWidget);
  });

  testWidgets(
    'owner taps reply, navigates with review args, returning refreshes '
    'and the published reply replaces the entry',
    (tester) async {
      final repository = FakeDiscoveryRepository(
        reviewsPages: [
          DiscoveryReviewsPage(
            items: [testReview(withReply: false)],
            hasMore: false,
          ),
          DiscoveryReviewsPage(items: [testReview()], hasMore: false),
        ],
      );
      final replyArgs = <ProviderReplyRouteArgs>[];
      final router = GoRouter(
        initialLocation: '/providers/provider-1',
        routes: [
          GoRoute(
            path: '/providers/:providerId',
            builder: (context, state) => BlocProvider(
              create: (_) =>
                  ProviderDetailsCubit(repository, providerId: 'provider-1'),
              child: ProviderDetailsScreen(
                catalogue: testCatalogue(),
                repository: repository,
                isProviderOwner: true,
                onRequestService: (_) {},
              ),
            ),
          ),
          GoRoute(
            path: '/reviews/:reviewId/reply',
            builder: (context, state) {
              replyArgs.add(state.extra! as ProviderReplyRouteArgs);
              return Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => context.pop(),
                    child: const Text('رجوع من الرد'),
                  ),
                ),
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          builder: (context, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('الرد على التقييم'), 200);
      final reviewsCallsBeforeTap = repository.reviewsCallCount;

      await tester.tap(find.text('الرد على التقييم'));
      await tester.pumpAndSettle();

      expect(find.text('رجوع من الرد'), findsOneWidget);
      expect(replyArgs, hasLength(1));
      expect(replyArgs.single.reviewId, 'review-1');
      expect(replyArgs.single.customerName, 'منى حسن');
      expect(replyArgs.single.existingReview?.hasReply, isFalse);

      await tester.tap(find.text('رجوع من الرد'));
      await tester.pumpAndSettle();

      expect(repository.reviewsCallCount, greaterThan(reviewsCallsBeforeTap));
      await tester.scrollUntilVisible(find.text('رد مقدم الخدمة'), 200);
      expect(find.text('شكرًا لثقتك.'), findsOneWidget);
      expect(find.text('الرد على التقييم'), findsNothing);
    },
  );

  testWidgets('customer shell has four tabs with placeholders', (tester) async {
    final repository = FakeDiscoveryRepository(
      defaultAddress: _defaultAddress,
      searchPages: [
        DiscoverySearchPage(items: [testCard()], hasMore: false),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        CustomerShellScreen(
          account: const AuthAccount(
            accountId: 'owner-a',
            fullName: 'منى حسن',
            email: 'customer@example.com',
            role: 'customer',
          ),
          repository: repository,
          catalogueLoader: () async => testCatalogue(),
          bookingsChild: const Scaffold(body: Text('حجوزاتي هنا')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('أحمد محمد'), findsOneWidget);
    expect(find.text('الرئيسية'), findsWidgets);
    expect(find.text('حجوزاتي'), findsOneWidget);
    expect(find.text('محادثاتي'), findsOneWidget);
    expect(find.text('حسابي'), findsOneWidget);

    await tester.tap(find.text('محادثاتي'));
    await tester.pumpAndSettle();
    expect(find.text('قريبًا'), findsOneWidget);

    await tester.tap(find.text('حجوزاتي'));
    await tester.pumpAndSettle();
    expect(find.text('حجوزاتي هنا'), findsOneWidget);
  });

  testWidgets('request service hands real booking args to booking route', (
    tester,
  ) async {
    final repository = FakeDiscoveryRepository(defaultAddress: _defaultAddress);
    BookingRequestRouteArgs? captured;
    if (!sl.isRegistered<BookingRequestRepository>()) {
      sl.registerSingleton<BookingRequestRepository>(
        BookingRequestRepository(_FakeBookingRemote()),
      );
    }
    if (!sl.isRegistered<BookingDraftPersistence>()) {
      sl.registerSingleton<BookingDraftPersistence>(
        const UnavailableBookingDraftPersistence(),
      );
    }
    final router = GoRouter(
      initialLocation: '/providers/provider-1',
      routes: [
        GoRoute(
          path: '/providers/:providerId',
          builder: (context, state) => ProviderDetailsRouteScreen(
            args: ProviderDetailsRouteArgs(
              providerId: 'provider-1',
              repository: repository,
              catalogue: testCatalogue(),
              ownerUid: 'owner-a',
            ),
          ),
        ),
        GoRoute(
          path: '/bookings/new',
          builder: (context, state) {
            captured = state.extra as BookingRequestRouteArgs;
            return const Scaffold(body: Text('شاشة الحجز'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    final authCubit = await _customerAuthCubit();
    addTearDown(authCubit.close);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => BlocProvider.value(
          value: authCubit,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('طلب خدمة'));
    await tester.pumpAndSettle();

    expect(find.text('شاشة الحجز'), findsOneWidget);
    expect(captured!.providerId, 'provider-1');
    expect(captured!.providerServiceId, 'provider-1');
    expect(captured!.providerName, 'أحمد محمد');
    expect(captured!.serviceName, 'سباكة');
    expect(captured!.ownerUid, 'owner-a');
    expect(captured!.defaultAddress!.governorateId, 'gov-cairo');
  });

  testWidgets('customer shell logout works from home and profile tab', (
    tester,
  ) async {
    var signOuts = 0;
    final repository = FakeDiscoveryRepository(
      defaultAddress: _defaultAddress,
      searchPages: [
        DiscoverySearchPage(items: [testCard()], hasMore: false),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        CustomerShellScreen(
          account: const AuthAccount(
            accountId: 'acc-1',
            fullName: 'منى حسن',
            email: 'customer@example.com',
            role: 'customer',
          ),
          ownerUid: 'firebase-uid-1',
          repository: repository,
          catalogueLoader: () async => testCatalogue(),
          bookingsChild: const Scaffold(body: Text('حجوزاتي هنا')),
          onSignOut: () => signOuts++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('تسجيل الخروج'));
    expect(signOuts, 1);

    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تسجيل الخروج'));
    expect(signOuts, 2);
  });

  testWidgets('governorate dropdown updates after async default address load', (
    tester,
  ) async {
    final completer = Completer<CustomerDefaultAddress?>();
    final repository = FakeDiscoveryRepository(
      onLoadDefaultAddress: () => completer.future,
      searchPages: [
        DiscoverySearchPage(items: [testCard()], hasMore: false),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        BlocProvider(
          create: (_) => DiscoveryCubit(repository),
          child: DiscoveryScreen(
            catalogue: testCatalogue(),
            repository: repository,
            onProviderSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    completer.complete(_defaultAddress);
    await tester.pumpAndSettle();

    expect(find.text('القاهرة'), findsOneWidget);
  });

  testWidgets('unknown default governorate does not crash dropdown', (
    tester,
  ) async {
    final repository = FakeDiscoveryRepository(
      defaultAddress: const CustomerDefaultAddress(
        governorateId: 'gov-unknown',
        cityArea: 'Area',
        street: 'Street',
        buildingNumber: '1',
      ),
      searchPages: [const DiscoverySearchPage(items: [], hasMore: false)],
    );
    await tester.pumpWidget(
      _wrap(
        BlocProvider(
          create: (_) => DiscoveryCubit(repository),
          child: DiscoveryScreen(
            catalogue: testCatalogue(),
            repository: repository,
            onProviderSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProviderAvatar resolves picture URL only once across rebuilds', (
    tester,
  ) async {
    final repository = FakeDiscoveryRepository(pictureUrl: null);
    await tester.pumpWidget(
      _wrap(
        Column(
          children: [
            ProviderAvatar(repository: repository, mediaAssetId: 'asset-1'),
            const Text('v1'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.pictureCallCount, 1);

    await tester.pumpWidget(
      _wrap(
        Column(
          children: [
            ProviderAvatar(repository: repository, mediaAssetId: 'asset-1'),
            const Text('v2'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.pictureCallCount, 1);
  });

  testWidgets('search field enforces 100 character maximum', (tester) async {
    final repository = FakeDiscoveryRepository(defaultAddress: _defaultAddress);
    await tester.pumpWidget(
      _wrap(
        BlocProvider(
          create: (_) => DiscoveryCubit(repository),
          child: DiscoveryScreen(
            catalogue: testCatalogue(),
            repository: repository,
            onProviderSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final longInput = 'أ' * 120;
    await tester.enterText(find.byType(TextFormField).first, longInput);
    await tester.pump();
    final field = tester.widget<TextFormField>(
      find.byType(TextFormField).first,
    );
    expect(field.controller!.text.length, 100);
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('empty state supports pull-to-refresh', (tester) async {
    final repository = FakeDiscoveryRepository(
      defaultAddress: _defaultAddress,
      searchPages: [const DiscoverySearchPage(items: [], hasMore: false)],
    );
    await tester.pumpWidget(
      _wrap(
        BlocProvider(
          create: (_) => DiscoveryCubit(repository),
          child: DiscoveryScreen(
            catalogue: testCatalogue(),
            repository: repository,
            onProviderSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('لا توجد نتائج مطابقة'), findsOneWidget);

    await tester.drag(find.text('لا توجد نتائج مطابقة'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(repository.searchForceRefreshCalls.last, isTrue);
  });

  testWidgets(
    'details shows stale sync time, semantics, refresh, no overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final syncedAt = DateTime.utc(2026, 12, 20, 5, 30);
      final repository = FakeDiscoveryRepository(
        onGetDetails: (providerId, {required forceRefresh}) async =>
            ProviderDetailsResult(
              details: ProviderDetailsData(
                providerId: providerId,
                providerName: 'أحمد محمد',
                serviceCategoryId: 'cat-plumbing',
                startingPricePiastres: 1500000,
                governorates: const [
                  ProviderGovernorate(id: 'gov-cairo', name: 'Cairo'),
                ],
                workingDays: const [
                  WorkingDay(
                    weekday: 1,
                    periods: [
                      WorkingPeriod(startTime: '09:00', endTime: '12:00'),
                      WorkingPeriod(startTime: '14:00', endTime: '22:00'),
                    ],
                  ),
                ],
                averageRating: 4.8,
                reviewCount: 32,
                hasReviews: true,
                yearsOfExperience: 2,
              ),
              isStale: true,
              lastSyncedAt: syncedAt,
            ),
        reviewsPages: [
          DiscoveryReviewsPage(items: [testReview()], hasMore: false),
        ],
      );

      await tester.pumpWidget(
        _wrap(
          BlocProvider(
            create: (_) =>
                ProviderDetailsCubit(repository, providerId: 'provider-1'),
            child: ProviderDetailsScreen(
              catalogue: testCatalogue(),
              repository: repository,
              onRequestService: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('آخر مزامنة'), findsOneWidget);
      expect(find.textContaining('سنتين'), findsOneWidget);
      expect(
        find.bySemanticsLabel('التقييم 4.8 من 5، 32 تقييم'),
        findsOneWidget,
      );

      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(repository.detailsForceRefreshCalls.last, isTrue);

      await tester.scrollUntilVisible(find.text('رد مقدم الخدمة'), 200);
      expect(find.bySemanticsLabel('التقييم 5 من 5'), findsOneWidget);
    },
  );

  testWidgets('request service guards against rapid double tap', (
    tester,
  ) async {
    final addressCompleter = Completer<CustomerDefaultAddress?>();
    var pushCount = 0;
    final authCubit = AuthCubit(
      _FakeAuthOperations(
        const AuthAccount(
          accountId: 'customer-1',
          fullName: 'عميل',
          email: 'customer@example.test',
          role: 'customer',
        ),
      ),
    );
    await authCubit.restoreSession();
    addTearDown(authCubit.close);
    final repository = FakeDiscoveryRepository(
      onLoadDefaultAddress: () => addressCompleter.future,
    );
    if (!sl.isRegistered<BookingRequestRepository>()) {
      sl.registerSingleton<BookingRequestRepository>(
        BookingRequestRepository(_FakeBookingRemote()),
      );
    }
    if (!sl.isRegistered<BookingDraftPersistence>()) {
      sl.registerSingleton<BookingDraftPersistence>(
        const UnavailableBookingDraftPersistence(),
      );
    }
    final router = GoRouter(
      initialLocation: '/providers/provider-1',
      routes: [
        GoRoute(
          path: '/providers/:providerId',
          builder: (context, state) => ProviderDetailsRouteScreen(
            args: ProviderDetailsRouteArgs(
              providerId: 'provider-1',
              repository: repository,
              catalogue: testCatalogue(),
              ownerUid: 'owner-a',
            ),
          ),
        ),
        GoRoute(
          path: '/bookings/new',
          builder: (context, state) {
            pushCount++;
            return const Scaffold(body: Text('شاشة الحجز'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => BlocProvider.value(
          value: authCubit,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('طلب خدمة'));
    await tester.pump();
    // Second tap while loading must be ignored.
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    addressCompleter.complete(_defaultAddress);
    await tester.pumpAndSettle();
    expect(pushCount, 1);
  });

  testWidgets('deep link wrapper loads details without route extra', (
    tester,
  ) async {
    final repository = FakeDiscoveryRepository(
      reviewsPages: [
        DiscoveryReviewsPage(items: [testReview()], hasMore: false),
      ],
    );
    final authCubit = await _customerAuthCubit();
    addTearDown(authCubit.close);
    await tester.pumpWidget(
      _wrap(
        BlocProvider.value(
          value: authCubit,
          child: ProviderDetailsDeepLinkScreen(
            providerId: 'provider-1',
            ownerUid: 'firebase-uid-1',
            repository: repository,
            catalogueLoader: () async => testCatalogue(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('أحمد محمد'), findsOneWidget);
    expect(find.text('الخدمة والسعر الاسترشادي'), findsOneWidget);
  });
}

class _FakeBookingRemote implements BookingRequestRemoteDataSource {
  @override
  Future<Map<String, dynamic>> create(
    Map<String, dynamic> body, {
    required RequestOptions options,
  }) async => {'bookingId': 'b1', 'status': 'pending', 'version': 1};
}

class _FakeAuthOperations implements AuthOperations {
  const _FakeAuthOperations(this.account);

  final AuthAccount account;

  @override
  Future<AuthAccount?> restoreSession() async => account;

  @override
  Future<AuthAccount?> signIn(String email, String password) async => account;

  @override
  Future<void> signOut() async {}

  @override
  Future<void> startRegistration(RegistrationDraft draft) async {}

  @override
  Future<void> resendRegistrationOtp(String email) async {}

  @override
  Future<AuthAccount> verifyRegistration(
    RegistrationDraft draft,
    String code,
    String idempotencyKey,
  ) async => account;

  @override
  Future<void> requestPasswordResetOtp(String email) async {}

  @override
  Future<void> resendPasswordResetOtp(String email) async {}

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
    required String idempotencyKey,
  }) async {}
}
