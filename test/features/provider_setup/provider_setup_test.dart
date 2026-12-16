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
      expect(cubit.state.errorMessage, 'تعذر الحفظ');
      expect(cubit.state.data.fullName, 'مقدم خدمة');
      expect(repository.savedSections, ProviderSetupSection.values);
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
