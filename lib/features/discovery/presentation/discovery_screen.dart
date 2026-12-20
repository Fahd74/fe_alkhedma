import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/reference_catalogue.dart';
import '../../../core/tokens/app_colors.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_text_field.dart';
import '../application/discovery_cubit.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';
import 'provider_card.dart';

class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({
    required this.catalogue,
    required this.repository,
    required this.onProviderSelected,
    this.onSignOut,
    super.key,
  });

  final ReferenceCatalogue catalogue;
  final DiscoveryRepository repository;
  final ValueChanged<ProviderCardData> onProviderSelected;
  final VoidCallback? onSignOut;

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<DiscoveryCubit>().initialize();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      context.read<DiscoveryCubit>().loadMore();
    }
  }

  String _categoryName(String categoryId, String fallback) {
    for (final item in widget.catalogue.serviceCategories) {
      if (item.id == categoryId) return item.localizedName;
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الرئيسية'),
        actions: [
          if (widget.onSignOut != null)
            IconButton(
              tooltip: 'تسجيل الخروج',
              onPressed: widget.onSignOut,
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: BlocBuilder<DiscoveryCubit, DiscoveryState>(
        builder: (context, state) {
          final hasKnownGovernorate =
              state.governorateId != null &&
              widget.catalogue.governorates.any(
                (item) => item.id == state.governorateId,
              );
          final selectedGovernorateId = hasKnownGovernorate
              ? state.governorateId
              : null;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Column(
                  children: [
                    AppTextField(
                      label: 'ابحث باسم مقدم الخدمة',
                      controller: _searchController,
                      hint: 'مثال: أحمد',
                      maxLength: 100,
                      suffixIcon: const Icon(Icons.search),
                      onChanged: (value) {
                        _debounce?.cancel();
                        _debounce = Timer(
                          const Duration(milliseconds: 400),
                          () {
                            if (mounted) {
                              context.read<DiscoveryCubit>().changeNameQuery(
                                value,
                              );
                            }
                          },
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey(
                              'governorate-dropdown-${selectedGovernorateId ?? 'none'}',
                            ),
                            initialValue: selectedGovernorateId,
                            decoration: const InputDecoration(
                              labelText: 'المحافظة',
                            ),
                            items: [
                              for (final item in widget.catalogue.governorates)
                                DropdownMenuItem(
                                  value: item.id,
                                  child: Text(item.localizedName),
                                ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                context
                                    .read<DiscoveryCubit>()
                                    .selectGovernorate(value);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: DropdownButtonFormField<DiscoverySort>(
                            key: const ValueKey('sort-dropdown'),
                            initialValue: state.sortBy,
                            decoration: const InputDecoration(
                              labelText: 'الترتيب',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: DiscoverySort.rating,
                                child: Text('الأعلى تقييمًا'),
                              ),
                              DropdownMenuItem(
                                value: DiscoverySort.startingPrice,
                                child: Text('الأقل سعرًا'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                context.read<DiscoveryCubit>().changeSort(
                                  value,
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('الكل'),
                            selected: state.serviceCategoryId == null,
                            onSelected: (_) => context
                                .read<DiscoveryCubit>()
                                .selectCategory(null),
                          ),
                          for (final item
                              in widget.catalogue.serviceCategories) ...[
                            const SizedBox(width: AppSpacing.xs),
                            FilterChip(
                              label: Text(item.localizedName),
                              selected: state.serviceCategoryId == item.id,
                              onSelected: (_) => context
                                  .read<DiscoveryCubit>()
                                  .selectCategory(item.id),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (state.isStale)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        size: 18,
                        color: AppColors.brandPrimary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          state.lastSyncedAt == null
                              ? 'بيانات محفوظة قد لا تكون محدثة'
                              : 'بيانات محفوظة — آخر مزامنة '
                                    '${formatSyncTime(state.lastSyncedAt!)}',
                          style: AppTypography.captionRegular.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(child: _buildBody(context, state)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, DiscoveryState state) {
    switch (state.status) {
      case DiscoveryStatus.initial:
      case DiscoveryStatus.loading:
        return const AppLoadingState(label: 'جارٍ تحميل مقدمي الخدمة');
      case DiscoveryStatus.needsGovernorate:
        return const AppEmptyState(
          title: 'اختر المحافظة أولًا',
          description: 'البحث يتم داخل محافظة واحدة، اخترها من الأعلى.',
        );
      case DiscoveryStatus.error:
        return AppErrorState(
          message: state.errorMessage ?? 'حدث خطأ أثناء تحميل النتائج.',
          onRetry: () => context.read<DiscoveryCubit>().search(),
        );
      case DiscoveryStatus.empty:
        return RefreshIndicator(
          onRefresh: () => context.read<DiscoveryCubit>().refresh(),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: const AppEmptyState(
                  title: 'لا توجد نتائج مطابقة',
                  description: 'جرّب تغيير المحافظة أو الفئة أو اسم البحث.',
                ),
              ),
            ),
          ),
        );
      case DiscoveryStatus.populated:
        return RefreshIndicator(
          onRefresh: () => context.read<DiscoveryCubit>().refresh(),
          child: ListView.separated(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: state.items.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              if (index == state.items.length) {
                return _buildFooter(context, state);
              }
              final card = state.items[index];
              return ProviderCard(
                card: card,
                categoryName: _categoryName(
                  card.serviceCategoryId,
                  card.serviceCategoryName,
                ),
                repository: widget.repository,
                onTap: () => widget.onProviderSelected(card),
              );
            },
          ),
        );
    }
  }

  Widget _buildFooter(BuildContext context, DiscoveryState state) {
    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.loadMoreError != null) {
      return Column(
        children: [
          Text(
            state.loadMoreError!,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          TextButton(
            onPressed: () =>
                context.read<DiscoveryCubit>().loadMore(isRetry: true),
            child: const Text('إعادة تحميل المزيد'),
          ),
        ],
      );
    }
    if (!state.hasMore) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: Text(
            'نهاية النتائج',
            style: AppTypography.captionRegular.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }
    return Center(
      child: TextButton(
        onPressed: () => context.read<DiscoveryCubit>().loadMore(),
        child: const Text('تحميل المزيد'),
      ),
    );
  }
}
