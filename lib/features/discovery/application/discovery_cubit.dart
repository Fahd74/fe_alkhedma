import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';

enum DiscoveryStatus {
  initial,
  needsGovernorate,
  loading,
  populated,
  empty,
  error,
}

class DiscoveryState {
  const DiscoveryState({
    this.status = DiscoveryStatus.initial,
    this.governorateId,
    this.serviceCategoryId,
    this.nameQuery = '',
    this.sortBy = DiscoverySort.rating,
    this.items = const [],
    this.nextCursor,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.loadMoreError,
    this.errorMessage,
    this.isStale = false,
    this.lastSyncedAt,
  });

  final DiscoveryStatus status;
  final String? governorateId;
  final String? serviceCategoryId;
  final String nameQuery;
  final DiscoverySort sortBy;
  final List<ProviderCardData> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoadingMore;
  final String? loadMoreError;
  final String? errorMessage;
  final bool isStale;
  final DateTime? lastSyncedAt;

  DiscoveryState copyWith({
    DiscoveryStatus? status,
    String? governorateId,
    String? serviceCategoryId,
    bool clearCategory = false,
    String? nameQuery,
    DiscoverySort? sortBy,
    List<ProviderCardData>? items,
    String? nextCursor,
    bool clearCursor = false,
    bool? hasMore,
    bool? isLoadingMore,
    String? loadMoreError,
    bool clearLoadMoreError = false,
    String? errorMessage,
    bool clearError = false,
    bool? isStale,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
  }) {
    return DiscoveryState(
      status: status ?? this.status,
      governorateId: governorateId ?? this.governorateId,
      serviceCategoryId: clearCategory
          ? null
          : serviceCategoryId ?? this.serviceCategoryId,
      nameQuery: nameQuery ?? this.nameQuery,
      sortBy: sortBy ?? this.sortBy,
      items: items ?? this.items,
      nextCursor: clearCursor ? null : nextCursor ?? this.nextCursor,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: clearLoadMoreError
          ? null
          : loadMoreError ?? this.loadMoreError,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      isStale: isStale ?? this.isStale,
      lastSyncedAt: clearLastSyncedAt
          ? null
          : lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

class DiscoveryCubit extends Cubit<DiscoveryState> {
  DiscoveryCubit(this._repository) : super(const DiscoveryState());

  final DiscoveryRepository _repository;
  int _requestGeneration = 0;

  /// Preselects the governorate from the customer's default address; when
  /// there is none, manual selection is required before any search.
  Future<void> initialize() async {
    if (state.governorateId != null) {
      await search();
      return;
    }
    emit(state.copyWith(status: DiscoveryStatus.loading, clearError: true));
    String? governorateId;
    try {
      governorateId = (await _repository.loadDefaultAddress())?.governorateId;
    } catch (_) {
      governorateId = null;
    }
    if (isClosed) return;
    // A manual selection made while the default address was loading wins;
    // selectGovernorate already started its own search.
    if (state.governorateId != null) return;
    if (governorateId == null || governorateId.isEmpty) {
      emit(state.copyWith(status: DiscoveryStatus.needsGovernorate));
      return;
    }
    emit(state.copyWith(governorateId: governorateId));
    await search();
  }

  Future<void> selectGovernorate(String governorateId) async {
    emit(state.copyWith(governorateId: governorateId));
    await search();
  }

  Future<void> selectCategory(String? serviceCategoryId) async {
    emit(
      state.copyWith(
        serviceCategoryId: serviceCategoryId,
        clearCategory: serviceCategoryId == null,
      ),
    );
    await search();
  }

  Future<void> changeSort(DiscoverySort sortBy) async {
    if (sortBy == state.sortBy) return;
    emit(state.copyWith(sortBy: sortBy));
    await search();
  }

  Future<void> changeNameQuery(String nameQuery) async {
    emit(state.copyWith(nameQuery: nameQuery));
    await search();
  }

  Future<void> refresh() => search(forceRefresh: true);

  Future<void> search({bool forceRefresh = false}) async {
    final governorateId = state.governorateId;
    if (governorateId == null || governorateId.isEmpty) {
      emit(state.copyWith(status: DiscoveryStatus.needsGovernorate));
      return;
    }
    final generation = ++_requestGeneration;
    emit(
      state.copyWith(
        status: DiscoveryStatus.loading,
        clearError: true,
        clearLoadMoreError: true,
        clearCursor: true,
        hasMore: false,
        // A new search supersedes any in-flight loadMore; without this the
        // flag stayed true forever because loadMore's generation guard
        // returns before clearing it.
        isLoadingMore: false,
      ),
    );
    try {
      final page = await _repository.searchProviders(
        governorateId: governorateId,
        serviceCategoryId: state.serviceCategoryId,
        name: state.nameQuery,
        sortBy: state.sortBy,
        forceRefresh: forceRefresh,
      );
      if (isClosed || generation != _requestGeneration) return;
      emit(
        state.copyWith(
          status: page.items.isEmpty
              ? DiscoveryStatus.empty
              : DiscoveryStatus.populated,
          items: _dedupe(page.items),
          nextCursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          hasMore: page.hasMore,
          isStale: page.isStale,
          lastSyncedAt: page.lastSyncedAt,
          clearLastSyncedAt: page.lastSyncedAt == null,
          clearError: true,
        ),
      );
    } catch (error) {
      if (isClosed || generation != _requestGeneration) return;
      emit(
        state.copyWith(
          status: DiscoveryStatus.error,
          items: const [],
          clearCursor: true,
          hasMore: false,
          isStale: false,
          clearLastSyncedAt: true,
          errorMessage: discoveryErrorMessage(error),
        ),
      );
    }
  }

  Future<void> loadMore({bool isRetry = false}) async {
    final governorateId = state.governorateId;
    final cursor = state.nextCursor;
    if (governorateId == null ||
        cursor == null ||
        !state.hasMore ||
        state.isLoadingMore ||
        (!isRetry && state.loadMoreError != null)) {
      return;
    }
    final generation = _requestGeneration;
    emit(state.copyWith(isLoadingMore: true, clearLoadMoreError: true));
    try {
      final page = await _repository.searchProviders(
        governorateId: governorateId,
        serviceCategoryId: state.serviceCategoryId,
        name: state.nameQuery,
        sortBy: state.sortBy,
        cursor: cursor,
      );
      if (isClosed || generation != _requestGeneration) return;
      emit(
        state.copyWith(
          items: _dedupe([...state.items, ...page.items]),
          nextCursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          hasMore: page.hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (error) {
      if (isClosed || generation != _requestGeneration) return;
      // A failed next page never clears what is already shown.
      emit(
        state.copyWith(
          isLoadingMore: false,
          loadMoreError: discoveryErrorMessage(error),
        ),
      );
    }
  }

  List<ProviderCardData> _dedupe(List<ProviderCardData> items) {
    final seen = <String>{};
    return items
        .where((item) => seen.add(item.providerId))
        .toList(growable: false);
  }
}

String discoveryErrorMessage(Object error) {
  if (error is ApiException) {
    if (error.isNotFound) return 'مقدم الخدمة لم يعد متاحًا.';
    if (error.isValidationError) {
      return 'اختيارات البحث غير صالحة، عدّل الفلاتر وحاول مرة أخرى.';
    }
    if (error.isTimeout || error.isNetworkError) {
      return 'تعذر الاتصال بالشبكة، تحقق من الاتصال وحاول مرة أخرى.';
    }
    if (error.isUnauthorized || error.isForbidden) {
      return 'يلزم تسجيل الدخول لاستخدام الاكتشاف.';
    }
    return 'حدث خطأ أثناء تحميل النتائج، حاول مرة أخرى.';
  }
  return 'حدث خطأ أثناء تحميل النتائج، حاول مرة أخرى.';
}
