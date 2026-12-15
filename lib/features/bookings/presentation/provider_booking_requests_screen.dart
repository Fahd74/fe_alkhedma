import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../application/provider_booking_cubit.dart';
import '../domain/booking_models.dart';

class ProviderBookingRequestsScreen extends StatefulWidget {
  const ProviderBookingRequestsScreen({
    this.onOpenBookingDetails,
    super.key,
  });

  final ValueChanged<BookingItem>? onOpenBookingDetails;

  @override
  State<ProviderBookingRequestsScreen> createState() =>
      _ProviderBookingRequestsScreenState();
}

class _ProviderBookingRequestsScreenState
    extends State<ProviderBookingRequestsScreen> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  @override
  void initState() {
    super.initState();
    context.read<ProviderBookingCubit>().setRole(BookingUserRole.provider);
    context.read<ProviderBookingCubit>().loadBookings();
  }

  AppStatus _mapChipStatus(BookingLifecycleStatus status) {
    switch (status) {
      case BookingLifecycleStatus.accepted:
        return AppStatus.accepted;
      case BookingLifecycleStatus.onTheWay:
        return AppStatus.onTheWay;
      case BookingLifecycleStatus.inProgress:
        return AppStatus.inProgress;
      case BookingLifecycleStatus.completed:
        return AppStatus.completed;
      case BookingLifecycleStatus.cancelled:
        return AppStatus.cancelled;
      case BookingLifecycleStatus.rejected:
        return AppStatus.rejected;
      case BookingLifecycleStatus.pending:
      case BookingLifecycleStatus.negotiating:
        return AppStatus.pending;
    }
  }

  bool _isSameDay(DateTime? a, DateTime b) {
    if (a == null) return false;
    final local = a.toLocal();
    return local.year == b.year && local.month == b.month && local.day == b.day;
  }

  String _formatOfferSummary(BookingItem item) {
    if (item.offers.isEmpty) return 'العرض المبدئي: غير محدد';
    final latest = item.offers.last;
    final egp = (latest.amountPiastres / 100).toStringAsFixed(0);
    return 'العرض الحالي: $egp ج.م';
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'غير محدد';
    final local = dt.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildBookingCard(BookingItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        onTap: () {
          context.read<ProviderBookingCubit>().selectBooking(item);
          widget.onOpenBookingDetails?.call(item);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    item.customerName,
                    style: AppTypography.headingSection,
                  ),
                ),
                AppStatusChip(status: _mapChipStatus(item.status)),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'الخدمة: ${item.serviceTitle}',
              style: AppTypography.bodySmallStrong,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _formatOfferSummary(item),
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'الموعد المطلوب: ${_formatDateTime(item.scheduledAt)}',
              style: AppTypography.bodySmall,
            ),
            if (item.problemDescription.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                item.problemDescription.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.captionRegular,
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      0,
    ).day;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('إدارة حجوزات مقدم الخدمة'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'طلبات الحجز'),
                Tab(text: 'الجدول الشهري'),
              ],
            ),
          ),
          body: BlocBuilder<ProviderBookingCubit, ProviderBookingState>(
            builder: (context, state) {
              if (state.isLoading && state.activeBookings.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state.errorMessage != null && state.activeBookings.isEmpty) {
                return AppErrorState(
                  message: state.errorMessage!,
                  onRetry: () =>
                      context.read<ProviderBookingCubit>().loadBookings(),
                );
              }

              final pendingRequests = state.activeBookings
                  .where(
                    (b) =>
                        b.status == BookingLifecycleStatus.pending ||
                        b.status == BookingLifecycleStatus.negotiating,
                  )
                  .toList();

              final scheduledBookings = state.activeBookings
                  .where(
                    (b) =>
                        (b.status == BookingLifecycleStatus.accepted ||
                            b.status == BookingLifecycleStatus.onTheWay ||
                            b.status == BookingLifecycleStatus.inProgress) &&
                        _isSameDay(b.scheduledAt, _selectedDay),
                  )
                  .toList();

              return TabBarView(
                children: [
                  pendingRequests.isEmpty
                      ? const AppEmptyState(
                          title: 'لا توجد طلبات حجز جديدة',
                          description: 'ستظهر الطلبات الجديدة أو قيد الاستفسار هنا.',
                        )
                      : RefreshIndicator(
                          onRefresh: () => context
                              .read<ProviderBookingCubit>()
                              .loadBookings(),
                          child: ListView.builder(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            itemCount: pendingRequests.length,
                            itemBuilder: (context, index) =>
                                _buildBookingCard(pendingRequests[index]),
                          ),
                        ),
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              tooltip: 'الشهر السابق',
                              onPressed: () {
                                setState(() {
                                  _focusedMonth = DateTime(
                                    _focusedMonth.year,
                                    _focusedMonth.month - 1,
                                  );
                                });
                              },
                              icon: const Icon(Icons.chevron_right),
                            ),
                            Text(
                              '${_focusedMonth.year}-${_focusedMonth.month.toString().padLeft(2, '0')}',
                              style: AppTypography.headingSection,
                            ),
                            IconButton(
                              tooltip: 'الشهر التالي',
                              onPressed: () {
                                setState(() {
                                  _focusedMonth = DateTime(
                                    _focusedMonth.year,
                                    _focusedMonth.month + 1,
                                  );
                                });
                              },
                              icon: const Icon(Icons.chevron_left),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 52,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          scrollDirection: Axis.horizontal,
                          itemCount: daysInMonth,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: AppSpacing.xs),
                          itemBuilder: (context, index) {
                            final day = index + 1;
                            final date = DateTime(
                              _focusedMonth.year,
                              _focusedMonth.month,
                              day,
                            );
                            final isSelected = _isSameDay(date, _selectedDay);
                            return ChoiceChip(
                              label: Text('$day'),
                              selected: isSelected,
                              onSelected: (_) {
                                setState(() {
                                  _selectedDay = date;
                                });
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Expanded(
                        child: scheduledBookings.isEmpty
                            ? const AppEmptyState(
                                title: 'لا توجد حجوزات مجدولة في هذا اليوم',
                                description:
                                    'تظهر هنا الحجوزات المقبولة أو قيد التنفيذ.',
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                itemCount: scheduledBookings.length,
                                itemBuilder: (context, index) =>
                                    _buildBookingCard(scheduledBookings[index]),
                              ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}



