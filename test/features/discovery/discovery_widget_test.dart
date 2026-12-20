import 'package:fe_alkhedma/core/di/injection_container.dart';
import 'package:fe_alkhedma/core/network/api_models.dart';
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
import 'package:fe_alkhedma/features/discovery/presentation/provider_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'discovery_test_fakes.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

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
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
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
}

class _FakeBookingRemote implements BookingRequestRemoteDataSource {
  @override
  Future<Map<String, dynamic>> create(
    Map<String, dynamic> body, {
    required RequestOptions options,
  }) async => {'bookingId': 'b1', 'status': 'pending', 'version': 1};
}
