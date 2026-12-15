import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_negotiation_item.dart';
import '../../../core/widgets/app_quote_card.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../../../core/widgets/app_text_field.dart';
import '../application/provider_booking_cubit.dart';
import '../domain/booking_models.dart';

class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({
    this.bookingId,
    super.key,
  });

  final String? bookingId;

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  final TextEditingController _counterOfferEgpController =
      TextEditingController();
  final TextEditingController _offerNoteController = TextEditingController();
  final TextEditingController _clarificationController = TextEditingController();

  DateTime _proposedDateTime = DateTime.now().add(const Duration(hours: 4));

  @override
  void initState() {
    super.initState();
    final id = widget.bookingId;
    if (id != null && id.isNotEmpty) {
      context.read<ProviderBookingCubit>().syncLatestFromServer(id);
    }
  }

  @override
  void dispose() {
    _counterOfferEgpController.dispose();
    _offerNoteController.dispose();
    _clarificationController.dispose();
    super.dispose();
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

  Future<void> _pickProposedDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _proposedDateTime.isAfter(now)
          ? _proposedDateTime
          : now.add(const Duration(hours: 4)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_proposedDateTime),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _proposedDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'غير محدد';
    final local = dt.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تفاصيل الحجز والتفاوض'),
          actions: [
            IconButton(
              tooltip: 'تحديث من الخادم',
              onPressed: () =>
                  context.read<ProviderBookingCubit>().syncLatestFromServer(
                        widget.bookingId,
                      ),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: BlocBuilder<ProviderBookingCubit, ProviderBookingState>(
          builder: (context, state) {
            final booking = state.selectedBooking;
            if (booking == null) {
              return AppEmptyState(
                title: 'لا يوجد حجز محدد',
                description: state.errorMessage ?? 'اختر حجزاً لعرض تفاصيله.',
                action: AppButton(label: 'إعادة التحميل', variant: AppButtonVariant.secondary, expand: false, onPressed: () => context.read<ProviderBookingCubit>().loadBookings())
              );
            }

            final cubit = context.read<ProviderBookingCubit>();
            final isProvider = state.currentRole == BookingUserRole.provider;
            final latestOffer =
                booking.offers.isNotEmpty ? booking.offers.last : null;
            final isAgreedPrice = !booking.status.isTerminal &&
                booking.status != BookingLifecycleStatus.pending &&
                booking.status != BookingLifecycleStatus.negotiating;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.hasConflict) ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تنبيه تعارض النسخة (409 Conflict)',
                            style: AppTypography.headingSection.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            state.errorMessage ??
                                'تم تحديث بيانات الحجز على الخادم. راجع الحالة الحالية قبل أي إجراء جديد.',
                            style: AppTypography.bodySmall,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppButton(
                            label: 'مراجعة أحدث نسخة من الخادم',
                            onPressed: state.isSubmitting
                                ? null
                                : () => cubit.syncLatestFromServer(booking.id),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ] else if (state.errorMessage != null) ...[
                    AppCard(
                      child: Text(
                        state.errorMessage!,
                        style: AppTypography.bodySmall.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (state.feedbackMessage != null) ...[
                    AppCard(
                      child: Text(
                        state.feedbackMessage!,
                        style: AppTypography.bodySmall,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                booking.serviceTitle,
                                style: AppTypography.headingSection,
                              ),
                            ),
                            AppStatusChip(status: _mapChipStatus(booking.status)),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'العميل: ${booking.customerName}',
                          style: AppTypography.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'الموعد: ${_formatDateTime(booking.scheduledAt)}',
                          style: AppTypography.bodySmall,
                        ),
                        if (booking.serviceAddressSummary != null &&
                            booking.serviceAddressSummary!.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'العنوان: ${booking.serviceAddressSummary}',
                            style: AppTypography.bodySmall,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'الوصف: ${booking.problemDescription}',
                          style: AppTypography.captionRegular,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (latestOffer != null) ...[
                    AppQuoteCard(
                      amount:
                          '${(latestOffer.amountPiastres / 100).toStringAsFixed(0)} ج.م',
                      minimumNote: isAgreedPrice
                          ? 'السعر المتفق عليه'
                          : 'السعر المقترح حالياً',
                      explanation: latestOffer.note ??
                          'عرض مقدم من ${latestOffer.proposedByRole}',
                      onPrimaryAction: state.isSubmitting || booking.status.isTerminal
                          ? null
                          : () => cubit.decideOffer(
                                bookingId: booking.id,
                                offerId: latestOffer.id,
                                accept: true,
                              ),
                      onSecondaryAction: state.isSubmitting || booking.status.isTerminal
                          ? null
                          : () => cubit.decideOffer(
                                bookingId: booking.id,
                                offerId: latestOffer.id,
                                accept: false,
                              ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (!booking.status.isTerminal) ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'التفاوض على السعر والموعد',
                            style: AppTypography.headingSection,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppTextField(
                            label: 'قيمة العرض المضاد (ج.م)',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            controller: _counterOfferEgpController,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppTextField(
                            label: 'ملاحظة العرض (اختياري)',
                            controller: _offerNoteController,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppButton(
                            label: 'إرسال عرض مضاد',
                            variant: AppButtonVariant.secondary,
                            isLoading: state.isSubmitting,
                            onPressed: state.isSubmitting
                                ? null
                                : () {
                                    final egp = double.tryParse(
                                      _counterOfferEgpController.text.trim(),
                                    );
                                    if (egp == null || egp <= 0) return;
                                    cubit.sendCounterOffer(
                                      bookingId: booking.id,
                                      amountPiastres: (egp * 100).round(),
                                      note: _offerNoteController.text,
                                    );
                                  },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'موعد مقترح: ${_formatDateTime(_proposedDateTime)}',
                                style: AppTypography.bodySmall,
                              ),
                              TextButton(
                                onPressed: state.isSubmitting
                                    ? null
                                    : _pickProposedDateTime,
                                child: const Text('تغيير الموعد'),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          AppButton(
                            label: 'إرسال اقتراح موعد',
                            variant: AppButtonVariant.secondary,
                            isLoading: state.isSubmitting,
                            onPressed: state.isSubmitting
                                ? null
                                : () => cubit.proposeAppointment(
                                      bookingId: booking.id,
                                      proposedAt: _proposedDateTime,
                                    ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (isProvider && !booking.status.isTerminal) ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'إدارة مراحل التنفيذ (مقدم الخدمة)',
                            style: AppTypography.headingSection,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          if (booking.status ==
                              BookingLifecycleStatus.accepted) ...[
                            AppButton(
                              label: 'بدء التحرك (في الطريق - اختياري)',
                              variant: AppButtonVariant.secondary,
                              isLoading: state.isSubmitting,
                              onPressed: state.isSubmitting
                                  ? null
                                  : () => cubit.updateLifecycleStatus(
                                        bookingId: booking.id,
                                        nextStatus:
                                            BookingLifecycleStatus.onTheWay,
                                      ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            AppButton(
                              label: 'بدء التنفيذ مباشرة',
                              isLoading: state.isSubmitting,
                              onPressed: state.isSubmitting
                                  ? null
                                  : () => cubit.updateLifecycleStatus(
                                        bookingId: booking.id,
                                        nextStatus:
                                            BookingLifecycleStatus.inProgress,
                                      ),
                            ),
                          ] else if (booking.status ==
                              BookingLifecycleStatus.onTheWay) ...[
                            AppButton(
                              label: 'بدء التنفيذ',
                              isLoading: state.isSubmitting,
                              onPressed: state.isSubmitting
                                  ? null
                                  : () => cubit.updateLifecycleStatus(
                                        bookingId: booking.id,
                                        nextStatus:
                                            BookingLifecycleStatus.inProgress,
                                      ),
                            ),
                          ] else if (booking.status ==
                              BookingLifecycleStatus.inProgress) ...[
                            AppButton(
                              label: 'إعلان إتمام الخدمة (مكتمل)',
                              isLoading: state.isSubmitting,
                              onPressed: state.isSubmitting
                                  ? null
                                  : () => cubit.updateLifecycleStatus(
                                        bookingId: booking.id,
                                        nextStatus:
                                            BookingLifecycleStatus.completed,
                                      ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (!booking.status.isTerminal) ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'الاستفسارات',
                            style: AppTypography.headingSection,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppTextField(
                            label: 'رسالة أو استفسار',
                            controller: _clarificationController,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppButton(
                            label: 'إرسال استفسار',
                            variant: AppButtonVariant.secondary,
                            isLoading: state.isSubmitting,
                            onPressed: state.isSubmitting
                                ? null
                                : () {
                                    final msg =
                                        _clarificationController.text.trim();
                                    if (msg.isEmpty) return;
                                    cubit.sendClarification(
                                      bookingId: booking.id,
                                      message: msg,
                                    );
                                    _clarificationController.clear();
                                  },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (booking.offers.isNotEmpty) ...[
                    Text(
                      'سجل العروض',
                      style: AppTypography.headingSection,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ...booking.offers.map(
                      (offer) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppNegotiationItem(
                          sender: offer.proposedByRole,
                          amount:
                              '${(offer.amountPiastres / 100).toStringAsFixed(0)} ج.م',
                          message: offer.note ?? 'حالة العرض: ${offer.status}',
                          isCustomerOffer:
                              offer.proposedByRole.toLowerCase() == 'customer',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}



