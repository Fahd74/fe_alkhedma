import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../application/provider_booking_cubit.dart';
import '../domain/booking_models.dart';

class CustomerBookingsScreen extends StatefulWidget {
  const CustomerBookingsScreen({
    this.onOpenBookingDetails,
    this.onCreateNewBooking,
    super.key,
  });

  final ValueChanged<BookingItem>? onOpenBookingDetails;
  final VoidCallback? onCreateNewBooking;

  @override
  State<CustomerBookingsScreen> createState() => _CustomerBookingsScreenState();
}

class _CustomerBookingsScreenState extends State<CustomerBookingsScreen> {
  String? _selectedHistoryStatusFilter;

  @override
  void initState() {
    super.initState();
    context.read<ProviderBookingCubit>().setRole(BookingUserRole.customer);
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

  String _formatPriceSummary(BookingItem item) {
    if (item.offers.isEmpty) {
      return 'السعر المقترح: غير محدد';
    }
    final latest = item.offers.last;
    final egp = (latest.amountPiastres / 100).toStringAsFixed(0);
    final isAgreed = item.status != BookingLifecycleStatus.pending &&
        item.status != BookingLifecycleStatus.negotiating &&
        item.status != BookingLifecycleStatus.rejected;
    final label = isAgreed ? 'السعر المتفق عليه' : 'السعر المقترح';
    return '$label: $egp ج.م';
  }

  String _formatAppointment(DateTime? dt) {
    if (dt == null) return 'الموعد: غير محدد';
    final local = dt.toLocal();
    return 'الموعد: ${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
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
                    item.serviceTitle,
                    style: AppTypography.headingSection,
                  ),
                ),
                AppStatusChip(status: _mapChipStatus(item.status)),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(_formatAppointment(item.scheduledAt), style: AppTypography.bodySmall),
            const SizedBox(height: AppSpacing.xs),
            Text(_formatPriceSummary(item), style: AppTypography.bodySmallStrong),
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('حجوزاتي'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'الحجوزات النشطة'),
                Tab(text: 'السجل'),
              ],
            ),
            actions: [
              if (widget.onCreateNewBooking != null)
                IconButton(
                  onPressed: widget.onCreateNewBooking,
                  tooltip: 'طلب حجز جديد',
                  icon: const Icon(Icons.add),
                ),
            ],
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

              final activeItems = state.activeBookings
                  .where((b) => !b.status.isTerminal)
                  .toList();

              final terminalItems = state.historyBookings
                  .where((b) => b.status.isTerminal)
                  .where((b) {
                    if (_selectedHistoryStatusFilter == null ||
                        _selectedHistoryStatusFilter!.isEmpty) {
                      return true;
                    }
                    return b.status.name.toLowerCase() ==
                        _selectedHistoryStatusFilter!.toLowerCase();
                  })
                  .toList();

              return TabBarView(
                children: [
                  activeItems.isEmpty
                      ? AppEmptyState(
                          title: 'لا توجد حجوزات نشطة',
                          description: 'يمكنك إنشاء طلب حجز جديد للبدء.',
                          action: widget.onCreateNewBooking != null ? AppButton(label: 'طلب حجز جديد', expand: false, onPressed: widget.onCreateNewBooking) : null,
                        )
                      : RefreshIndicator(
                          onRefresh: () => context
                              .read<ProviderBookingCubit>()
                              .loadBookings(),
                          child: ListView.builder(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            itemCount: activeItems.length,
                            itemBuilder: (context, index) =>
                                _buildBookingCard(activeItems[index]),
                          ),
                        ),
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.sm,
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              FilterChip(
                                label: const Text('الكل'),
                                selected: _selectedHistoryStatusFilter == null,
                                onSelected: (_) => setState(
                                  () => _selectedHistoryStatusFilter = null,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              FilterChip(
                                label: const Text('مكتمل'),
                                selected:
                                    _selectedHistoryStatusFilter == 'completed',
                                onSelected: (_) => setState(
                                  () => _selectedHistoryStatusFilter =
                                      'completed',
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              FilterChip(
                                label: const Text('ملغي'),
                                selected:
                                    _selectedHistoryStatusFilter == 'cancelled',
                                onSelected: (_) => setState(
                                  () => _selectedHistoryStatusFilter =
                                      'cancelled',
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              FilterChip(
                                label: const Text('مرفوض'),
                                selected:
                                    _selectedHistoryStatusFilter == 'rejected',
                                onSelected: (_) => setState(
                                  () => _selectedHistoryStatusFilter =
                                      'rejected',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: terminalItems.isEmpty
                            ? const AppEmptyState(
                                title: 'لا توجد حجوزات في السجل',
                                description: 'ستظهر الحجوزات المنتهية هنا.',
                              )
                            : RefreshIndicator(
                                onRefresh: () => context
                                    .read<ProviderBookingCubit>()
                                    .loadBookings(
                                      historyStatus:
                                          _selectedHistoryStatusFilter,
                                    ),
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  itemCount: terminalItems.length,
                                  itemBuilder: (context, index) =>
                                      _buildBookingCard(terminalItems[index]),
                                ),
                              ),
                      ),
                      if (state.hasConflict)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: AppButton(
                            label: 'مزامنة أحدث حالة من الخادم',
                            onPressed: () => context
                                .read<ProviderBookingCubit>()
                                .syncLatestFromServer(),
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




