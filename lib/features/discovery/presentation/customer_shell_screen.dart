import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/reference_catalogue.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/storage/cache_refresh_coordinator.dart';
import '../../../core/storage/encrypted_storage_service.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_tab_bar.dart';
import '../../authentication/domain/auth_models.dart';
import '../../booking/application/booking_cubit.dart';
import '../../booking/data/booking_draft_repository.dart';
import '../../booking/data/booking_request_repository.dart';
import '../../booking/domain/booking_request.dart';
import '../../booking/presentation/booking_history_screen.dart';
import '../../booking/presentation/booking_request_screen.dart';
import '../application/discovery_cubit.dart';
import '../application/provider_details_cubit.dart';
import '../data/cached_discovery_repository.dart';
import '../data/discovery_cache_store.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';
import 'discovery_screen.dart';
import 'provider_details_screen.dart';

/// Builds the production discovery repository for a signed-in customer:
/// network repository wrapped with the account-scoped cache.
DiscoveryRepository buildCustomerDiscoveryRepository(String ownerUid) {
  return CachedDiscoveryRepository(
    remote: sl<DiscoveryRepository>(),
    coordinator: sl<CacheRefreshCoordinator>(),
    store: EncryptedDiscoveryCacheStore(sl<Future<EncryptedStorageService>>()),
    ownerUid: ownerUid,
  );
}

/// Customer shell with the four approved tabs (design screenshots):
/// الرئيسية (discovery), حجوزاتي, محادثاتي (placeholder), حسابي (placeholder).
class CustomerShellScreen extends StatefulWidget {
  const CustomerShellScreen({
    required this.account,
    this.repository,
    this.catalogueLoader,
    this.bookingsChild,
    super.key,
  });

  final AuthAccount account;
  final DiscoveryRepository? repository;
  final Future<ReferenceCatalogue> Function()? catalogueLoader;
  final Widget? bookingsChild;

  @override
  State<CustomerShellScreen> createState() => _CustomerShellScreenState();
}

class _CustomerShellScreenState extends State<CustomerShellScreen> {
  AppTab _selected = AppTab.home;
  late final DiscoveryRepository? _repository = _resolveRepository();

  DiscoveryRepository? _resolveRepository() {
    if (widget.repository != null) return widget.repository;
    try {
      return buildCustomerDiscoveryRepository(widget.account.accountId);
    } catch (_) {
      // Startup dependency failure must not crash the home shell.
      return null;
    }
  }

  late Future<ReferenceCatalogue> _catalogueFuture =
      (widget.catalogueLoader ?? ReferenceCatalogue.load)();

  void _openDetails(ReferenceCatalogue catalogue, ProviderCardData card) {
    final repository = _repository;
    if (repository == null) return;
    context.push(
      '/providers/${Uri.encodeComponent(card.providerId)}',
      extra: ProviderDetailsRouteArgs(
        providerId: card.providerId,
        repository: repository,
        catalogue: catalogue,
        ownerUid: widget.account.accountId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<ReferenceCatalogue>(
        future: _catalogueFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: Text('جارٍ التحميل'));
          }
          if (snapshot.hasError || snapshot.data == null) {
            return AppErrorState(
              message: 'تعذر تحميل بيانات الفئات والمحافظات.',
              onRetry: () => setState(() {
                _catalogueFuture =
                    (widget.catalogueLoader ?? ReferenceCatalogue.load)();
              }),
            );
          }
          final catalogue = snapshot.data!;
          final repository = _repository;
          if (repository == null) {
            return const AppErrorState(
              message: 'تعذر تجهيز خدمة الاكتشاف، أعد تشغيل التطبيق.',
            );
          }
          return IndexedStack(
            index: _tabIndex(_selected),
            children: [
              BlocProvider<DiscoveryCubit>(
                create: (_) => DiscoveryCubit(repository),
                child: DiscoveryScreen(
                  catalogue: catalogue,
                  repository: repository,
                  onProviderSelected: (card) => _openDetails(catalogue, card),
                ),
              ),
              widget.bookingsChild ??
                  BlocProvider<BookingCubit>(
                    create: (_) => sl<BookingCubit>(),
                    child: const BookingHistoryScreen(),
                  ),
              const _ComingSoonTab(title: 'محادثاتي'),
              const _ComingSoonTab(title: 'حسابي'),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: AppTabBar(
            selected: _selected,
            role: AppTabRole.customer,
            onSelected: (tab) => setState(() => _selected = tab),
          ),
        ),
      ),
    );
  }

  int _tabIndex(AppTab tab) => switch (tab) {
    AppTab.home => 0,
    AppTab.bookings => 1,
    AppTab.chats => 2,
    AppTab.profile => 3,
    _ => 0,
  };
}

class _ComingSoonTab extends StatelessWidget {
  const _ComingSoonTab({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const AppEmptyState(
        title: 'قريبًا',
        description: 'هذه الشاشة قيد الإعداد وستتاح قريبًا.',
      ),
    );
  }
}

class ProviderDetailsRouteArgs {
  const ProviderDetailsRouteArgs({
    required this.providerId,
    required this.repository,
    required this.catalogue,
    required this.ownerUid,
  });

  final String providerId;
  final DiscoveryRepository repository;
  final ReferenceCatalogue catalogue;
  final String ownerUid;
}

/// Route screen: details + reviews, with booking handoff gathering the
/// real BookingRequestRouteArgs (providerServiceId == providerId in MVP).
class ProviderDetailsRouteScreen extends StatelessWidget {
  const ProviderDetailsRouteScreen({required this.args, super.key});

  final ProviderDetailsRouteArgs args;

  Future<void> _requestService(
    BuildContext context,
    ProviderDetailsData details,
  ) async {
    var serviceName = details.serviceCategoryId;
    for (final item in args.catalogue.serviceCategories) {
      if (item.id == details.serviceCategoryId) {
        serviceName = item.localizedName;
      }
    }
    CustomerDefaultAddress? defaultAddress;
    try {
      defaultAddress = await args.repository.loadDefaultAddress();
    } catch (_) {
      defaultAddress = null;
    }
    if (!context.mounted) return;
    await context.push(
      '/bookings/new',
      extra: BookingRequestRouteArgs(
        providerId: details.providerId,
        providerServiceId: details.providerId,
        providerName: details.providerName,
        serviceName: serviceName,
        ownerUid: args.ownerUid,
        repository: sl<BookingRequestRepository>(),
        draftPersistence: sl<BookingDraftPersistence>(),
        defaultAddress: defaultAddress == null
            ? null
            : BookingAddress(
                governorateId: defaultAddress.governorateId,
                cityArea: defaultAddress.cityArea,
                street: defaultAddress.street,
                buildingNumber: defaultAddress.buildingNumber,
                floorApartment: defaultAddress.floorApartment,
                landmark: defaultAddress.landmark,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ProviderDetailsCubit>(
      create: (_) =>
          ProviderDetailsCubit(args.repository, providerId: args.providerId),
      child: ProviderDetailsScreen(
        catalogue: args.catalogue,
        repository: args.repository,
        onRequestService: (details) => _requestService(context, details),
      ),
    );
  }
}
