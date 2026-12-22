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

class ProviderScheduleScreen extends StatefulWidget {
  const ProviderScheduleScreen({super.key});

  @override
  State<ProviderScheduleScreen> createState() => _ProviderScheduleScreenState();
}

class _ProviderScheduleScreenState extends State<ProviderScheduleScreen> {
  late DateTime _monthAnchor;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _monthAnchor = DateTime(now.year, now.month, 1);
    context.read<BookingCubit>().loadScheduleMonth(_monthAnchor);
  }

  void _shiftMonth(int delta) {
    final nextMonth = DateTime(
      _monthAnchor.year,
      _monthAnchor.month + delta,
      1,
    );
    setState(() {
      _monthAnchor = nextMonth;
    });
    final cubit = context.read<BookingCubit>();
    cubit.selectScheduleDay(nextMonth);
    cubit.loadScheduleMonth(nextMonth);
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(
      _monthAnchor.year,
      _monthAnchor.month + 1,
      0,
    ).day;

    return Scaffold(
      appBar: AppBar(title: const Text('جدول مواعيد المزود')),
      body: BlocBuilder<BookingCubit, BookingState>(
        builder: (context, state) {
          final selected = state.selectedScheduleDate;
          final dayBookings = state.scheduleBookings.where((b) {
            final appt = (b.confirmedAppointment ?? b.requestedAppointment)
                .toLocal();
            return appt.year == selected.year &&
                appt.month == selected.month &&
                appt.day == selected.day;
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => _shiftMonth(-1),
                      icon: const Icon(Icons.chevron_left),
                      tooltip: 'الشهر السابق',
                    ),
                    Text(
                      '${_monthAnchor.month.toString().padLeft(2, '0')}/${_monthAnchor.year}',
                      style: AppTypography.headingSection,
                    ),
                    IconButton(
                      onPressed: () => _shiftMonth(1),
                      icon: const Icon(Icons.chevron_right),
                      tooltip: 'الشهر التالي',
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 68,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  itemCount: daysInMonth,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final dayNum = index + 1;
                    final date = DateTime(
                      _monthAnchor.year,
                      _monthAnchor.month,
                      dayNum,
                    );
                    final isSelected =
                        selected.year == date.year &&
                        selected.month == date.month &&
                        selected.day == date.day;
                    return ChoiceChip(
                      label: Text('$dayNum'),
                      selected: isSelected,
                      onSelected: (_) =>
                          context.read<BookingCubit>().selectScheduleDay(date),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(child: _buildDayList(context, state, dayBookings)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDayList(
    BuildContext context,
    BookingState state,
    List<Booking> dayBookings,
  ) {
    if (state.isLoading && state.scheduleBookings.isEmpty) {
      return const AppLoadingState();
    }
    if (state.errorMessage != null && state.scheduleBookings.isEmpty) {
      return AppErrorState(
        message: state.errorMessage!,
        onRetry: () =>
            context.read<BookingCubit>().loadScheduleMonth(_monthAnchor),
      );
    }
    final hasFooter =
        state.scheduleHasMore ||
        state.isLoadingMoreSchedule ||
        state.errorMessage != null;
    final bookingCount = dayBookings.isEmpty ? 1 : dayBookings.length;
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: bookingCount + (hasFooter ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        if (dayBookings.isEmpty && index == 0) {
          return AppEmptyState(
            title: 'لا توجد حجوزات مجدولة في هذا اليوم',
            description: state.scheduleHasMore
                ? 'قد توجد حجوزات أخرى في صفحات الجدول التالية.'
                : 'تظهر هنا الحجوزات المقبولة أو قيد التنقل أو جارية التنفيذ.',
          );
        }
        if (hasFooter && index == bookingCount) {
          return _ScheduleLoadMoreFooter(
            isLoading: state.isLoadingMoreSchedule,
            hasMore: state.scheduleHasMore,
            errorMessage: state.errorMessage,
            onLoadMore: () => context.read<BookingCubit>().loadMoreSchedule(),
            onRetry: () =>
                context.read<BookingCubit>().loadScheduleMonth(_monthAnchor),
          );
        }
        final booking = dayBookings[index];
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
                          booking.otherPartyDisplayName,
                          style: AppTypography.headingSection,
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
    );
  }
}

class _ScheduleLoadMoreFooter extends StatelessWidget {
  const _ScheduleLoadMoreFooter({
    required this.isLoading,
    required this.hasMore,
    required this.errorMessage,
    required this.onLoadMore,
    required this.onRetry,
  });

  final bool isLoading;
  final bool hasMore;
  final String? errorMessage;
  final VoidCallback onLoadMore;
  final VoidCallback onRetry;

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
        TextButton(
          onPressed: hasMore ? onLoadMore : onRetry,
          child: Text(hasMore ? 'تحميل المزيد' : 'إعادة تحميل الجدول'),
        ),
      ],
    );
  }
}
