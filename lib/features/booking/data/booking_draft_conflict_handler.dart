enum DraftSubmissionState {
  draft,
  pendingReview,
  uncertainTimeout,
  conflictReview,
  blocked,
}

enum DraftConflictResolutionAction {
  editDraft,
  reconfirmRetry,
  discardDraft,
  reconcileBeforeNewKey,
}

class BookingVersionComparison {
  const BookingVersionComparison({
    required this.baseVersion,
    required this.serverVersion,
    required this.serverStatus,
    this.changedFields = const [],
    this.isActionStillAllowed = true,
  });

  final int baseVersion;
  final int serverVersion;
  final String serverStatus;
  final List<String> changedFields;
  final bool isActionStillAllowed;

  bool get hasVersionMismatch => baseVersion != serverVersion;
}

class DraftConflictOutcome {
  const DraftConflictOutcome({
    required this.draftId,
    required this.nextState,
    required this.retainDraft,
    required this.allowAutomaticRetry,
    required this.allowedActions,
    this.serverBookingVersion,
    this.serverBookingStatus,
    this.changedFields = const [],
    this.idempotencyKey,
    this.reason,
  });

  final String draftId;
  final DraftSubmissionState nextState;
  final bool retainDraft;
  final bool allowAutomaticRetry;
  final List<DraftConflictResolutionAction> allowedActions;
  final int? serverBookingVersion;
  final String? serverBookingStatus;
  final List<String> changedFields;
  final String? idempotencyKey;
  final String? reason;
}

class BookingDraftConflictHandler {
  const BookingDraftConflictHandler({
    this.idempotencyRetentionWindow = const Duration(hours: 24),
  });

  final Duration idempotencyRetentionWindow;

  BookingVersionComparison compareVersions({
    required int baseBookingVersion,
    required int serverBookingVersion,
    required String serverBookingStatus,
    List<String> changedFields = const [],
    bool isActionStillAllowed = true,
  }) {
    final mismatch = baseBookingVersion != serverBookingVersion;
    return BookingVersionComparison(
      baseVersion: baseBookingVersion,
      serverVersion: serverBookingVersion,
      serverStatus: serverBookingStatus,
      changedFields: mismatch ? changedFields : const [],
      isActionStillAllowed: isActionStillAllowed,
    );
  }

  DraftConflictOutcome handleHttp409({
    required String draftId,
    required int serverBookingVersion,
    required String serverBookingStatus,
    List<String> changedFields = const [],
    bool isActionStillAllowed = false,
    String? idempotencyKey,
    String? reason,
  }) {
    if (!isActionStillAllowed) {
      return DraftConflictOutcome(
        draftId: draftId,
        nextState: DraftSubmissionState.blocked,
        retainDraft: true,
        allowAutomaticRetry: false,
        allowedActions: const [
          DraftConflictResolutionAction.editDraft,
          DraftConflictResolutionAction.discardDraft,
        ],
        serverBookingVersion: serverBookingVersion,
        serverBookingStatus: serverBookingStatus,
        changedFields: changedFields,
        idempotencyKey: idempotencyKey,
        reason:
            reason ??
            'تغيرت حالة الحجز على الخادم ولم يعد الإجراء المطلوب مسموحًا.',
      );
    }

    return DraftConflictOutcome(
      draftId: draftId,
      nextState: DraftSubmissionState.conflictReview,
      retainDraft: true,
      allowAutomaticRetry: false,
      allowedActions: const [
        DraftConflictResolutionAction.editDraft,
        DraftConflictResolutionAction.reconfirmRetry,
        DraftConflictResolutionAction.discardDraft,
      ],
      serverBookingVersion: serverBookingVersion,
      serverBookingStatus: serverBookingStatus,
      changedFields: changedFields,
      idempotencyKey: idempotencyKey,
      reason:
          reason ??
          'تغيرت نسخة الحجز على الخادم؛ يرجى مراجعة التغييرات قبل إعادة المحاولة.',
    );
  }

  DraftConflictOutcome handleAmbiguousTimeout({
    required String draftId,
    required String idempotencyKey,
    required DateTime firstAttemptAt,
    DateTime? now,
    String? reason,
  }) {
    final effectiveNow = (now ?? DateTime.now()).toUtc();
    final age = effectiveNow.difference(firstAttemptAt.toUtc());
    final withinWindow = !age.isNegative && age < idempotencyRetentionWindow;

    return DraftConflictOutcome(
      draftId: draftId,
      nextState: DraftSubmissionState.uncertainTimeout,
      retainDraft: true,
      allowAutomaticRetry: false,
      allowedActions: withinWindow
          ? const [
              DraftConflictResolutionAction.reconfirmRetry,
              DraftConflictResolutionAction.discardDraft,
            ]
          : const [
              DraftConflictResolutionAction.reconcileBeforeNewKey,
              DraftConflictResolutionAction.discardDraft,
            ],
      idempotencyKey: idempotencyKey,
      reason:
          reason ??
          (withinWindow
              ? 'انتهت مهلة الاتصال؛ احتفظ بالمسودة وسيُعاد استخدام نفس مفتاح الطلب عند إعادة المحاولة الصريحة.'
              : 'انتهت مهلة الاتصال خارج نافذة الـ 24 ساعة؛ يرجى مراجعة حالة الحجز على الخادم قبل إرسال طلب جديد.'),
    );
  }
}
