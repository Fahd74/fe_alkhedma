class ChatDraft {
  const ChatDraft({
    required this.draftId,
    required this.text,
    required this.idempotencyKey,
  });

  final String draftId;
  final String text;
  final String idempotencyKey;
}
