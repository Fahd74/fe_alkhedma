import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../application/booking_cubit.dart';
import '../domain/booking_data.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key, this.initialRole = 'customer'});

  final String initialRole;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  late String _role;
  String? _selectedBookingId;

  static const List<String> _cancellationReasons = [
    'لم أعد بحاجة إلى الخدمة',
    'تم إيجاد مقدم خدمة آخر',
    'السعر غير مناسب',
    'الموعد غير مناسب',
    'تعذر استقبال مقدم الخدمة',
    'تعذر حضور مقدم الخدمة أو تعارض مواعيد',
    'الخدمة خارج النطاق المعروض',
    'تعذر إتمام الخدمة',
    'ظروف طارئة أو شخصية',
    'أخرى',
  ];

  @override
  void initState() {
    super.initState();
    _role = widget.initialRole;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الحجوزات'),
        actions: [
          IconButton(
            onPressed: () => context.read<BookingsCubit>().load(),
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: BlocBuilder<BookingsCubit, BookingsState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final selected = _resolveSelectedBooking(state.bookings);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'customer', label: Text('عميل')),
                    ButtonSegment(value: 'provider', label: Text('مقدم خدمة')),
                  ],
                  selected: {_role},
                  onSelectionChanged: (values) {
                    setState(() => _role = values.first);
                  },
                ),
              ),
              if (state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Material(
                    color: state.hasConflict
                        ? Colors.amber.shade100
                        : Colors.red.shade100,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          Icon(
                            state.hasConflict
                                ? Icons.sync_problem
                                : Icons.error_outline,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(state.errorMessage!)),
                        ],
                      ),
                    ),
                  ),
                ),
              if (state.bookings.isEmpty)
                const Expanded(
                  child: Center(child: Text('لا توجد حجوزات حالياً')),
                )
              else ...[
                Expanded(
                  child: ListView.builder(
                    itemCount: state.bookings.length,
                    itemBuilder: (context, index) {
                      final item = state.bookings[index];
                      final isSelected = selected?.id == item.id;
                      return ListTile(
                        selected: isSelected,
                        title: Text(
                          item.serviceName.isEmpty ? 'حجز' : item.serviceName,
                        ),
                        subtitle: Text(
                          item.confirmedScheduledAt.isNotEmpty
                              ? item.confirmedScheduledAt
                              : item.scheduledAt,
                        ),
                        trailing: Text(item.status),
                        onTap: () => setState(() => _selectedBookingId = item.id),
                      );
                    },
                  ),
                ),
                if (selected != null)
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: _BookingDetailsCard(
                        booking: selected,
                        role: _role,
                        isSubmitting: state.isSubmitting,
                        cancellationReasons: _cancellationReasons,
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  BookingData? _resolveSelectedBooking(List<BookingData> items) {
    if (items.isEmpty) return null;
    if (_selectedBookingId != null) {
      for (final item in items) {
        if (item.id == _selectedBookingId) return item;
      }
    }
    return items.first;
  }
}

class _BookingDetailsCard extends StatefulWidget {
  const _BookingDetailsCard({
    required this.booking,
    required this.role,
    required this.isSubmitting,
    required this.cancellationReasons,
  });

  final BookingData booking;
  final String role;
  final bool isSubmitting;
  final List<String> cancellationReasons;

  @override
  State<_BookingDetailsCard> createState() => _BookingDetailsCardState();
}

class _BookingDetailsCardState extends State<_BookingDetailsCard> {
  final _offerController = TextEditingController();
  final _appointmentController = TextEditingController();
  final _clarificationController = TextEditingController();
  final _reasonDetailsController = TextEditingController();
  late String _selectedReason;

  @override
  void initState() {
    super.initState();
    _selectedReason = widget.cancellationReasons.first;
  }

  @override
  void dispose() {
    _offerController.dispose();
    _appointmentController.dispose();
    _clarificationController.dispose();
    _reasonDetailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final status = booking.status.toLowerCase();
    final isProvider = widget.role == 'provider';
    final isTerminal =
        status == 'completed' || status == 'cancelled' || status == 'rejected';
    final canNegotiate = !isTerminal &&
        status != 'on_the_way' &&
        status != 'in_progress';
    final canRequestClarification =
        isProvider && (status == 'pending' || status == 'clarification');
    final canReplyClarification = !isProvider && status == 'clarification';
    final canReject =
        isProvider && (status == 'pending' || status == 'clarification');
    final canCancel = !isTerminal &&
        status != 'on_the_way' &&
        status != 'in_progress' &&
        (!isProvider || status == 'accepted');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'تفاصيل الحجز: ${booking.serviceName.isEmpty ? 'حجز' : booking.serviceName}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text('الحالة: ${booking.status} (الإصدار: ${booking.version})'),
            if (booking.offeredPricePiastres != null)
              Text('السعر المقترح: ${booking.offeredPricePiastres} قرش'),
            if (booking.agreedPricePiastres != null)
              Text('السعر المتفق عليه: ${booking.agreedPricePiastres} قرش'),
            if (booking.proposedScheduledAt.isNotEmpty)
              Text('الموعد المقترح: ${booking.proposedScheduledAt}'),
            if (booking.confirmedScheduledAt.isNotEmpty)
              Text('الموعد المؤكد: ${booking.confirmedScheduledAt}'),
            if (booking.clarificationPrompt.isNotEmpty)
              Text('طلب التوضيح: ${booking.clarificationPrompt}'),
            if (booking.clarificationReply.isNotEmpty)
              Text('رد التوضيح: ${booking.clarificationReply}'),
            if (booking.cancellationReason.isNotEmpty)
              Text('سبب الإلغاء: ${booking.cancellationReason}'),
            if (booking.rejectionReason.isNotEmpty)
              Text('سبب الرفض: ${booking.rejectionReason}'),
            const SizedBox(height: 12),
            if (canNegotiate) ...[
              TextField(
                controller: _offerController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'عرض سعر جديد (بالقروش)',
                ),
              ),
              const SizedBox(height: 6),
              ElevatedButton(
                onPressed: widget.isSubmitting
                    ? null
                    : () {
                        final piastres = int.tryParse(_offerController.text.trim()) ?? 0;
                        context.read<BookingsCubit>().submitPriceOffer(
                          booking: booking,
                          pricePiastres: piastres,
                        );
                      },
                child: const Text('إرسال عرض السعر'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _appointmentController,
                decoration: const InputDecoration(
                  labelText: 'موعد مقترح جديد (ISO / نص الموعد)',
                ),
              ),
              const SizedBox(height: 6),
              OutlinedButton(
                onPressed: widget.isSubmitting
                    ? null
                    : () {
                        context.read<BookingsCubit>().proposeAppointment(
                          booking: booking,
                          scheduledAt: _appointmentController.text,
                        );
                      },
                child: const Text('إرسال اقتراح موعد'),
              ),
              const SizedBox(height: 10),
            ],
            if (canRequestClarification || canReplyClarification) ...[
              TextField(
                controller: _clarificationController,
                decoration: InputDecoration(
                  labelText: canRequestClarification
                      ? 'نص طلب التوضيح'
                      : 'نص رد التوضيح',
                ),
              ),
              const SizedBox(height: 6),
              ElevatedButton(
                onPressed: widget.isSubmitting
                    ? null
                    : () {
                        if (canRequestClarification) {
                          context.read<BookingsCubit>().requestClarification(
                            booking: booking,
                            prompt: _clarificationController.text,
                          );
                        } else {
                          context.read<BookingsCubit>().replyClarification(
                            booking: booking,
                            reply: _clarificationController.text,
                          );
                        }
                      },
                child: Text(
                  canRequestClarification ? 'إرسال طلب توضيح' : 'إرسال رد التوضيح',
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (isProvider && !isTerminal) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (status == 'accepted')
                    FilledButton.tonal(
                      onPressed: widget.isSubmitting
                          ? null
                          : () => context.read<BookingsCubit>().updateExecutionStatus(
                            booking: booking,
                            nextStatus: 'on_the_way',
                          ),
                      child: const Text('في الطريق'),
                    ),
                  if (status == 'accepted' || status == 'on_the_way')
                    FilledButton.tonal(
                      onPressed: widget.isSubmitting
                          ? null
                          : () => context.read<BookingsCubit>().updateExecutionStatus(
                            booking: booking,
                            nextStatus: 'in_progress',
                          ),
                      child: const Text('جاري التنفيذ'),
                    ),
                  if (status == 'in_progress')
                    FilledButton(
                      onPressed: widget.isSubmitting
                          ? null
                          : () => context.read<BookingsCubit>().updateExecutionStatus(
                            booking: booking,
                            nextStatus: 'completed',
                          ),
                      child: const Text('مكتمل'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            if (canCancel || canReject) ...[
              DropdownButtonFormField<String>(
                initialValue: _selectedReason,
                items: widget.cancellationReasons
                    .map(
                      (reason) => DropdownMenuItem(
                        value: reason,
                        child: Text(reason),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedReason = value);
                },
                decoration: const InputDecoration(labelText: 'السبب'),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _reasonDetailsController,
                decoration: const InputDecoration(labelText: 'تفاصيل إضافية (اختياري)'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (canCancel)
                    OutlinedButton(
                      onPressed: widget.isSubmitting
                          ? null
                          : () => context.read<BookingsCubit>().cancelBooking(
                            booking: booking,
                            reason: _selectedReason,
                            details: _reasonDetailsController.text,
                          ),
                      child: const Text('إلغاء الحجز'),
                    ),
                  if (canCancel && canReject) const SizedBox(width: 8),
                  if (canReject)
                    FilledButton.tonal(
                      onPressed: widget.isSubmitting
                          ? null
                          : () => context.read<BookingsCubit>().rejectBooking(
                            booking: booking,
                            reason: _selectedReason,
                            details: _reasonDetailsController.text,
                          ),
                      child: const Text('رفض الطلب'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
