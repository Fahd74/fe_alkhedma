enum MediaPurpose {
  providerProfilePicture('providerProfilePicture'),
  bookingRequest('bookingRequest'),
  bookingClarificationRequest('bookingClarificationRequest'),
  bookingClarificationResponse('bookingClarificationResponse');

  const MediaPurpose(this.value);

  final String value;
}

enum MediaContentType {
  jpeg('image/jpeg'),
  png('image/png'),
  webp('image/webp');

  const MediaContentType(this.value);

  final String value;
}

class MediaUploadSession {
  const MediaUploadSession({
    required this.mediaAssetId,
    required this.uploadUrl,
    required this.expiresAt,
    this.requiredHeaders = const {},
  });

  final String mediaAssetId;
  final Uri uploadUrl;
  final DateTime expiresAt;
  final Map<String, String> requiredHeaders;

  factory MediaUploadSession.fromJson(Map<String, dynamic> json) {
    final id = json['mediaAssetId'];
    final url = json['uploadUrl'];
    final expiresAt = json['expiresAt'];
    final headers = json['requiredHeaders'];
    if (id is! String || id.trim().isEmpty ||
        url is! String || Uri.tryParse(url) == null ||
        expiresAt is! String || DateTime.tryParse(expiresAt) == null) {
      throw const FormatException('بيانات جلسة رفع الصورة غير متوافقة مع العقد.');
    }
    return MediaUploadSession(
      mediaAssetId: id,
      uploadUrl: Uri.parse(url),
      expiresAt: DateTime.parse(expiresAt),
      requiredHeaders: headers is Map
          ? headers.map((key, value) => MapEntry('$key', '$value'))
          : const {},
    );
  }
}

class MediaAsset {
  const MediaAsset({
    required this.mediaAssetId,
    required this.purpose,
    required this.contentType,
    required this.sizeBytes,
    required this.status,
  });

  final String mediaAssetId;
  final MediaPurpose purpose;
  final MediaContentType contentType;
  final int sizeBytes;
  final String status;

  factory MediaAsset.fromJson(Map<String, dynamic> json) {
    final id = json['mediaAssetId'];
    final purpose = _purpose(json['purpose']);
    final contentType = _contentType(json['contentType']);
    final sizeBytes = json['sizeBytes'];
    final status = json['status'];
    if (id is! String || id.trim().isEmpty || purpose == null ||
        contentType == null || sizeBytes is! int || sizeBytes < 1 ||
        status is! String || status != 'ready') {
      throw const FormatException('بيانات الصورة المكتملة غير متوافقة مع العقد.');
    }
    return MediaAsset(
      mediaAssetId: id,
      purpose: purpose,
      contentType: contentType,
      sizeBytes: sizeBytes,
      status: status,
    );
  }
}

class MediaDownload {
  const MediaDownload({required this.downloadUrl, required this.expiresAt});

  final Uri downloadUrl;
  final DateTime expiresAt;

  factory MediaDownload.fromJson(Map<String, dynamic> json) {
    final url = json['downloadUrl'];
    final expiresAt = json['expiresAt'];
    if (url is! String || Uri.tryParse(url) == null ||
        expiresAt is! String || DateTime.tryParse(expiresAt) == null) {
      throw const FormatException('بيانات رابط تنزيل الصورة غير متوافقة مع العقد.');
    }
    return MediaDownload(
      downloadUrl: Uri.parse(url),
      expiresAt: DateTime.parse(expiresAt),
    );
  }
}

MediaPurpose? _purpose(Object? value) {
  for (final item in MediaPurpose.values) {
    if (item.value == value) return item;
  }
  return null;
}

MediaContentType? _contentType(Object? value) {
  for (final item in MediaContentType.values) {
    if (item.value == value) return item;
  }
  return null;
}
