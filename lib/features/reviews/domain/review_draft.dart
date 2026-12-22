class ReviewDraft {
  const ReviewDraft({
    required this.draftId,
    this.rating,
    this.comment = '',
    this.replyText = '',
    required this.idempotencyKey,
    this.firstAttemptAt,
  });

  final String draftId;
  final int? rating;
  final String comment;
  final String replyText;
  final String idempotencyKey;
  final DateTime? firstAttemptAt;
}
