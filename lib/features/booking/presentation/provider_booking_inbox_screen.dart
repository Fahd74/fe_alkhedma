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

class ProviderBookingInboxScreen extends StatefulWidget {
  const ProviderBookingInboxScreen({super.key});

  @override
  State<ProviderBookingInboxScreen> createState() =>
      _ProviderBookingInboxScreenState();
}

class _ProviderBookingInboxScreenState
    extends State<ProviderBookingInboxScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<BookingCubit>().loadProviderRequests();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      context.read<BookingCubit>().loadMoreProviderRequests();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلبات الحجز الواردة')),
      body: BlocBuilder<BookingCubit, BookingState>(
        builder: (context, state) {
          if (state.isLoading && state.requests.isEmpty) {
            return const AppLoadingState();
          }
          if (state.errorMessage != null && state.requests.isEmpty) {
            return AppErrorState(
              message: state.errorMessage!,
              onRetry: () =>
                  context.read<BookingCubit>().loadProviderRequests(),
            );
          }
          if (state.requests.isEmpty) {
            return const AppEmptyState(
              title: 'لا توجد طلبات حجز حالياً',
              description: 'ستظهر الطلبات الجديدة وبانتظار الاستفسار هنا.',
            );
          }

          return RefreshIndicator(
            onRefresh: () =>
                context.read<BookingCubit>().loadProviderRequests(),
            child: ListView.separated(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: state.requests.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                if (index == state.requests.length) {
                  if (state.isLoadingMoreRequests) {
                    return const Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (!state.requestsHasMore) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    children: [
                      if (state.errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Text(state.errorMessage!),
                        ),
                      TextButton(
                        onPressed: () => context
                            .read<BookingCubit>()
                            .loadMoreProviderRequests(),
                        child: const Text('تحميل المزيد'),
                      ),
                    ],
                  );
                }
                final booking = state.requests[index];
                return _ProviderRequestCard(
                  booking: booking,
                  onTap: () async {
                    await context.read<BookingCubit>().openBookingDetails(
                      booking,
                    );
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
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _ProviderRequestCard extends StatelessWidget {
  const _ProviderRequestCard({required this.booking, required this.onTap});

  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    booking.otherPartyDisplayName,
                    style: AppTypography.headingSection,
                  ),
                  BookingStatusBadge(status: booking.status),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                booking.serviceCategory.isEmpty
                    ? 'الخدمة'
                    : booking.serviceCategory,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                booking.problemSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'العرض الأولي: ${formatPiastresAsEgp(booking.initialOfferPiastres)}',
                    style: AppTypography.bodySmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.brandPrimary,
                    ),
                  ),
                  Text(
                    'الموعد المطلوب: ${_formatShortDate(booking.requestedAppointment)}',
                    style: AppTypography.captionRegular.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatShortDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month $hour:$minute';
  }
}
