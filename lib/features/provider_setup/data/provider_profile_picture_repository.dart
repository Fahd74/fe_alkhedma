import 'package:image_picker/image_picker.dart';

import '../../media/application/media_image_service.dart';
import '../../media/data/media_repository.dart';
import '../../media/domain/media_models.dart';
import 'provider_setup_repository.dart';

abstract interface class ProviderProfilePictureRepository {
  Future<MediaImageSelection?> pick();
  Future<String> upload(MediaImageSelection selection);
  Future<void> attach(String mediaAssetId);
  Future<Uri> downloadUrl(String mediaAssetId);
}

class ApiProviderProfilePictureRepository
    implements ProviderProfilePictureRepository {
  const ApiProviderProfilePictureRepository({
    required ProviderSetupRemoteDataSource accounts,
    required MediaImageService images,
    required MediaRepository media,
    required MediaCompressionPolicy policy,
  }) : _accounts = accounts,
       _images = images,
       _media = media,
       _policy = policy;

  final ProviderSetupRemoteDataSource _accounts;
  final MediaImageService _images;
  final MediaRepository _media;
  final MediaCompressionPolicy _policy;

  @override
  Future<MediaImageSelection?> pick() =>
      _images.pickAndCompress(source: ImageSource.gallery, policy: _policy);

  @override
  Future<String> upload(MediaImageSelection selection) async {
    final asset = await _media.uploadSelection(
      selection: selection,
      purpose: MediaPurpose.providerProfilePicture,
    );
    return asset.mediaAssetId;
  }

  @override
  Future<void> attach(String mediaAssetId) async {
    await _accounts.patch('/api/v1/accounts/me', {
      'profilePictureMediaAssetId': mediaAssetId,
    });
  }

  @override
  Future<Uri> downloadUrl(String mediaAssetId) async =>
      (await _media.getDownloadUrl(mediaAssetId)).downloadUrl;
}
