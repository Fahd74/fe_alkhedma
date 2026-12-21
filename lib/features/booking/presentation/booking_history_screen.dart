import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/tokens/app_colors.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_state_view.dart';
import '../application/booking_cubit.dart';
import '../application/booking_state.dart';
import '../domain/booking_models.dart';
import 'booking_details_screen.dart';
import 'booking_status_badge.dart';

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  @override
  void initState() {
    super.initState();
    context.read<BookingCubit>().loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سجل الحجوزات')),
      body: BlocBuilder<BookingCubit, BookingState>(
        builder: (context, state) {
          final currentFilter = state.historyStatusFilter;
          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('الكل'),
                      selected: currentFilter == null,
                      onSelected: (_) =>
                          context.read<BookingCubit>().loadHistory(),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    for (final status in const [
                      BookingStatus.completed,
                      BookingStatus.cancelled,
                      BookingStatus.rejected,
                    ]) ...[
                      FilterChip(
                        label: Text(BookingStatusBadge(status: status).labelAr),
                        selected: currentFilter == status,
                        onSelected: (_) => context
                            .read<BookingCubit>()
                            .loadHistory(statusFilter: status),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                  ],
                ),
              ),
              Expanded(child: _buildHistoryList(context, state)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHistoryList(BuildContext context, BookingState state) {
    if (state.isLoading && state.historyBookings.isEmpty) {
      return const AppLoadingState();
    }
    if (state.errorMessage != null && state.historyBookings.isEmpty) {
      return AppErrorState(
        message: state.errorMessage!,
        onRetry: () => context.read<BookingCubit>().loadHistory(
          statusFilter: state.historyStatusFilter,
        ),
      );
    }
    if (state.historyBookings.isEmpty && !state.historyHasMore) {
      return const AppEmptyState(
        title: 'لا توجد حجوزات منتهية',
        description: 'يظهر هنا سجل الحجوزات المكتملة أو الملغاة أو المرفوضة.',
      );
    }

    final bookingCount = state.historyBookings.isEmpty
        ? 1
        : state.historyBookings.length;
    return RefreshIndicator(
      onRefresh: () => context.read<BookingCubit>().loadHistory(
        statusFilter: state.historyStatusFilter,
      ),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: bookingCount + 1,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          if (state.historyBookings.isEmpty && index == 0) {
            return const AppEmptyState(
              title: 'لا توجد حجوزات في الصفحة الحالية',
              description: 'يمكنك تحميل الصفحة التالية للمتابعة.',
            );
          }
          if (index == bookingCount) {
            return _HistoryLoadMoreFooter(
              isLoading: state.isLoadingMoreHistory,
              hasMore: state.historyHasMore,
              errorMessage: state.errorMessage,
              onLoadMore: () => context.read<BookingCubit>().loadMoreHistory(),
            );
          }
          final booking = state.historyBookings[index];
          return AppCard(
            child: InkWell(
              onTap: () async {
                await context.read<BookingCubit>().openBookingDetails(booking);
                if (!context.mounted) return;
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BlocProvider.value(
                      value: context.read<BookingCubit>(),
                      child: BookingDetailsScreen(bookingId: booking.id),
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.serviceCategory.isEmpty
                                ? 'الخدمة'
                                : booking.serviceCategory,
                            style: AppTypography.headingSection,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${booking.otherPartyDisplayName} • ${formatPiastresAsEgp(booking.currentPricePiastres)}',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    BookingStatusBadge(status: booking.status),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HistoryLoadMoreFooter extends StatelessWidget {
  const _HistoryLoadMoreFooter({
    required this.isLoading,
    required this.hasMore,
    required this.errorMessage,
    required this.onLoadMore,
  });

  final bool isLoading;
  final bool hasMore;
  final String? errorMessage;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (!hasMore && errorMessage == null) return const SizedBox.shrink();
    return Column(
      children: [
        if (errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(errorMessage!, style: AppTypography.bodySmall),
          ),
        if (hasMore)
          TextButton(onPressed: onLoadMore, child: const Text('تحميل المزيد')),
      ],
    );
  }
}
