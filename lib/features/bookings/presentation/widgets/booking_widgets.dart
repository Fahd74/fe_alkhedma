import 'package:flutter/material.dart';

import '../../application/provider_booking_cubit.dart';
import '../../domain/booking_models.dart';

class ConflictBannerWidget extends StatelessWidget {
  final String message;
  final bool isSyncing;
  final VoidCallback onRefresh;

  const ConflictBannerWidget({
    super.key,
    required this.message,
    required this.isSyncing,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.sync_problem, color: theme.colorScheme.onErrorContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: isSyncing ? null : onRefresh,
              child: Text(isSyncing ? 'جاري المزامنة...' : 'تحديث الحالة'),
            ),
          ],
        ),
      ),
    );
  }
}

class BookingCardWidget extends StatelessWidget {
  final BookingItem booking;
  final bool isSelected;
  final VoidCallback onTap;

  const BookingCardWidget({
    super.key,
    required this.booking,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: isSelected ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        title: Text(
          booking.serviceTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('العميل: ${booking.customerName}'),
            if (booking.problemDescription.isNotEmpty)
              Text(
                booking.problemDescription,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            if (booking.version != null) Text('النسخة: v${booking.version}'),
          ],
        ),
        trailing: Chip(label: Text(booking.status.arabicLabel)),
      ),
    );
  }
}

class NegotiationSectionWidget extends StatefulWidget {
  final BookingItem booking;
  final BookingUserRole role;
  final bool isSubmitting;
  final ProviderBookingCubit cubit;

  const NegotiationSectionWidget({
    super.key,
    required this.booking,
    required this.role,
    required this.isSubmitting,
    required this.cubit,
  });

  @override
  State<NegotiationSectionWidget> createState() =>
      _NegotiationSectionWidgetState();
}

class _NegotiationSectionWidgetState extends State<NegotiationSectionWidget> {
  final TextEditingController _amountEgpController = TextEditingController();
  final TextEditingController _offerNoteController = TextEditingController();
  final TextEditingController _clarificationController =
      TextEditingController();
  DateTime _proposedDate = DateTime.now().toUtc().add(const Duration(days: 1));

  @override
  void dispose() {
    _amountEgpController.dispose();
    _offerNoteController.dispose();
    _clarificationController.dispose();
    super.dispose();
  }

  void _submitCounterOffer() {
    final egp = double.tryParse(_amountEgpController.text.trim());
    if (egp == null || egp <= 0) return;
    final piastres = (egp * 100).round();
    widget.cubit.sendCounterOffer(
      bookingId: widget.booking.id,
      amountPiastres: piastres,
      note: _offerNoteController.text.trim().isEmpty
          ? null
          : _offerNoteController.text.trim(),
    );
    _amountEgpController.clear();
    _offerNoteController.clear();
  }

  void _submitClarification() {
    final msg = _clarificationController.text.trim();
    if (msg.isEmpty) return;
    widget.cubit.sendClarification(bookingId: widget.booking.id, message: msg);
    _clarificationController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final canNegotiate = !widget.booking.status.isTerminal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'التفاوض على العروض',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (widget.booking.offers.isEmpty)
          const Text('لا توجد عروض مسجلة بعد.')
        else
          ...widget.booking.offers.map(
            (offer) => Card(
              child: ListTile(
                title: Text(
                  '${offer.amountEgp.toStringAsFixed(2)} ج.م (${offer.proposedByRole})',
                ),
                subtitle: Text(
                  [
                    'الحالة: ${offer.status}',
                    if (offer.note != null && offer.note!.isNotEmpty) offer.note!,
                  ].join(' • '),
                ),
                trailing: canNegotiate && offer.status == 'pending'
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed: widget.isSubmitting
                                ? null
                                : () => widget.cubit.decideOffer(
                                    bookingId: widget.booking.id,
                                    offerId: offer.id,
                                    accept: true,
                                  ),
                            child: const Text('قبول'),
                          ),
                          TextButton(
                            onPressed: widget.isSubmitting
                                ? null
                                : () => widget.cubit.decideOffer(
                                    bookingId: widget.booking.id,
                                    offerId: offer.id,
                                    accept: false,
                                  ),
                            child: const Text('رفض'),
                          ),
                        ],
                      )
                    : null,
              ),
            ),
          ),
        if (canNegotiate) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _amountEgpController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'قيمة العرض المضاد (ج.م)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _offerNoteController,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظة العرض (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: widget.isSubmitting ? null : _submitCounterOffer,
                child: const Text('إرسال عرض'),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        const Text(
          'مقترحات المواعيد',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (widget.booking.proposals.isEmpty)
          const Text('لا توجد مقترحات مواعيد إضافية.')
        else
          ...widget.booking.proposals.map(
            (proposal) => Card(
              child: ListTile(
                title: Text('موعد مقترح: ${proposal.proposedAt.toLocal()}'),
                subtitle: Text(
                  'الحالة: ${proposal.status} • بواسطة: ${proposal.proposedByRole}',
                ),
                trailing: canNegotiate && proposal.status == 'pending'
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed: widget.isSubmitting
                                ? null
                                : () => widget.cubit.decideAppointmentProposal(
                                    bookingId: widget.booking.id,
                                    proposalId: proposal.id,
                                    accept: true,
                                  ),
                            child: const Text('تأكيد'),
                          ),
                          TextButton(
                            onPressed: widget.isSubmitting
                                ? null
                                : () => widget.cubit.decideAppointmentProposal(
                                    bookingId: widget.booking.id,
                                    proposalId: proposal.id,
                                    accept: false,
                                  ),
                            child: const Text('رفض'),
                          ),
                        ],
                      )
                    : null,
              ),
            ),
          ),
        if (canNegotiate) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: widget.isSubmitting
                ? null
                : () {
                    _proposedDate = _proposedDate.add(const Duration(hours: 2));
                    widget.cubit.proposeAppointment(
                      bookingId: widget.booking.id,
                      proposedAt: _proposedDate,
                      note: 'مقترح موعد بديل من مقدم الخدمة',
                    );
                  },
            icon: const Icon(Icons.schedule),
            label: const Text('اقتراح موعد بديل'),
          ),
        ],
        const SizedBox(height: 16),
        const Text(
          'الاستفسارات والتوضيحات',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...widget.booking.clarifications.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('• [${item.senderRole}] ${item.message}'),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _clarificationController,
                decoration: const InputDecoration(
                  labelText: 'أرسل استفساراً أو توضيحاً',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: widget.isSubmitting ? null : _submitClarification,
              child: const Text('إرسال'),
            ),
          ],
        ),
      ],
    );
  }
}

class LifecycleActionsWidget extends StatelessWidget {
  final BookingItem booking;
  final BookingUserRole role;
  final bool isSubmitting;
  final ProviderBookingCubit cubit;

  const LifecycleActionsWidget({
    super.key,
    required this.booking,
    required this.role,
    required this.isSubmitting,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    if (booking.status.isTerminal || role != BookingUserRole.provider) {
      return Text('الحالة الحالية: ${booking.status.arabicLabel}');
    }

    final actions = <({String label, BookingLifecycleStatus status})>[];
    switch (booking.status) {
      case BookingLifecycleStatus.pending:
      case BookingLifecycleStatus.negotiating:
        actions.add((label: 'قبول الحجز', status: BookingLifecycleStatus.accepted));
        actions.add((label: 'رفض الحجز', status: BookingLifecycleStatus.rejected));
        break;
      case BookingLifecycleStatus.accepted:
        actions.add((label: 'بدء التحرك (في الطريق)', status: BookingLifecycleStatus.onTheWay));
        break;
      case BookingLifecycleStatus.onTheWay:
        actions.add((label: 'بدء التنفيذ', status: BookingLifecycleStatus.inProgress));
        break;
      case BookingLifecycleStatus.inProgress:
        actions.add((label: 'إتمام الخدمة', status: BookingLifecycleStatus.completed));
        break;
      default:
        break;
    }

    if (actions.isEmpty) {
      return Text('الحالة الحالية: ${booking.status.arabicLabel}');
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: actions
          .map(
            (act) => ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () => cubit.updateLifecycleStatus(
                      bookingId: booking.id,
                      nextStatus: act.status,
                    ),
              child: Text(act.label),
            ),
          )
          .toList(),
    );
  }
}
