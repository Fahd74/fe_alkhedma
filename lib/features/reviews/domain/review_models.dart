class ProviderReply {
  const ProviderReply({required this.text, required this.createdAt});

  final String text;
  final DateTime createdAt;

  factory ProviderReply.fromJson(Map<String, dynamic> json) {
    return ProviderReply(
      text: json['text'] as String? ?? '',
      createdAt: _parseDate(json['createdAt']),
    );
  }
}

class Review {
  const Review({
    required this.reviewId,
    required this.bookingId,
    required this.providerId,
    required this.customerDisplayName,
    required this.rating,
    required this.createdAt,
    this.comment,
    this.reply,
  });

  final String reviewId;
  final String bookingId;
  final String providerId;
  final String customerDisplayName;
  final int rating;
  final String? comment;
  final DateTime createdAt;
  final ProviderReply? reply;

  bool get hasReply => reply != null;

  factory Review.fromJson(Map<String, dynamic> json) {
    final rawReply = json['reply'];
    return Review(
      reviewId: _stringValue(json['reviewId'] ?? json['id']),
      bookingId: _stringValue(json['bookingId']),
      providerId: _stringValue(json['providerId']),
      customerDisplayName: _stringValue(json['customerDisplayName']),
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      comment: json['comment'] as String?,
      createdAt: _parseDate(json['createdAt']),
      reply: rawReply is Map
          ? ProviderReply.fromJson(Map<String, dynamic>.from(rawReply))
          : null,
    );
  }
}

String _stringValue(Object? value) => value is String ? value : '';

DateTime _parseDate(Object? value) {
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}
