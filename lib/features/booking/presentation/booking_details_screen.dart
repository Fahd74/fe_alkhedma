import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/cache_refresh_coordinator.dart';
import '../../../core/tokens/app_colors.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../authentication/application/auth_cubit.dart';
import '../../chat/chat_screen.dart';
import '../../chat/domain/chat_message.dart';
import '../../reviews/presentation/review_screens.dart';
import '../../media/application/media_image_service.dart';
import '../../media/data/media_repository.dart';
import '../../media/domain/media_models.dart';
import '../application/booking_cubit.dart';
import '../application/booking_state.dart';
import '../domain/booking_models.dart';
import 'booking_status_badge.dart';

class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({
    required this.bookingId,
    this.isCustomer = false,
    this.mediaImageService,
    this.mediaRepository,
    this.mediaCompressionPolicy,
    super.key,
  });

  final String bookingId;
  final bool isCustomer;
  final MediaImageService? mediaImageService;
  final MediaRepository? mediaRepository;
  final MediaCompressionPolicy? mediaCompressionPolicy;

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  final TextEditingController _counterOfferController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _clarificationController =
      TextEditingController();
  final TextEditingController _reasonDetailsController =
      TextEditingController();
  final TextEditingController _clarificationResponseController =
      TextEditingController();
  final List<String> _clarificationMediaIds = [];
  final List<MediaImageSelection> _clarificationMediaSelections = [];
  String? _clarificationResponseMediaId;
  MediaImageSelection? _clarificationResponseSelection;

  BookingRejectionReason _selectedRejectionReason =
      BookingRejectionReason.serviceUnavailable;
  BookingCancellationReason _selectedCancellationReason =
      BookingCancellationReason.providerSchedulingConflict;
  DateTime? _proposedAppointment;
  VoidCallback? _unregisterRefreshTarget;
  bool _initialBookingRefreshStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialBookingRefreshStarted) {
      _initialBookingRefreshStarted = true;
      unawaited(
        context.read<BookingCubit>().refreshBookingDetails(widget.bookingId),
      );
    }
    _registerRefreshTarget();
  }

  void _registerRefreshTarget() {
    if (_unregisterRefreshTarget != null) return;
    try {
      final ownerUid = FirebaseAuth.instance.currentUser?.uid;
      if (ownerUid == null || !sl.isRegistered<CacheRefreshCoordinator>()) {
        return;
      }
      final bookingCubit = context.read<BookingCubit>();
      _unregisterRefreshTarget = sl<CacheRefreshCoordinator>()
          .registerRefreshTarget(
            ownerUid: ownerUid,
            cacheKey: 'booking-details:${widget.bookingId}',
            refresh: (_, _) {
              if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) {
                return Future<void>.value();
              }
              return bookingCubit.refreshBookingDetails(widget.bookingId);
            },
          );
    } catch (_) {
      // Tests and unauthenticated routes may not have Firebase initialized.
    }
  }

  bool get _canAttachClarificationMedia =>
      _resolvedMediaImageService != null &&
      _resolvedMediaRepository != null &&
      _resolvedMediaCompressionPolicy != null;

  MediaImageService? get _resolvedMediaImageService =>
      widget.mediaImageService ??
      (sl.isRegistered<MediaImageService>() ? sl<MediaImageService>() : null);

  MediaRepository? get _resolvedMediaRepository =>
      widget.mediaRepository ??
      (sl.isRegistered<MediaRepository>() ? sl<MediaRepository>() : null);

  MediaCompressionPolicy? get _resolvedMediaCompressionPolicy =>
      widget.mediaCompressionPolicy ??
      (sl.isRegistered<MediaCompressionPolicy>()
          ? sl<MediaCompressionPolicy>()
          : null);

  bool get _isCustomer =>
      widget.isCustomer ||
      (sl.isRegistered<AuthCubit>() &&
          sl<AuthCubit>().state.account?.isCustomer == true);

  String get _ownRole => _isCustomer ? 'customer' : 'provider';

  /// The backend rejects a counter-offer when the latest offer is already
  /// the actor's own, so the form is stale in that state.
  bool _latestOfferIsOwn(Booking booking) {
    if (booking.offers.isEmpty) return false;
    final latest = booking.offers.reduce(
      (a, b) => a.createdAt.isAfter(b.createdAt) ? a : b,
    );
    return latest.senderRole.toLowerCase() == _ownRole;
  }

  @override
  void dispose() {
    _unregisterRefreshTarget?.call();
    unawaited(_cleanupStagedClarificationMedia());
    _counterOfferController.dispose();
    _noteController.dispose();
    _clarificationController.dispose();
    _clarificationResponseController.dispose();
    _reasonDetailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الحجز والتفاوض')),
      body: BlocBuilder<BookingCubit, BookingState>(
        builder: (context, state) {
          final booking = state.selectedBooking;
          if (booking == null) {
            return const Center(child: Text('لا توجد بيانات حجز محددة.'));
          }

          final priceLabel = booking.isPriceAgreed
              ? 'السعر المتفق عليه: ${formatPiastresAsEgp(booking.currentPricePiastres)}'
              : 'السعر المقترح الحالي: ${formatPiastresAsEgp(booking.currentPricePiastres)}';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.conflictKind != BookingConflictKind.none &&
                    state.errorMessage != null)
                  _AlertBanner(
                    message: state.errorMessage!,
                    backgroundColor: AppColors.tintWarning,
                  ),
                if (state.conflictSnapshot != null)
                  _BookingConflictReviewCard(
                    snapshot: state.conflictSnapshot!,
                    onDismiss: () =>
                        context.read<BookingCubit>().dismissConflictReview(),
                  ),
                if (state.validationMessage != null)
                  _AlertBanner(
                    message: state.validationMessage!,
                    backgroundColor: AppColors.tintDanger,
                  ),
                if (state.conflictKind == BookingConflictKind.none &&
                    state.errorMessage != null)
                  _AlertBanner(
                    message: state.errorMessage!,
                    backgroundColor: AppColors.tintDanger,
                  ),
                AppCard(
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
                                booking.serviceCategory.isEmpty
                                    ? 'الخدمة'
                                    : booking.serviceCategory,
                                style: AppTypography.headingSection,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            BookingStatusBadge(status: booking.status),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'الطرف الآخر: ${booking.otherPartyDisplayName} • النسخة: v${booking.version}',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          booking.problemSummary,
                          style: AppTypography.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          priceLabel,
                          style: AppTypography.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.brandPrimary,
                          ),
                        ),
                        if (booking.status == BookingStatus.pending &&
                            booking.isPriceAgreed &&
                            !booking.isAppointmentAgreed)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xs),
                            child: Text(
                              'تم قبول السعر فقط — يلزم الاتفاق على الموعد لاعتماد الحجز.',
                              style: AppTypography.captionRegular.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (_isCustomer &&
                    booking.status == BookingStatus.completed) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (booking.hasReview)
                            const Text('تم التقييم')
                          else ...[
                            Text(
                              'اكتمل الحجز. شاركي تجربتك مع مقدم الخدمة.',
                              style: AppTypography.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            AppButton(
                              label: 'تقييم مقدم الخدمة',
                              onPressed: () =>
                                  _openCustomerReview(context, booking),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (booking.status.isScheduled ||
                    booking.status == BookingStatus.completed ||
                    booking.status == BookingStatus.rejected ||
                    (booking.status == BookingStatus.cancelled &&
                        booking.isPriceAgreed &&
                        booking.isAppointmentAgreed)) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'فتح المحادثة',
                    onPressed: () => _openChat(context, booking),
                  ),
                ],
                if (booking.offers.isNotEmpty) ...[
                  Text('سجل العروض', style: AppTypography.headingSection),
                  const SizedBox(height: AppSpacing.xs),
                  for (final offer in booking.offers)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: AppCard(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      formatPiastresAsEgp(offer.amountPiastres),
                                      style: AppTypography.bodySmallStrong,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      offer.note == null || offer.note!.isEmpty
                                          ? 'المرسل: ${bookingRoleLabelAr(offer.senderRole)} (${bookingSubStatusLabelAr(offer.status)})'
                                          : 'المرسل: ${bookingRoleLabelAr(offer.senderRole)} (${bookingSubStatusLabelAr(offer.status)}) — ${offer.note}',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (booking.status == BookingStatus.pending &&
                                  !booking.isPriceAgreed &&
                                  offer.status.toUpperCase() == 'PENDING' &&
                                  offer.senderRole.toLowerCase() !=
                                      (_isCustomer
                                          ? 'customer'
                                          : 'provider')) ...[
                                const SizedBox(width: AppSpacing.sm),
                                AppButton(
                                  label: 'قبول العرض',
                                  expand: false,
                                  onPressed: state.isSubmitting
                                      ? null
                                      : () => context
                                            .read<BookingCubit>()
                                            .acceptOffer(
                                              booking: booking,
                                              offerId: offer.id,
                                            ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (!booking.status.isTerminal) ...[
                  if (booking.status == BookingStatus.pending &&
                      !booking.isPriceAgreed &&
                      !_latestOfferIsOwn(booking)) ...[
                    _buildNegotiationSection(context, state, booking),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _buildAppointmentSection(context, state, booking),
                  const SizedBox(height: AppSpacing.md),
                  if (!_isCustomer)
                    _buildClarificationSection(context, state, booking),
                  if (_isCustomer)
                    _buildClarificationResponseSection(context, state, booking),
                  const SizedBox(height: AppSpacing.md),
                  if (!_isCustomer) ...[
                    _buildExecutionSection(context, state, booking),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _buildRejectOrCancelSection(context, state, booking),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _openChat(BuildContext context, Booking booking) {
    final account = context.read<AuthCubit>().state.account;
    final ownerUid = FirebaseAuth.instance.currentUser?.uid;
    if (account == null || ownerUid == null || ownerUid.isEmpty) return;

    context.pushNamed(
      AppRoutes.bookingChatName,
      pathParameters: {'bookingId': booking.id},
      extra: ChatRouteArgs(
        bookingId: booking.id,
        ownerUid: ownerUid,
        otherPartyName: booking.otherPartyDisplayName,
        currentRole: ChatSenderRole.parse(account.role),
        bookingStatus: booking.status,
        bookingCubit: context.read<BookingCubit>(),
      ),
    );
  }

  Future<void> _openCustomerReview(
    BuildContext context,
    Booking booking,
  ) async {
    if (!_isCustomer ||
        booking.status != BookingStatus.completed ||
        booking.hasReview) {
      return;
    }
    final bookingCubit = context.read<BookingCubit>();
    await context.pushNamed(
      AppRoutes.customerReviewName,
      pathParameters: {'bookingId': booking.id},
      extra: CustomerReviewRouteArgs(
        bookingId: booking.id,
        bookingStatus: booking.status,
        providerName: booking.otherPartyDisplayName.isEmpty
            ? 'مقدم الخدمة'
            : booking.otherPartyDisplayName,
      ),
    );
    if (!mounted) return;
    // Reload after the form returns so a published (or racing duplicate)
    // review replaces the entry with the rated state.
    await bookingCubit.refreshBookingDetails(booking.id);
  }

  Widget _buildNegotiationSection(
    BuildContext context,
    BookingState state,
    Booking booking,
  ) {
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'تقديم عرض مضاد (بالقروش)',
              style: AppTypography.headingSection,
            ),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: _counterOfferController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'قيمة العرض المضاد (قرش)',
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: 'ملاحظة اختيارية'),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'إرسال عرض مضاد',
              onPressed: state.isSubmitting
                  ? null
                  : () {
                      final parsed = int.tryParse(
                        _counterOfferController.text.trim(),
                      );
                      if (parsed == null) {
                        context.read<BookingCubit>().submitCounterOffer(
                          booking: booking,
                          amountPiastres: -1,
                          note: _noteController.text,
                        );
                        return;
                      }
                      context.read<BookingCubit>().submitCounterOffer(
                        booking: booking,
                        amountPiastres: parsed,
                        note: _noteController.text,
                      );
                    },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointmentSection(
    BuildContext context,
    BookingState state,
    Booking booking,
  ) {
    // Backend appointment negotiation is allowed only in Pending/Accepted,
    // and proposing again while own proposal is pending conflicts.
    final canPropose =
        (booking.status == BookingStatus.pending ||
            booking.status == BookingStatus.accepted) &&
        !booking.appointmentProposals.any(
          (proposal) =>
              proposal.status.toLowerCase() == 'pending' &&
              proposal.proposedByRole.toLowerCase() == _ownRole,
        );

    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'المواعيد واقتراح موعد بديل',
              style: AppTypography.headingSection,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'الموعد المطلوب: ${booking.requestedAppointment.toLocal()}',
              style: AppTypography.bodySmall,
            ),
            if (booking.confirmedAppointment != null)
              Text(
                'الموعد المؤكد: ${booking.confirmedAppointment!.toLocal()}',
                style: AppTypography.bodySmall,
              ),
            for (final proposal in booking.appointmentProposals) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'اقتراح ${bookingRoleLabelAr(proposal.proposedByRole)}: ${proposal.proposedAt.toLocal()} — ${bookingSubStatusLabelAr(proposal.status)}',
                style: AppTypography.bodySmall,
              ),
              if ((booking.status == BookingStatus.pending ||
                      booking.status == BookingStatus.accepted) &&
                  proposal.status.toLowerCase() == 'pending' &&
                  proposal.proposedByRole.toLowerCase() !=
                      (_isCustomer ? 'customer' : 'provider'))
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    AppButton(
                      label: 'قبول الموعد',
                      expand: false,
                      onPressed: state.isSubmitting
                          ? null
                          : () => context
                                .read<BookingCubit>()
                                .respondToAppointmentProposal(
                                  booking: booking,
                                  proposalId: proposal.id,
                                  accept: true,
                                ),
                    ),
                    AppButton(
                      label: 'رفض الموعد',
                      expand: false,
                      onPressed: state.isSubmitting
                          ? null
                          : () => context
                                .read<BookingCubit>()
                                .respondToAppointmentProposal(
                                  booking: booking,
                                  proposalId: proposal.id,
                                  accept: false,
                                ),
                    ),
                  ],
                ),
            ],
            if (canPropose) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: canPropose
                          ? () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now().add(
                                  const Duration(days: 1),
                                ),
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365),
                                ),
                              );
                              if (pickedDate == null || !context.mounted)
                                return;
                              final pickedTime = await showTimePicker(
                                context: context,
                                initialTime: const TimeOfDay(
                                  hour: 10,
                                  minute: 0,
                                ),
                              );
                              if (pickedTime == null) return;
                              setState(() {
                                _proposedAppointment = DateTime(
                                  pickedDate.year,
                                  pickedDate.month,
                                  pickedDate.day,
                                  pickedTime.hour,
                                  pickedTime.minute,
                                );
                              });
                            }
                          : null,
                      child: Text(
                        _proposedAppointment == null
                            ? 'اختيار موعد بديل'
                            : 'المختار: ${_proposedAppointment!.toLocal()}',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  AppButton(
                    label: 'اقتراح الموعد',
                    expand: false,
                    onPressed:
                        (!canPropose ||
                            state.isSubmitting ||
                            _proposedAppointment == null)
                        ? null
                        : () => context.read<BookingCubit>().proposeAppointment(
                            booking: booking,
                            proposedAt: _proposedAppointment!,
                          ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildClarificationSection(
    BuildContext context,
    BookingState state,
    Booking booking,
  ) {
    // Backend clarification creation is provider-only, Pending-only, and
    // blocked while another clarification is open.
    final canCreate =
        booking.status == BookingStatus.pending &&
        !booking.clarifications.any((item) => item.isOpen);
    if (!canCreate && booking.clarifications.isEmpty) {
      return const SizedBox.shrink();
    }
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('طلب استفسار من العميل', style: AppTypography.headingSection),
            for (final clarification in booking.clarifications) ...[
              const SizedBox(height: AppSpacing.xs),
              if (clarification.text?.isNotEmpty == true)
                Text(clarification.text!, style: AppTypography.bodySmall),
              if (clarification.mediaAssetIds.isNotEmpty &&
                  _resolvedMediaRepository != null)
                _ClarificationRemoteImages(
                  mediaIds: clarification.mediaAssetIds,
                  repository: _resolvedMediaRepository!,
                ),
              if (clarification.responseText?.isNotEmpty == true)
                Text(
                  'الرد: ${clarification.responseText}',
                  style: AppTypography.bodySmall,
                ),
              if (clarification.responseMediaAssetIds.isNotEmpty &&
                  _resolvedMediaRepository != null)
                _ClarificationRemoteImages(
                  mediaIds: clarification.responseMediaAssetIds,
                  repository: _resolvedMediaRepository!,
                ),
              Text(
                clarification.isOpen ? 'بانتظار الرد' : 'تم الرد',
                style: AppTypography.captionRegular,
              ),
            ],
            if (canCreate) ...[
              const SizedBox(height: AppSpacing.xs),
              TextField(
                controller: _clarificationController,
                decoration: const InputDecoration(labelText: 'نص الاستفسار'),
              ),
              if (_canAttachClarificationMedia) ...[
                const SizedBox(height: AppSpacing.sm),
                Text('الصور المرفقة: ${_clarificationMediaIds.length}/3'),
                if (_clarificationMediaSelections.isNotEmpty)
                  _buildMediaPreview(_clarificationMediaSelections),
                const SizedBox(height: AppSpacing.xs),
                AppButton(
                  label: 'إرفاق صور',
                  expand: false,
                  onPressed:
                      state.isSubmitting || _clarificationMediaIds.length >= 3
                      ? null
                      : () => _pickClarificationMedia(booking),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'إرسال طلب استفسار',
                onPressed: state.isSubmitting
                    ? null
                    : () async {
                        final submitted = await context
                            .read<BookingCubit>()
                            .requestClarification(
                              booking: booking,
                              text: _clarificationController.text,
                              mediaAssetIds: _clarificationMediaIds,
                            );
                        if (submitted) _clearSubmittedClarificationRequest();
                      },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildExecutionSection(
    BuildContext context,
    BookingState state,
    Booking booking,
  ) {
    final targets = <BookingStatus>[
      if (booking.status == BookingStatus.accepted) ...[
        BookingStatus.onTheWay,
        BookingStatus.inProgress,
      ] else if (booking.status == BookingStatus.onTheWay) ...[
        BookingStatus.inProgress,
      ] else if (booking.status == BookingStatus.inProgress) ...[
        BookingStatus.completed,
      ],
    ];

    if (targets.isEmpty) return const SizedBox.shrink();

    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('حالات التنفيذ (المزود)', style: AppTypography.headingSection),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final target in targets)
                  AppButton(
                    label:
                        'تحويل إلى ${BookingStatusBadge(status: target).labelAr}',
                    expand: false,
                    onPressed: state.isSubmitting
                        ? null
                        : () => context.read<BookingCubit>().transitionStatus(
                            booking: booking,
                            targetStatus: target,
                          ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClarificationResponseSection(
    BuildContext context,
    BookingState state,
    Booking booking,
  ) {
    if (booking.status != BookingStatus.clarification) {
      return const SizedBox.shrink();
    }
    final openClarifications = booking.clarifications
        .where((item) => item.isOpen)
        .toList();
    if (openClarifications.isEmpty) return const SizedBox.shrink();
    final clarification = openClarifications.first;

    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'الرد على استفسار مقدم الخدمة',
              style: AppTypography.headingSection,
            ),
            if (clarification.text != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(clarification.text!),
            ],
            if (clarification.mediaAssetIds.isNotEmpty &&
                _resolvedMediaRepository != null)
              _ClarificationRemoteImages(
                mediaIds: clarification.mediaAssetIds,
                repository: _resolvedMediaRepository!,
              ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _clarificationResponseController,
              decoration: const InputDecoration(labelText: 'الرد'),
            ),
            if (_canAttachClarificationMedia) ...[
              const SizedBox(height: AppSpacing.sm),
              if (_clarificationResponseSelection != null)
                _buildMediaPreview([_clarificationResponseSelection!]),
              AppButton(
                label: _clarificationResponseMediaId == null
                    ? 'إرفاق صورة واحدة'
                    : 'تم إرفاق صورة واحدة',
                expand: false,
                onPressed:
                    state.isSubmitting || _clarificationResponseMediaId != null
                    ? null
                    : () => _pickClarificationResponseMedia(booking),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'إرسال الرد',
              onPressed: state.isSubmitting
                  ? null
                  : () async {
                      final submitted = await context
                          .read<BookingCubit>()
                          .respondToClarification(
                            booking: booking,
                            clarificationId: clarification.id,
                            text: _clarificationResponseController.text,
                            mediaIds: _clarificationResponseMediaId == null
                                ? const []
                                : [_clarificationResponseMediaId!],
                          );
                      if (submitted) _clearSubmittedClarificationResponse();
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickClarificationMedia(Booking booking) async {
    try {
      final remaining = 3 - _clarificationMediaIds.length;
      final selections = await _resolvedMediaImageService!.pickAndCompressMany(
        policy: _resolvedMediaCompressionPolicy!,
        limit: remaining,
      );
      for (final selection in selections) {
        final asset = await _resolvedMediaRepository!.uploadSelection(
          selection: selection,
          purpose: MediaPurpose.bookingClarificationRequest,
          bookingId: booking.id,
        );
        if (_clarificationMediaIds.length < 3) {
          _clarificationMediaIds.add(asset.mediaAssetId);
          _clarificationMediaSelections.add(selection);
        }
      }
      if (mounted) setState(() {});
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تعذر رفع صور التوضيح.')));
      }
    }
  }

  Future<void> _pickClarificationResponseMedia(Booking booking) async {
    try {
      final selection = await _resolvedMediaImageService!.pickAndCompress(
        source: ImageSource.gallery,
        policy: _resolvedMediaCompressionPolicy!,
      );
      if (selection == null) return;
      final asset = await _resolvedMediaRepository!.uploadSelection(
        selection: selection,
        purpose: MediaPurpose.bookingClarificationResponse,
        bookingId: booking.id,
      );
      if (mounted) {
        setState(() {
          _clarificationResponseMediaId = asset.mediaAssetId;
          _clarificationResponseSelection = selection;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تعذر رفع صورة الرد.')));
      }
    }
  }

  Widget _buildMediaPreview(List<MediaImageSelection> selections) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final selection in selections)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                selection.bytes,
                width: 72,
                height: 72,
                fit: BoxFit.cover,
                semanticLabel: selection.sourceName,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _cleanupStagedClarificationMedia() async {
    final repository = _resolvedMediaRepository;
    if (repository == null) return;
    final ids = <String>{
      ..._clarificationMediaIds,
      if (_clarificationResponseMediaId != null) _clarificationResponseMediaId!,
    };
    for (final id in ids) {
      try {
        await repository.delete(id);
      } catch (_) {
        // Referenced assets are protected by the Backend cleanup eligibility check.
      }
    }
  }

  void _clearSubmittedClarificationRequest() {
    _clarificationMediaIds.clear();
    _clarificationMediaSelections.clear();
    if (mounted) _clarificationController.clear();
  }

  void _clearSubmittedClarificationResponse() {
    _clarificationResponseMediaId = null;
    _clarificationResponseSelection = null;
    if (mounted) _clarificationResponseController.clear();
  }

  Widget _buildRejectOrCancelSection(
    BuildContext context,
    BookingState state,
    Booking booking,
  ) {
    final canReject = !_isCustomer && booking.status.isProviderRequestInbox;
    final canCancel = _isCustomer
        ? booking.status.allowsCancellationBeforeTravel
        : booking.status == BookingStatus.accepted;
    if (!canReject && !canCancel) return const SizedBox.shrink();

    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الرفض أو الإلغاء', style: AppTypography.headingSection),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: _reasonDetailsController,
              decoration: const InputDecoration(
                labelText: 'تفاصيل إضافية (اختياري)',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (canReject) ...[
              DropdownButtonFormField<BookingRejectionReason>(
                initialValue: _selectedRejectionReason,
                items: [
                  for (final r in BookingRejectionReason.values)
                    DropdownMenuItem(value: r, child: Text(r.labelAr)),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedRejectionReason = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'رفض الطلب',
                onPressed: state.isSubmitting
                    ? null
                    : () => context.read<BookingCubit>().rejectBooking(
                        booking: booking,
                        reason: _selectedRejectionReason,
                        details: _reasonDetailsController.text,
                      ),
              ),
            ],
            if (canCancel) ...[
              DropdownButtonFormField<BookingCancellationReason>(
                initialValue: _selectedCancellationReason,
                items: [
                  for (final r in BookingCancellationReason.values)
                    DropdownMenuItem(value: r, child: Text(r.labelAr)),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedCancellationReason = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'إلغاء الحجز قبل التنقل',
                onPressed: state.isSubmitting
                    ? null
                    : () => context.read<BookingCubit>().cancelBooking(
                        booking: booking,
                        reason: _selectedCancellationReason,
                        details: _reasonDetailsController.text,
                        isCustomer: _isCustomer,
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BookingConflictReviewCard extends StatelessWidget {
  const _BookingConflictReviewCard({
    required this.snapshot,
    required this.onDismiss,
  });

  final BookingConflictSnapshot snapshot;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('مراجعة تعارض المسودة', style: AppTypography.headingSection),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'النسخة المحفوظة: v${snapshot.baseVersion} — ${_statusLabel(snapshot.baseStatus)}',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'النسخة الحالية: v${snapshot.latestVersion} — ${_statusLabel(snapshot.latestStatus)}',
            style: AppTypography.bodySmallStrong,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'راجع التغييرات قبل إعادة الإجراء. لم يتم إرسال المسودة تلقائياً.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'إغلاق المراجعة',
            variant: AppButtonVariant.secondary,
            onPressed: onDismiss,
          ),
        ],
      ),
    ),
  );

  String _statusLabel(BookingStatus status) => switch (status) {
    BookingStatus.pending => 'قيد الانتظار',
    BookingStatus.clarification => 'بحاجة إلى توضيح',
    BookingStatus.accepted => 'مقبول',
    BookingStatus.onTheWay => 'في الطريق',
    BookingStatus.inProgress => 'قيد التنفيذ',
    BookingStatus.completed => 'مكتمل',
    BookingStatus.rejected => 'مرفوض',
    BookingStatus.cancelled => 'ملغي',
  };
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.message, required this.backgroundColor});

  final String message;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: AppTypography.bodySmall.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ClarificationRemoteImages extends StatefulWidget {
  const _ClarificationRemoteImages({
    required this.mediaIds,
    required this.repository,
  });

  final List<String> mediaIds;
  final MediaRepository repository;

  @override
  State<_ClarificationRemoteImages> createState() =>
      _ClarificationRemoteImagesState();
}

class _ClarificationRemoteImagesState
    extends State<_ClarificationRemoteImages> {
  final Map<String, Future<MediaDownload>> _downloads = {};

  @override
  void initState() {
    super.initState();
    _ensureDownloads();
  }

  @override
  void didUpdateWidget(covariant _ClarificationRemoteImages oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ensureDownloads();
  }

  void _ensureDownloads() {
    for (final id in widget.mediaIds) {
      _downloads.putIfAbsent(id, () => widget.repository.getDownloadUrl(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.xs),
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final id in widget.mediaIds)
            FutureBuilder<MediaDownload>(
              future: _downloads[id],
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    width: 72,
                    height: 72,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return Container(
                    width: 72,
                    height: 72,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.tintNeutral,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'تعذر عرض الصورة',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10),
                    ),
                  );
                }
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    snapshot.data!.downloadUrl.toString(),
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 72,
                      height: 72,
                      alignment: Alignment.center,
                      color: AppColors.tintNeutral,
                      child: const Text(
                        'تعذر التحميل',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
