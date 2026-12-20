import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/network/api_models.dart';
import '../application/media_image_service.dart';
import '../domain/media_models.dart';

typedef MediaUploadExecutor = Future<int> Function({
  required Uri url,
  required Map<String, String> headers,
  required List<int> bytes,
});

class MediaRepository {
  const MediaRepository(
    this._client, {
    MediaUploadExecutor? uploadExecutor,
  }) : _uploadExecutor = uploadExecutor;

  static const maxSourceBytes = 5 * 1024 * 1024;

  final ApiClient _client;
  final MediaUploadExecutor? _uploadExecutor;

  Future<MediaAsset> upload({
    required MediaPurpose purpose,
    required MediaContentType contentType,
    required List<int> bytes,
    String? bookingId,
  }) async {
    _validateUploadInput(
      purpose: purpose,
      bytes: bytes,
      bookingId: bookingId,
    );

    final session = await _createSession(
      purpose: purpose,
      contentType: contentType,
      sizeBytes: bytes.length,
      bookingId: bookingId,
    );
    final statusCode = await (_uploadExecutor ?? _uploadBytes)(
      url: session.uploadUrl,
      headers: {
        'Content-Type': contentType.value,
        ...session.requiredHeaders,
      },
      bytes: bytes,
    );
    if (statusCode < 200 || statusCode >= 300) {
      throw ApiException(
        message: 'فشل رفع الصورة إلى التخزين.',
        statusCode: statusCode,
        code: 'MEDIA_UPLOAD_FAILED',
      );
    }

    final response = await _client.post(
      '/api/v1/media/${Uri.encodeComponent(session.mediaAssetId)}/complete',
      body: {'purpose': purpose.value},
      options: RequestOptions(
        requiresAuth: true,
        idempotencyKey: RequestOptions.generateIdempotencyKey(),
      ),
    );
    return MediaAsset.fromJson(_dataMap(response));
  }

  Future<MediaAsset> uploadSelection({
    required MediaImageSelection selection,
    required MediaPurpose purpose,
    String? bookingId,
  }) {
    return upload(
      purpose: purpose,
      contentType: selection.contentType,
      bytes: selection.bytes,
      bookingId: bookingId,
    );
  }

  Future<MediaDownload> getDownloadUrl(String mediaAssetId) async {
    _validateId(mediaAssetId);
    final response = await _client.get(
      '/api/v1/media/${Uri.encodeComponent(mediaAssetId)}/download-url',
      options: const RequestOptions(requiresAuth: true),
    );
    return MediaDownload.fromJson(_dataMap(response));
  }

  Future<void> delete(String mediaAssetId) async {
    _validateId(mediaAssetId);
    await _client.delete(
      '/api/v1/media/${Uri.encodeComponent(mediaAssetId)}',
      options: const RequestOptions(requiresAuth: true),
    );
  }

  Future<MediaUploadSession> _createSession({
    required MediaPurpose purpose,
    required MediaContentType contentType,
    required int sizeBytes,
    String? bookingId,
  }) async {
    final response = await _client.post(
      '/api/v1/media/upload-sessions',
      body: {
        'purpose': purpose.value,
        'contentType': contentType.value,
        'sizeBytes': sizeBytes,
        if (bookingId != null && bookingId.trim().isNotEmpty)
          'bookingId': bookingId.trim(),
      },
      options: RequestOptions(
        requiresAuth: true,
        idempotencyKey: RequestOptions.generateIdempotencyKey(),
      ),
    );
    return MediaUploadSession.fromJson(_dataMap(response));
  }

  Future<int> _uploadBytes({
    required Uri url,
    required Map<String, String> headers,
    required List<int> bytes,
  }) async {
    final client = HttpClient();
    try {
      final request = await client.putUrl(url);
      headers.forEach(request.headers.set);
      request.add(bytes);
      final response = await request.close();
      await response.drain<void>();
      return response.statusCode;
    } finally {
      client.close(force: false);
    }
  }

  void _validateUploadInput({
    required MediaPurpose purpose,
    required List<int> bytes,
    required String? bookingId,
  }) {
    if (bytes.isEmpty || bytes.length > maxSourceBytes) {
      throw const ApiException(
        message: 'حجم الصورة يجب أن يكون بين 1 و5 ميجابايت.',
        code: 'MEDIA_SIZE_INVALID',
      );
    }
    final requiresBooking =
        purpose == MediaPurpose.bookingClarificationRequest ||
        purpose == MediaPurpose.bookingClarificationResponse;
    if (requiresBooking && (bookingId == null || bookingId.trim().isEmpty)) {
      throw const ApiException(
        message: 'معرّف الحجز مطلوب لصورة التوضيح.',
        code: 'MEDIA_BOOKING_REQUIRED',
      );
    }
  }

  void _validateId(String value) {
    if (value.trim().isEmpty || value.length > 128) {
      throw const ApiException(
        message: 'معرّف الصورة غير صالح.',
        code: 'INVALID_REQUEST',
      );
    }
  }

  Map<String, dynamic> _dataMap(dynamic response) {
    if (response is Map<String, dynamic> && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    if (response is Map<String, dynamic>) return response;
    throw const FormatException('استجابة Media غير متوافقة مع العقد.');
  }
}
