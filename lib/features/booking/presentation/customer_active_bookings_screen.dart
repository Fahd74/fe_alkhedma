import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_state_view.dart';
import '../application/booking_cubit.dart';
import '../application/booking_state.dart';
import '../domain/booking_models.dart';
import 'booking_details_screen.dart';
import 'booking_status_badge.dart';

class CustomerActiveBookingsScreen extends StatefulWidget {
  const CustomerActiveBookingsScreen({super.key});

  @override
  State<CustomerActiveBookingsScreen> createState() =>
      _CustomerActiveBookingsScreenState();
}

class _CustomerActiveBookingsScreenState
    extends State<CustomerActiveBookingsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<BookingCubit>().loadActiveBookings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حجوزاتي النشطة')),
      body: BlocBuilder<BookingCubit, BookingState>(
        builder: (context, state) {
          if (state.isLoading && state.activeBookings.isEmpty) {
            return const AppLoadingState();
          }
          if (state.errorMessage != null && state.activeBookings.isEmpty) {
            return AppErrorState(
              message: state.errorMessage!,
              onRetry: () => context.read<BookingCubit>().loadActiveBookings(),
            );
          }
          if (state.activeBookings.isEmpty) {
            return const AppEmptyState(
              title: 'لا توجد حجوزات نشطة',
              description: 'ستظهر طلباتك وحجوزاتك الحالية هنا.',
            );
          }

          return RefreshIndicator(
            onRefresh: () => context.read<BookingCubit>().loadActiveBookings(),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: state.activeBookings.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final booking = state.activeBookings[index];
                return _ActiveBookingCard(
                  booking: booking,
                  onTap: () async {
                    final cubit = context.read<BookingCubit>();
                    await cubit.openBookingDetails(booking);
                    if (!context.mounted) return;
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BlocProvider.value(
                          value: cubit,
                          child: BookingDetailsScreen(
                            bookingId: booking.id,
                            isCustomer: true,
                          ),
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

class _ActiveBookingCard extends StatelessWidget {
  const _ActiveBookingCard({required this.booking, required this.onTap});

  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final appointment =
        booking.confirmedAppointment ?? booking.requestedAppointment;
    final priceLabel = booking.isPriceAgreed
        ? 'السعر المتفق عليه'
        : 'السعر المقترح';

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
                  Expanded(
                    child: Text(
                      booking.otherPartyDisplayName,
                      style: AppTypography.headingSection,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  BookingStatusBadge(status: booking.status),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                booking.serviceCategory.isEmpty
                    ? 'الخدمة'
                    : booking.serviceCategory,
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                booking.problemSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '$priceLabel: ${booking.currentPricePiastres} قرش',
                style: AppTypography.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${booking.isAppointmentAgreed ? 'الموعد المؤكد' : 'الموعد المطلوب'}: ${_formatAppointment(appointment)}',
                style: AppTypography.captionRegular,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatAppointment(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month ${local.year} $hour:$minute';
  }
}
