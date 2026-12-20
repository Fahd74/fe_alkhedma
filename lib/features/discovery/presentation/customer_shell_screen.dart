import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/reference_catalogue.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/storage/cache_refresh_coordinator.dart';
import '../../../core/storage/encrypted_storage_service.dart';
import '../../../core/tokens/app_colors.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_tab_bar.dart';
import '../../authentication/application/auth_cubit.dart';
import '../../authentication/domain/auth_models.dart';
import '../../booking/application/booking_cubit.dart';
import '../../booking/data/booking_draft_repository.dart';
import '../../booking/data/booking_request_repository.dart';
import '../../booking/domain/booking_request.dart';
import '../../booking/presentation/customer_active_bookings_screen.dart';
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
    this.ownerUid,
    this.repository,
    this.catalogueLoader,
    this.bookingsChild,
    this.initialTab = AppTab.home,
    this.onSignOut,
    super.key,
  });

  final AuthAccount account;

  /// Firebase Auth UID used to isolate cache/drafts; falls back to
  /// [account.accountId] when omitted in isolated tests.
  final String? ownerUid;
  final DiscoveryRepository? repository;
  final Future<ReferenceCatalogue> Function()? catalogueLoader;
  final Widget? bookingsChild;

  /// Tab shown first, e.g. [AppTab.bookings] after creating a booking so
  /// the customer lands on حجوزاتي with الرئيسية one tap away.
  final AppTab initialTab;
  final VoidCallback? onSignOut;

  @override
  State<CustomerShellScreen> createState() => _CustomerShellScreenState();
}

class _CustomerShellScreenState extends State<CustomerShellScreen> {
  late AppTab _selected = widget.initialTab;
  DiscoveryRepository? _repository;

  String get _effectiveOwnerUid => widget.ownerUid ?? widget.account.accountId;

  @override
  void initState() {
    super.initState();
    _repository = _resolveRepository();
  }

  @override
  void didUpdateWidget(covariant CustomerShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldOwner = oldWidget.ownerUid ?? oldWidget.account.accountId;
    if (oldOwner != _effectiveOwnerUid ||
        oldWidget.repository != widget.repository) {
      _repository = _resolveRepository();
    }
  }

  DiscoveryRepository? _resolveRepository() {
    if (widget.repository != null) return widget.repository;
    try {
      return buildCustomerDiscoveryRepository(_effectiveOwnerUid);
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
        ownerUid: _effectiveOwnerUid,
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
                key: ValueKey('discovery-$_effectiveOwnerUid'),
                create: (_) => DiscoveryCubit(repository),
                child: DiscoveryScreen(
                  catalogue: catalogue,
                  repository: repository,
                  onProviderSelected: (card) => _openDetails(catalogue, card),
                  onSignOut: widget.onSignOut,
                ),
              ),
              widget.bookingsChild ??
                  Column(
                    children: [
                      const Expanded(child: _CustomerActiveBookingsTab()),
                      Container(
                        width: double.infinity,
                        color: AppColors.brandPrimary.withValues(alpha: 0.08),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        child: TextButton.icon(
                          onPressed: () => context.push('/bookings/history'),
                          icon: const Icon(Icons.history_rounded),
                          label: const Text(
                            'سجل الحجوزات المنتهية (المكتملة والملغاة والمرفوضة)',
                          ),
                        ),
                      ),
                    ],
                  ),
              const _ComingSoonTab(title: 'محادثاتي'),
              _ComingSoonTab(title: 'حسابي', onSignOut: widget.onSignOut),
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

class _CustomerActiveBookingsTab extends StatelessWidget {
  const _CustomerActiveBookingsTab();

  @override
  Widget build(BuildContext context) {
    return BlocProvider<BookingCubit>(
      create: (_) => sl<BookingCubit>(),
      child: const CustomerActiveBookingsScreen(),
    );
  }
}

class _ComingSoonTab extends StatelessWidget {
  const _ComingSoonTab({required this.title, this.onSignOut});

  final String title;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: AppEmptyState(
        title: 'قريبًا',
        description: 'هذه الشاشة قيد الإعداد وستتاح قريبًا.',
        action: onSignOut == null
            ? null
            : AppButton(
                label: 'تسجيل الخروج',
                variant: AppButtonVariant.danger,
                expand: false,
                leading: const Icon(Icons.logout_rounded),
                onPressed: onSignOut,
              ),
      ),
    );
  }
}

/// Deep-link / state-restoration wrapper for `/providers/:providerId` when
/// navigation arrives without `state.extra`.
class ProviderDetailsDeepLinkScreen extends StatefulWidget {
  const ProviderDetailsDeepLinkScreen({
    required this.providerId,
    required this.ownerUid,
    this.repository,
    this.catalogueLoader,
    super.key,
  });

  final String providerId;
  final String ownerUid;
  final DiscoveryRepository? repository;
  final Future<ReferenceCatalogue> Function()? catalogueLoader;

  @override
  State<ProviderDetailsDeepLinkScreen> createState() =>
      _ProviderDetailsDeepLinkScreenState();
}

class _ProviderDetailsDeepLinkScreenState
    extends State<ProviderDetailsDeepLinkScreen> {
  late Future<ReferenceCatalogue> _catalogueFuture =
      (widget.catalogueLoader ?? ReferenceCatalogue.load)();
  DiscoveryRepository? _repository;

  @override
  void initState() {
    super.initState();
    _repository = _resolveRepository();
  }

  DiscoveryRepository? _resolveRepository() {
    if (widget.repository != null) return widget.repository;
    try {
      return buildCustomerDiscoveryRepository(widget.ownerUid);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ReferenceCatalogue>(
      future: _catalogueFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: AppLoadingState());
        }
        if (snapshot.hasError || snapshot.data == null) {
          return Scaffold(
            body: AppErrorState(
              message: 'تعذر تحميل بيانات الفئات والمحافظات.',
              onRetry: () => setState(() {
                _catalogueFuture =
                    (widget.catalogueLoader ?? ReferenceCatalogue.load)();
              }),
            ),
          );
        }
        final repository = _repository;
        if (repository == null) {
          return const Scaffold(
            body: AppErrorState(message: 'بيانات مقدم الخدمة غير متاحة.'),
          );
        }
        return ProviderDetailsRouteScreen(
          args: ProviderDetailsRouteArgs(
            providerId: widget.providerId,
            repository: repository,
            catalogue: snapshot.data!,
            ownerUid: widget.ownerUid,
          ),
        );
      },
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
class ProviderDetailsRouteScreen extends StatefulWidget {
  const ProviderDetailsRouteScreen({required this.args, super.key});

  final ProviderDetailsRouteArgs args;

  @override
  State<ProviderDetailsRouteScreen> createState() =>
      _ProviderDetailsRouteScreenState();
}

class _ProviderDetailsRouteScreenState
    extends State<ProviderDetailsRouteScreen> {
  bool _isOpeningBooking = false;

  Future<void> _requestService(
    BuildContext context,
    ProviderDetailsData details,
  ) async {
    if (_isOpeningBooking) return;
    setState(() => _isOpeningBooking = true);
    try {
      var serviceName = details.serviceCategoryId;
      for (final item in widget.args.catalogue.serviceCategories) {
        if (item.id == details.serviceCategoryId) {
          serviceName = item.localizedName;
        }
      }
      CustomerDefaultAddress? defaultAddress;
      try {
        defaultAddress = await widget.args.repository.loadDefaultAddress();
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
          ownerUid: widget.args.ownerUid,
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
    } finally {
      if (mounted) setState(() => _isOpeningBooking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AuthCubit>().state.account;
    if (account == null) {
      return const Scaffold(
        body: AppErrorState(message: 'بيانات الحساب غير متاحة.'),
      );
    }
    if (account.isProvider && account.accountId != widget.args.providerId) {
      return const Scaffold(
        body: AppErrorState(
          message: 'لا يمكن لمقدم الخدمة عرض ملف مقدم خدمة آخر.',
        ),
      );
    }
    return BlocProvider<ProviderDetailsCubit>(
      create: (_) => ProviderDetailsCubit(
        widget.args.repository,
        providerId: widget.args.providerId,
      ),
      child: ProviderDetailsScreen(
        catalogue: widget.args.catalogue,
        repository: widget.args.repository,
        isProviderOwner: account.isProvider,
        isRequestingService: _isOpeningBooking,
        onRequestService: (details) => _requestService(context, details),
      ),
    );
  }
}

