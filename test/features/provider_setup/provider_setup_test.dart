import 'package:fe_alkhedma/core/config/reference_catalogue.dart';
import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/core/theme/app_theme.dart';
import 'package:fe_alkhedma/features/provider_setup/application/provider_setup_cubit.dart';
import 'package:fe_alkhedma/features/provider_setup/data/provider_setup_repository.dart';
import 'package:fe_alkhedma/features/provider_setup/domain/provider_setup_data.dart';
import 'package:fe_alkhedma/features/provider_setup/domain/provider_setup_validator.dart';
import 'package:fe_alkhedma/features/provider_setup/presentation/provider_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ReferenceCatalogue catalogue;

  setUpAll(() async {
    catalogue = await ReferenceCatalogue.load();
  });

  test('enforces one known service and the EGP 300 floor in piastres', () {
    final validator = ProviderSetupValidator(catalogue);
    final base = ProviderSetupData(
      fullName: 'مقدم خدمة',
      serviceCategoryId: 'cat-plumbing',
      startingPriceEgp: '300',
      governorateIds: const {'gov-cairo'},
      weekdays: const {6},
    );

    expect(validator.validate(base), isEmpty);
    expect(
      validator.validate(
        base.copyWith(startingPriceEgp: '299'),
      )['startingPriceEgp'],
      isNotNull,
    );
    expect(
      validator.validate(
        base.copyWith(serviceCategoryId: 'cat-not-approved'),
      )['serviceCategoryId'],
      isNotNull,
    );
    expect(base.startingPricePiastres, 30000);
  });

  test(
    'requires coverage and rejects invalid or overlapping schedule periods',
    () {
      final validator = ProviderSetupValidator(catalogue);
      final data = ProviderSetupData(
        fullName: 'مقدم خدمة',
        serviceCategoryId: 'cat-plumbing',
        startingPriceEgp: '300',
        weekdays: const {6},
        periods: const [
          WorkingPeriod(startTime: '09:00', endTime: '13:00'),
          WorkingPeriod(startTime: '12:30', endTime: '16:00'),
        ],
      );

      expect(validator.validate(data)['governorateIds'], isNotNull);
      expect(
        validator.validate(
          data.copyWith(governorateIds: const {'gov-cairo'}),
        )['periods'],
        isNotNull,
      );
      expect(
        validator.validate(
          data.copyWith(
            governorateIds: const {'gov-cairo'},
            periods: const [
              WorkingPeriod(startTime: '20:00', endTime: '02:00'),
            ],
          ),
        )['periods'],
        isNotNull,
      );
    },
  );

  test(
    'repository sends provider writes using frozen route payloads',
    () async {
      final remote = _FakeRemoteDataSource();
      final repository = ApiProviderSetupRepository(
        remote: remote,
        catalogue: catalogue,
      );
      final data = ProviderSetupData(
        fullName: 'مقدم خدمة',
        serviceCategoryId: 'cat-plumbing',
        startingPriceEgp: '300.50',
        governorateIds: const {'gov-cairo'},
        weekdays: const {6, 7},
        periods: const [WorkingPeriod(startTime: '09:00', endTime: '13:00')],
      );

      await repository.saveSection(ProviderSetupSection.service, data);
      await repository.saveSection(ProviderSetupSection.coverage, data);
      await repository.saveSection(ProviderSetupSection.schedule, data);
      await repository.saveSection(ProviderSetupSection.profile, data);

      expect(remote.putBodies['/api/v1/provider-services/me'], {
        'serviceCategoryId': 'cat-plumbing',
        'startingPricePiastres': 30050,
      });
      expect(remote.putBodies['/api/v1/provider-coverage/me'], {
        'governorateIds': ['gov-cairo'],
      });
      expect(remote.putBodies['/api/v1/provider-schedule/me']!['workingDays'], [
        {
          'weekday': 6,
          'periods': [
            {'startTime': '09:00', 'endTime': '13:00'},
          ],
        },
        {
          'weekday': 7,
          'periods': [
            {'startTime': '09:00', 'endTime': '13:00'},
          ],
        },
      ]);
      expect(remote.patchBodies['/api/v1/accounts/me'], {
        'fullName': 'مقدم خدمة',
      });
      expect(remote.patchBodies['/api/v1/accounts/me/profile'], {
        'bio': null,
        'yearsOfExperience': null,
      });
    },
  );

  test(
    'profile save reports an uncertain second request and preserves transport details',
    () async {
      final remote = _FakeRemoteDataSource();
      remote.patchFailures['/api/v1/accounts/me/profile'] = const ApiException(
        message: 'انتهت مهلة الاتصال بالخادم',
        code: 'TIMEOUT',
        isTimeout: true,
      );
      final repository = ApiProviderSetupRepository(
        remote: remote,
        catalogue: catalogue,
      );

      ApiException? thrown;
      try {
        await repository.saveSection(
          ProviderSetupSection.profile,
          ProviderSetupData(
            fullName: 'مقدم خدمة',
            bio: 'نبذة تجريبية',
            yearsOfExperience: '5',
          ),
        );
      } on ApiException catch (error) {
        thrown = error;
      }

      expect(thrown, isNotNull);
      expect(
        thrown!.message,
        'تم حفظ الاسم، لكن تعذر تأكيد حفظ بقية بيانات الملف. '
        'راجع النبذة وسنوات الخبرة قبل إعادة المحاولة.',
      );
      expect(thrown.code, 'TIMEOUT');
      expect(thrown.isTimeout, isTrue);
      expect(thrown.isNetworkError, isFalse);
      expect(remote.patchBodies.keys, [
        '/api/v1/accounts/me',
        '/api/v1/accounts/me/profile',
      ]);
    },
  );

  test(
    'Cubit keeps input after API failure and prevents invalid partial setup',
    () async {
      final repository = _FakeRepository()
        ..failOnSection = ProviderSetupSection.schedule;
      repository.failure = const ApiException(
        message: 'تعذر الحفظ',
        statusCode: 503,
        code: 'SERVICE_UNAVAILABLE',
      );
      final cubit = ProviderSetupCubit(
        repository: repository,
        catalogue: catalogue,
      );
      await cubit.load();
      cubit.update(cubit.state.data.copyWith(fullName: 'مقدم خدمة'));

      expect(await cubit.continueOrSave(), isTrue);
      expect(cubit.state.step, 1);
      expect(await cubit.continueOrSave(), isFalse);
      expect(cubit.state.fieldErrors['serviceCategoryId'], isNotNull);
      expect(repository.savedSections, isEmpty);

      cubit.update(
        cubit.state.data.copyWith(
          serviceCategoryId: 'cat-plumbing',
          startingPriceEgp: '300',
        ),
      );
      expect(await cubit.continueOrSave(), isTrue);
      cubit.update(
        cubit.state.data.copyWith(governorateIds: const {'gov-cairo'}),
      );
      expect(await cubit.continueOrSave(), isTrue);
      cubit.update(cubit.state.data.copyWith(weekdays: const {6}));
      expect(await cubit.continueOrSave(), isFalse);
      expect(
        cubit.state.errorMessage,
        'الخدمة غير متاحة حاليًا. حاولي مرة أخرى لاحقًا.',
      );
      expect(cubit.state.data.fullName, 'مقدم خدمة');
      expect(repository.savedSections, ProviderSetupSection.values);
      await cubit.close();
    },
  );

  test(
    'editing coverage saves only coverage and retains other sections',
    () async {
      final original = _validProviderData(catalogue);
      final repository = _FakeRepository()..data = original;
      final cubit = ProviderSetupCubit(
        repository: repository,
        catalogue: catalogue,
      );
      await cubit.load();
      cubit.editSection(ProviderSetupSection.coverage);
      final replacementGovernorate = catalogue.governorates
          .firstWhere((item) => !original.governorateIds.contains(item.id))
          .id;
      cubit.update(
        cubit.state.data.copyWith(governorateIds: {replacementGovernorate}),
      );

      expect(await cubit.continueOrSave(), isTrue);
      expect(repository.savedSections, [ProviderSetupSection.coverage]);
      expect(repository.data.governorateIds, {replacementGovernorate});
      expect(repository.data.serviceCategoryId, original.serviceCategoryId);
      expect(repository.data.startingPriceEgp, original.startingPriceEgp);
      expect(repository.data.weekdays, original.weekdays);
      await cubit.close();
    },
  );

  test(
    'replacing a service saves one selected service representation',
    () async {
      final original = _validProviderData(catalogue);
      final repository = _FakeRepository()..data = original;
      final cubit = ProviderSetupCubit(
        repository: repository,
        catalogue: catalogue,
      );
      await cubit.load();
      cubit.editSection(ProviderSetupSection.service);
      final replacementCategory = catalogue.serviceCategories
          .firstWhere((item) => item.id != original.serviceCategoryId)
          .id;
      cubit.update(
        cubit.state.data.copyWith(
          serviceCategoryId: replacementCategory,
          startingPriceEgp: '450',
        ),
      );

      expect(await cubit.continueOrSave(), isTrue);
      expect(repository.savedSections, [ProviderSetupSection.service]);
      expect(repository.data.serviceCategoryId, replacementCategory);
      expect(repository.data.startingPriceEgp, '450');
      await cubit.close();
    },
  );

  test('canceling section edit restores the saved values', () async {
    final original = _validProviderData(catalogue);
    final cubit = ProviderSetupCubit(
      repository: _FakeRepository()..data = original,
      catalogue: catalogue,
    );
    await cubit.load();
    cubit.editSection(ProviderSetupSection.service);
    cubit.update(
      cubit.state.data.copyWith(
        serviceCategoryId: catalogue.serviceCategories.last.id,
        startingPriceEgp: '900',
      ),
    );

    cubit.cancelSectionEdit();

    expect(cubit.state.data.serviceCategoryId, original.serviceCategoryId);
    expect(cubit.state.data.startingPriceEgp, original.startingPriceEgp);
    expect(cubit.state.isEditingSection, isFalse);
    await cubit.close();
  });

  test(
    'API validation, permission, network and timeout failures keep inputs',
    () async {
      final cases =
          <({
            ApiException error,
            String message,
            String fieldName,
            String? fieldError,
          })>[
            (
              error: const ApiException(
                message: 'The request fields are invalid.',
                statusCode: 422,
                code: 'VALIDATION_ERROR',
                fieldErrors: {
                  'startingPricePiastres': ['minimum_30000_piastres'],
                },
              ),
              message: 'راجعي البيانات المدخلة ثم حاولي مرة أخرى.',
              fieldName: 'startingPriceEgp',
              fieldError: 'الحد الأدنى لسعر الخدمة ٣٠٠ جنيه.',
            ),
            (
              error: const ApiException(
                message: 'ممنوع',
                statusCode: 403,
                code: 'FORBIDDEN',
              ),
              message: 'الحساب الحالي غير مسموح له بتعديل ملف مقدم الخدمة.',
              fieldName: 'serviceCategoryId',
              fieldError: null,
            ),
            (
              error: const ApiException(
                message: 'تعذر الاتصال بالشبكة',
                code: 'NETWORK_ERROR',
                isNetworkError: true,
              ),
              message: 'تعذر الاتصال بالشبكة',
              fieldName: 'serviceCategoryId',
              fieldError: null,
            ),
            (
              error: const ApiException(
                message: 'انتهت مهلة الاتصال بالخادم',
                code: 'TIMEOUT',
                isTimeout: true,
              ),
              message: 'انتهت مهلة الاتصال بالخادم',
              fieldName: 'serviceCategoryId',
              fieldError: null,
            ),
          ];

      for (final testCase in cases) {
        final original = _validProviderData(catalogue);
        final repository = _FakeRepository()
          ..data = original
          ..failOnSection = ProviderSetupSection.service
          ..failure = testCase.error;
        final cubit = ProviderSetupCubit(
          repository: repository,
          catalogue: catalogue,
        );
        await cubit.load();
        cubit.editSection(ProviderSetupSection.service);
        final edited = cubit.state.data.copyWith(startingPriceEgp: '475');
        cubit.update(edited);

        expect(await cubit.continueOrSave(), isFalse);
        expect(cubit.state.errorMessage, testCase.message);
        expect(
          cubit.state.fieldErrors[testCase.fieldName],
          testCase.fieldError,
        );
        expect(cubit.state.data.startingPriceEgp, '475');
        expect(repository.data.startingPriceEgp, original.startingPriceEgp);
        await cubit.close();
      }
    },
  );

  test(
    'maps backend schedule fields and validation codes to Arabic UI errors',
    () async {
    final original = _validProviderData(catalogue);
    final repository = _FakeRepository()
      ..data = original
      ..failOnSection = ProviderSetupSection.schedule
      ..failure = const ApiException(
        message: 'The request fields are invalid.',
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        fieldErrors: {
          'workingDays[0].weekday': ['must_be_1_to_7'],
          'workingDays[0].periods': ['overlap_not_allowed'],
        },
      );
    final cubit = ProviderSetupCubit(
      repository: repository,
      catalogue: catalogue,
    );
    await cubit.load();
    cubit.editSection(ProviderSetupSection.schedule);

    expect(await cubit.continueOrSave(), isFalse);
    expect(cubit.state.errorMessage, 'راجعي البيانات المدخلة ثم حاولي مرة أخرى.');
    expect(cubit.state.fieldErrors['weekdays'], 'اختاري يوم عمل صحيحًا.');
    expect(cubit.state.fieldErrors['periods'], 'فترات العمل لا يمكن أن تتداخل.');
    await cubit.close();
    },
  );

  testWidgets(
    'screen renders Arabic RTL profile form and validates before continuing',
    (tester) async {
      final repository = _FakeRepository();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          theme: AppTheme.light,
          home: ProviderSetupScreen(
            catalogue: catalogue,
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('المعلومات الأساسية'), findsOneWidget);
      expect(find.text('صورة الملف الشخصي اختيارية'), findsOneWidget);
      expect(find.text('الاسم الكامل'), findsOneWidget);
      expect(find.text('التالي'), findsOneWidget);
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      expect(find.text('اكتبي الاسم الكامل بحد أقصى ١٠٠ حرف.'), findsOneWidget);
    },
  );
}

ProviderSetupData _validProviderData(ReferenceCatalogue catalogue) =>
    ProviderSetupData(
      fullName: 'مقدم خدمة',
      serviceCategoryId: catalogue.serviceCategories.first.id,
      startingPriceEgp: '350',
      governorateIds: {catalogue.governorates.first.id},
      weekdays: const {6},
      periods: const [WorkingPeriod(startTime: '09:00', endTime: '13:00')],
    );

class _FakeRepository implements ProviderSetupRepository {
  ProviderSetupData data = const ProviderSetupData();
  final List<ProviderSetupSection> savedSections = [];
  ProviderSetupSection? failOnSection;
  Object? failure;

  @override
  Future<ProviderSetupData> load() async => data;

  @override
  Future<void> saveSection(
    ProviderSetupSection section,
    ProviderSetupData value,
  ) async {
    savedSections.add(section);
    if (section == failOnSection) {
      final error = failure;
      if (error != null) throw error;
    }
    data = value;
  }
}

class _FakeRemoteDataSource implements ProviderSetupRemoteDataSource {
  final readBodies = <String, Map<String, dynamic>>{};
  final patchBodies = <String, Map<String, Object?>>{};
  final putBodies = <String, Map<String, Object?>>{};
  final patchFailures = <String, ApiException>{};

  @override
  Future<Map<String, dynamic>> read(
    String path, {
    bool missingIsEmpty = false,
  }) async => readBodies[path] ?? <String, dynamic>{};

  @override
  Future<Map<String, dynamic>> patch(
    String path,
    Map<String, Object?> body,
  ) async {
    patchBodies[path] = body;
    final failure = patchFailures[path];
    if (failure != null) throw failure;
    return body.cast<String, dynamic>();
  }

  @override
  Future<Map<String, dynamic>> put(
    String path,
    Map<String, Object?> body,
  ) async {
    putBodies[path] = body;
    return body.cast<String, dynamic>();
  }
}
