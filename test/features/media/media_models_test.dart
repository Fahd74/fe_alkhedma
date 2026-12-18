import 'package:fe_alkhedma/features/media/domain/media_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses the approved upload session contract', () {
    final session = MediaUploadSession.fromJson({
      'mediaAssetId': 'media-1',
      'uploadUrl': 'https://storage.example/upload',
      'expiresAt': '2026-12-18T10:00:00Z',
      'requiredHeaders': {'x-upsert': 'false'},
    });

    expect(session.mediaAssetId, 'media-1');
    expect(session.uploadUrl.host, 'storage.example');
    expect(session.requiredHeaders['x-upsert'], 'false');
  });

  test('rejects an incomplete media asset response', () {
    expect(
      () => MediaAsset.fromJson({
        'mediaAssetId': 'media-1',
        'purpose': 'bookingRequest',
        'contentType': 'image/jpeg',
        'sizeBytes': 100,
        'status': 'uploading',
      }),
      throwsFormatException,
    );
  });

  test('parses the expiring download URL contract', () {
    final download = MediaDownload.fromJson({
      'downloadUrl': 'https://storage.example/download',
      'expiresAt': '2026-12-18T10:00:00Z',
    });

    expect(download.downloadUrl.path, '/download');
  });
}
