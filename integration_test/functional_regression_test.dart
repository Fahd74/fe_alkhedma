import 'package:fe_alkhedma/features/discovery/application/discovery_cubit.dart';
import 'package:fe_alkhedma/features/discovery/domain/discovery_models.dart';
import 'package:fe_alkhedma/features/discovery/presentation/discovery_screen.dart';
import 'package:fe_alkhedma/features/discovery/presentation/provider_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/features/booking/booking_history_review_test.dart' as booking;
import '../test/features/chat_screen_test.dart' as chat;
import '../test/features/discovery/discovery_test_fakes.dart';
import '../test/features/reviews/review_screen_test.dart' as reviews;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  booking.main();
  chat.main();
  reviews.main();

  testWidgets('Arabic discovery shows the last sync for stale data', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final lastSync = DateTime.utc(2026, 12, 20, 5);
    final repository = FakeDiscoveryRepository(
      defaultAddress: const CustomerDefaultAddress(
        governorateId: 'gov-cairo',
        cityArea: 'Nasr City',
        street: 'Example',
        buildingNumber: '12',
      ),
      searchPages: [
        DiscoverySearchPage(
          items: [testCard()],
          hasMore: false,
          isStale: true,
          lastSyncedAt: lastSync,
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: BlocProvider(
            create: (_) => DiscoveryCubit(repository),
            child: DiscoveryScreen(
              catalogue: testCatalogue(),
              repository: repository,
              onProviderSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('آخر مزامنة ${formatSyncTime(lastSync)}'),
      findsOneWidget,
    );
  });
}
