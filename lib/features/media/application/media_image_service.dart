import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_exceptions.dart';
import '../domain/media_models.dart';

class MediaCompressionPolicy {
  const MediaCompressionPolicy({
    required this.minWidth,
    required this.minHeight,
    required this.quality,
    required this.format,
  });

  final int minWidth;
  final int minHeight;
  final int quality;
  final CompressFormat format;
}

class MediaImageSelection {
  const MediaImageSelection({
    required this.bytes,
    required this.contentType,
    required this.sourceName,
  });

  final Uint8List bytes;
  final MediaContentType contentType;
  final String sourceName;
}

class MediaImageService {
  MediaImageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  static const maxSourceBytes = 5 * 1024 * 1024;

  final ImagePicker _picker;

  Future<MediaImageSelection?> pickAndCompress({
    required ImageSource source,
    required MediaCompressionPolicy policy,
  }) async {
    final file = await _picker.pickImage(source: source);
    if (file == null) return null;

    return _compressFile(file, policy);
  }

  Future<List<MediaImageSelection>> pickAndCompressMany({
    required MediaCompressionPolicy policy,
    required int limit,
  }) async {
    if (limit < 1 || limit > 3) {
      throw const ApiException(
        message: 'عدد الصور المسموح به يجب أن يكون من 1 إلى 3.',
        code: 'MEDIA_COUNT_INVALID',
      );
    }

    final files = limit == 1
        ? [await _picker.pickImage(source: ImageSource.gallery)]
        : await _picker.pickMultiImage(limit: limit);
    final selections = <MediaImageSelection>[];
    for (final file in files) {
      if (file == null) continue;
      selections.add(await _compressFile(file, policy));
    }
    return selections;
  }

  Future<MediaImageSelection> _compressFile(
    XFile file,
    MediaCompressionPolicy policy,
  ) async {

    final sourceBytes = await file.readAsBytes();
    if (sourceBytes.isEmpty || sourceBytes.length > maxSourceBytes) {
      throw const ApiException(
        message: 'حجم الصورة يجب أن يكون بين 1 و5 ميجابايت قبل الضغط.',
        code: 'MEDIA_SIZE_INVALID',
      );
    }

    final sourceType = _contentType(file.name, file.mimeType);
    if (sourceType == null) {
      throw const ApiException(
        message: 'نوع الصورة غير مدعوم. استخدمي JPG أو PNG أو WEBP.',
        code: 'MEDIA_TYPE_INVALID',
      );
    }

    final outputFormat = sourceType == MediaContentType.png
        ? CompressFormat.png
        : policy.format;
    final compressed = await FlutterImageCompress.compressWithList(
      sourceBytes,
      minWidth: policy.minWidth,
      minHeight: policy.minHeight,
      quality: policy.quality,
      format: outputFormat,
    );
    if (compressed.isEmpty || compressed.length > maxSourceBytes) {
      throw const ApiException(
        message: 'تعذر تجهيز الصورة بالحجم المسموح.',
        code: 'MEDIA_COMPRESSION_FAILED',
      );
    }

    final outputType = _formatToContentType(outputFormat);
    return MediaImageSelection(
      bytes: compressed,
      contentType: outputType,
      sourceName: file.name,
    );
  }

  MediaContentType? _contentType(String name, String? mimeType) {
    final normalizedMime = mimeType?.toLowerCase();
    if (normalizedMime == 'image/jpeg' || normalizedMime == 'image/jpg') {
      return MediaContentType.jpeg;
    }
    if (normalizedMime == 'image/png') return MediaContentType.png;
    if (normalizedMime == 'image/webp') return MediaContentType.webp;

    final extension = name.toLowerCase().split('.').last;
    return switch (extension) {
      'jpg' || 'jpeg' => MediaContentType.jpeg,
      'png' => MediaContentType.png,
      'webp' => MediaContentType.webp,
      _ => null,
    };
  }

  MediaContentType _formatToContentType(CompressFormat format) {
    return switch (format) {
      CompressFormat.jpeg => MediaContentType.jpeg,
      CompressFormat.png => MediaContentType.png,
      CompressFormat.webp => MediaContentType.webp,
      _ => throw const ApiException(
          message: 'صيغة الضغط غير مدعومة للرفع.',
          code: 'MEDIA_TYPE_INVALID',
        ),
    };
  }
}
