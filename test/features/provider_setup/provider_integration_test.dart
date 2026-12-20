import 'dart:convert';

import 'package:fe_alkhedma/core/config/reference_catalogue.dart';
import 'package:fe_alkhedma/core/network/api_client.dart';
import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/core/theme/app_theme.dart';
import 'package:fe_alkhedma/features/media/application/media_image_service.dart';
import 'package:fe_alkhedma/features/media/data/media_repository.dart';
import 'package:fe_alkhedma/features/media/domain/media_models.dart';
import 'package:fe_alkhedma/features/provider_setup/application/provider_setup_cubit.dart';
import 'package:fe_alkhedma/features/provider_setup/data/provider_profile_picture_repository.dart';
import 'package:fe_alkhedma/features/provider_setup/data/provider_setup_repository.dart';
import 'package:fe_alkhedma/features/provider_setup/domain/provider_setup_data.dart';
import 'package:fe_alkhedma/features/provider_setup/domain/provider_setup_validator.dart';
import 'package:fe_alkhedma/features/provider_setup/presentation/provider_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ReferenceCatalogue catalogue;
  late _SetupRepository setup;
  late _Pictures pictures;

  setUpAll(() async {
    catalogue = await ReferenceCatalogue.load();
  });

  setUp(() {
    setup = _SetupRepository(
      ProviderSetupData(
        fullName: 'مقدم خدمة تجريبي',
        serviceCategoryId: catalogue.serviceCategories.first.id,
        startingPriceEgp: '350',
        governorateIds: {catalogue.governorates.first.id},
        weekdays: const {1},
      ),
    );
    pictures = _Pictures(setup);
  });

  test('selected picture uploads only when the profile is saved', () async {
    final cubit = ProviderSetupCubit(
      repository: setup,
      catalogue: catalogue,
      profilePictures: pictures,
    );
    await cubit.load();
    expect(cubit.state.isComplete, isTrue);
    cubit.editSection(ProviderSetupSection.profile);
    await cubit.pickPicture();
    expect(cubit.state.pictureSelection, isNotNull);
    expect(pictures.uploads, 0);

    expect(await cubit.continueOrSave(), isTrue);
    expect(pictures.uploads, 1);
    expect(pictures.attached, ['asset-1']);
    expect(cubit.state.data.profilePictureMediaAssetId, 'asset-1');
    expect(cubit.state.pictureSelection, isNull);
    expect(cubit.state.isComplete, isTrue);
    await cubit.close();
  });

  test(
    'profile adapter uses the shared provider picture purpose and account route',
    () async {
      final accounts = _Accounts();
      final media = _Media();
      final images = _Images();
      const policy = MediaCompressionPolicy(
        minWidth: 1600,
        minHeight: 1600,
        quality: 80,
        format: CompressFormat.jpeg,
      );
      final repository = ApiProviderProfilePictureRepository(
        accounts: accounts,
        images: images,
        media: media,
        policy: policy,
      );
      final selection = await repository.pick();
      expect(images.source, ImageSource.gallery);
      expect(images.policy, same(policy));
      final id = await repository.upload(selection!);
      expect(media.purpose, MediaPurpose.providerProfilePicture);
      await repository.attach(id);
      expect(accounts.path, '/api/v1/accounts/me');
      expect(accounts.body, {'profilePictureMediaAssetId': 'uploaded-asset'});
      expect(
        await repository.downloadUrl(id),
        Uri.parse('https://example.test/image'),
      );
    },
  );

  test(
    'failed attachment keeps the selection and reuses the uploaded asset',
    () async {
      setup.data = setup.data.copyWith(profilePictureMediaAssetId: 'old-asset');
      pictures.failAttach = true;
      final cubit = ProviderSetupCubit(
        repository: setup,
        catalogue: catalogue,
        profilePictures: pictures,
      );
      await cubit.load();
      expect(
        cubit.state.pictureUrl,
        Uri.parse('https://example.test/old-asset'),
      );
      cubit.editSection(ProviderSetupSection.profile);
      await cubit.pickPicture();
      expect(await cubit.continueOrSave(), isFalse);
      expect(cubit.state.data.profilePictureMediaAssetId, 'old-asset');
      expect(cubit.state.pictureSelection, isNotNull);
      expect(pictures.uploads, 1);

      pictures.failAttach = false;
      expect(await cubit.continueOrSave(), isTrue);
      expect(pictures.uploads, 1);
      expect(pictures.attached, ['asset-1']);
      await cubit.close();
    },
  );

  test('failed upload leaves the previous picture in place', () async {
    setup.data = setup.data.copyWith(profilePictureMediaAssetId: 'old-asset');
    pictures.failUpload = true;
    final cubit = ProviderSetupCubit(
      repository: setup,
      catalogue: catalogue,
      profilePictures: pictures,
    );
    await cubit.load();
    cubit.editSection(ProviderSetupSection.profile);
    await cubit.pickPicture();
    expect(await cubit.continueOrSave(), isFalse);
    expect(setup.data.profilePictureMediaAssetId, 'old-asset');
    expect(cubit.state.pictureSelection, isNotNull);
    expect(pictures.attached, isEmpty);
    await cubit.cancelSectionEdit();
    expect(cubit.state.pictureSelection, isNull);
    await cubit.close();
  });

  test(
    'a readback missing the saved schedule cannot show completion',
    () async {
      setup.dropScheduleOnSave = true;
      setup.data = setup.data.copyWith(weekdays: const {});
      final cubit = ProviderSetupCubit(repository: setup, catalogue: catalogue);
      await cubit.load();
      expect(cubit.state.isComplete, isFalse);
      expect(await cubit.continueOrSave(), isTrue);
      expect(await cubit.continueOrSave(), isTrue);
      expect(await cubit.continueOrSave(), isTrue);
      cubit.update(cubit.state.data.copyWith(weekdays: const {1}));
      expect(await cubit.continueOrSave(), isFalse);
      expect(cubit.state.isComplete, isFalse);
      expect(cubit.state.section, ProviderSetupSection.schedule);
      setup.dropScheduleOnSave = false;
      expect(await cubit.continueOrSave(), isTrue);
      expect(cubit.state.isComplete, isTrue);
      expect(
        setup.saveCalls.where(
          (section) => section == ProviderSetupSection.schedule,
        ),
        hasLength(2),
      );
      await cubit.close();
    },
  );

  test('retry saves only changed or unconfirmed sections', () async {
    setup.data = setup.data.copyWith(weekdays: const {});
    setup.failOn = ProviderSetupSection.coverage;
    final cubit = ProviderSetupCubit(repository: setup, catalogue: catalogue);
    await cubit.load();
    expect(await cubit.continueOrSave(), isTrue);
    expect(await cubit.continueOrSave(), isTrue);
    expect(await cubit.continueOrSave(), isTrue);
    cubit.update(cubit.state.data.copyWith(weekdays: const {1}));
    expect(await cubit.continueOrSave(), isFalse);
    expect(setup.saveCalls, [
      ProviderSetupSection.profile,
      ProviderSetupSection.service,
      ProviderSetupSection.coverage,
    ]);
    setup.failOn = null;
    cubit.update(cubit.state.data.copyWith(startingPriceEgp: '400'));
    expect(await cubit.continueOrSave(), isTrue);
    expect(setup.saveCalls.skip(3), [
      ProviderSetupSection.service,
      ProviderSetupSection.coverage,
      ProviderSetupSection.schedule,
    ]);
    await cubit.close();
  });

  testWidgets('picture preview can be cancelled before saving', (tester) async {
    setup.data = const ProviderSetupData();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: AppTheme.light,
        home: ProviderSetupScreen(
          catalogue: catalogue,
          repository: setup,
          profilePictures: pictures,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('اختيار صورة'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(pictures.uploads, 0);
    await tester.tap(find.text('إلغاء الصورة المختارة'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    expect(pictures.uploads, 0);
  });
}

class _SetupRepository implements ProviderSetupRepository {
  _SetupRepository(this.data);
  ProviderSetupData data;
  bool dropScheduleOnSave = false;
  ProviderSetupSection? failOn;
  final saveCalls = <ProviderSetupSection>[];

  @override
  Future<ProviderSetupData> load() async => data;

  @override
  Future<void> saveSection(
    ProviderSetupSection section,
    ProviderSetupData value,
  ) async {
    saveCalls.add(section);
    if (section == failOn) {
      throw const ApiException(message: 'تعذر الحفظ', isNetworkError: true);
    }
    data = dropScheduleOnSave && section == ProviderSetupSection.schedule
        ? value.copyWith(weekdays: const {})
        : value;
  }
}

class _Pictures implements ProviderProfilePictureRepository {
  _Pictures(this.setup);
  final _SetupRepository setup;
  int uploads = 0;
  bool failUpload = false;
  bool failAttach = false;
  final attached = <String>[];

  @override
  Future<MediaImageSelection?> pick() async => MediaImageSelection(
    bytes: base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
    ),
    contentType: MediaContentType.png,
    sourceName: 'test.png',
  );

  @override
  Future<String> upload(MediaImageSelection selection) async {
    uploads++;
    if (failUpload) {
      throw const ApiException(
        message: 'تعذر رفع الصورة.',
        code: 'MEDIA_UPLOAD_FAILED',
      );
    }
    return 'asset-$uploads';
  }

  @override
  Future<void> attach(String mediaAssetId) async {
    if (failAttach) {
      throw const ApiException(
        message: 'الخدمة غير متاحة.',
        code: 'SERVICE_UNAVAILABLE',
      );
    }
    attached.add(mediaAssetId);
    setup.data = setup.data.copyWith(profilePictureMediaAssetId: mediaAssetId);
  }

  @override
  Future<Uri> downloadUrl(String mediaAssetId) async =>
      Uri.parse('https://example.test/$mediaAssetId');
}

class _Images extends MediaImageService {
  ImageSource? source;
  MediaCompressionPolicy? policy;

  @override
  Future<MediaImageSelection?> pickAndCompress({
    required ImageSource source,
    required MediaCompressionPolicy policy,
  }) async {
    this.source = source;
    this.policy = policy;
    return MediaImageSelection(
      bytes: base64Decode('AA=='),
      contentType: MediaContentType.jpeg,
      sourceName: 'test.jpg',
    );
  }
}

class _Media extends MediaRepository {
  _Media() : super(ApiClient(baseUrl: 'https://example.test'));
  MediaPurpose? purpose;

  @override
  Future<MediaAsset> uploadSelection({
    required MediaImageSelection selection,
    required MediaPurpose purpose,
    String? bookingId,
  }) async {
    this.purpose = purpose;
    return MediaAsset(
      mediaAssetId: 'uploaded-asset',
      purpose: purpose,
      contentType: selection.contentType,
      sizeBytes: selection.bytes.length,
      status: 'ready',
    );
  }

  @override
  Future<MediaDownload> getDownloadUrl(String mediaAssetId) async =>
      MediaDownload(
        downloadUrl: Uri.parse('https://example.test/image'),
        expiresAt: DateTime.utc(2026, 12, 20),
      );
}

class _Accounts implements ProviderSetupRemoteDataSource {
  String? path;
  Map<String, Object?>? body;

  @override
  Future<Map<String, dynamic>> patch(
    String path,
    Map<String, Object?> body,
  ) async {
    this.path = path;
    this.body = body;
    return body.cast<String, dynamic>();
  }

  @override
  Future<Map<String, dynamic>> read(
    String path, {
    bool missingIsEmpty = false,
  }) => throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> put(String path, Map<String, Object?> body) =>
      throw UnimplementedError();
}
