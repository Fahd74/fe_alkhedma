import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/reference_catalogue.dart';
import '../../../core/network/api_exceptions.dart';
import '../data/provider_setup_repository.dart';
import '../domain/provider_setup_data.dart';
import '../domain/provider_setup_validator.dart';

class ProviderSetupState {
  const ProviderSetupState({
    this.data = const ProviderSetupData(),
    this.isLoading = true,
    this.isSaving = false,
    this.isComplete = false,
    this.isEditingSection = false,
    this.step = 0,
    this.errorMessage,
    this.fieldErrors = const {},
  });

  final ProviderSetupData data;
  final bool isLoading;
  final bool isSaving;
  final bool isComplete;
  final bool isEditingSection;
  final int step;
  final String? errorMessage;
  final Map<String, String> fieldErrors;

  ProviderSetupSection get section => ProviderSetupSection.values[step];

  ProviderSetupState copyWith({
    ProviderSetupData? data,
    bool? isLoading,
    bool? isSaving,
    bool? isComplete,
    bool? isEditingSection,
    int? step,
    String? errorMessage,
    bool clearError = false,
    Map<String, String>? fieldErrors,
  }) => ProviderSetupState(
    data: data ?? this.data,
    isLoading: isLoading ?? this.isLoading,
    isSaving: isSaving ?? this.isSaving,
    isComplete: isComplete ?? this.isComplete,
    isEditingSection: isEditingSection ?? this.isEditingSection,
    step: step ?? this.step,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    fieldErrors: fieldErrors ?? this.fieldErrors,
  );
}

class ProviderSetupCubit extends Cubit<ProviderSetupState> {
  ProviderSetupCubit({
    required ProviderSetupRepository repository,
    required ReferenceCatalogue catalogue,
  }) : _repository = repository,
       _validator = ProviderSetupValidator(catalogue),
       super(const ProviderSetupState());

  final ProviderSetupRepository _repository;
  final ProviderSetupValidator _validator;
  ProviderSetupData? _sectionEditSnapshot;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final data = await _repository.load();
      emit(state.copyWith(data: data, isLoading: false));
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _messageFor(error)));
    }
  }

  void update(ProviderSetupData data) =>
      emit(state.copyWith(data: data, clearError: true, fieldErrors: const {}));

  void editSection(ProviderSetupSection section) {
    _sectionEditSnapshot = state.data;
    emit(
      state.copyWith(
        step: section.index,
        isEditingSection: true,
        isComplete: false,
        clearError: true,
        fieldErrors: const {},
      ),
    );
  }

  void cancelSectionEdit() {
    emit(
      state.copyWith(
        data: _sectionEditSnapshot ?? state.data,
        isEditingSection: false,
        isComplete: true,
        clearError: true,
        fieldErrors: const {},
      ),
    );
    _sectionEditSnapshot = null;
  }

  void backToPreviousStep() {
    if (state.step > 0) {
      emit(state.copyWith(step: state.step - 1, clearError: true));
    }
  }

  Future<bool> continueOrSave() async {
    final errors = _validator.validate(state.data, section: state.section);
    if (errors.isNotEmpty) {
      emit(state.copyWith(fieldErrors: errors, clearError: true));
      return false;
    }

    if (state.isEditingSection) {
      return _saveSections([state.section]);
    }

    if (state.step < ProviderSetupSection.values.length - 1) {
      emit(
        state.copyWith(
          step: state.step + 1,
          fieldErrors: const {},
          clearError: true,
        ),
      );
      return true;
    }

    final allErrors = _validator.validate(state.data);
    if (allErrors.isNotEmpty) {
      emit(state.copyWith(fieldErrors: allErrors, clearError: true));
      return false;
    }
    return _saveSections(ProviderSetupSection.values);
  }

  Future<bool> _saveSections(Iterable<ProviderSetupSection> sections) async {
    emit(
      state.copyWith(isSaving: true, clearError: true, fieldErrors: const {}),
    );
    try {
      for (final section in sections) {
        await _repository.saveSection(section, state.data);
      }
      if (state.isEditingSection) _sectionEditSnapshot = state.data;
      emit(state.copyWith(isSaving: false, isComplete: true));
      return true;
    } catch (error) {
      emit(
        state.copyWith(
          isSaving: false,
          errorMessage: _messageFor(error),
          fieldErrors: _fieldErrorsFor(error),
        ),
      );
      return false;
    }
  }

  Map<String, String> _fieldErrorsFor(Object error) {
    if (error is! ApiException || error.fieldErrors == null) {
      return const {};
    }

    // Translate API/wire field names to the Provider form's local keys. Unknown
    // server keys remain covered by the section-level message instead of being
    // guessed or rendered as raw transport names.
    const supportedFields = {
      'fullName',
      'bio',
      'yearsOfExperience',
      'serviceCategoryId',
      'startingPriceEgp',
      'governorateIds',
      'weekdays',
      'periods',
    };
    final messages = <String, String>{};
    for (final entry in error.fieldErrors!.entries) {
      final field = _uiFieldFor(entry.key);
      if (field == null || !supportedFields.contains(field)) continue;
      final message = _arabicFieldMessage(entry.value);
      messages[field] = message;
    }
    return messages;
  }

  String? _uiFieldFor(String wireField) {
    if (wireField == 'startingPricePiastres') return 'startingPriceEgp';
    if (wireField == 'workingDays' ||
        wireField.startsWith('workingDays[')) {
      return wireField.contains('.periods') ? 'periods' : 'weekdays';
    }
    const supportedFields = {
      'fullName',
      'bio',
      'yearsOfExperience',
      'serviceCategoryId',
      'startingPriceEgp',
      'governorateIds',
      'weekdays',
      'periods',
    };
    return supportedFields.contains(wireField) ? wireField : null;
  }

  String _arabicFieldMessage(Object? value) {
    final values = value is List ? value : [value];
    final messages = values
        .map(_arabicValidationCode)
        .where((message) => message != null)
        .cast<String>()
        .toSet();
    return messages.isEmpty
        ? 'راجعي البيانات المدخلة.'
        : messages.join('، ');
  }

  String? _arabicValidationCode(Object? value) {
    if (value is! String || value.isEmpty) return null;
    if (_containsArabic(value)) return value;
    const messages = {
      'unknown_service_category': 'اختاري خدمة متاحة من القائمة.',
      'minimum_30000_piastres': 'الحد الأدنى لسعر الخدمة ٣٠٠ جنيه.',
      'one_to_27_required': 'اختاري محافظة واحدة على الأقل.',
      'invalid_governorate_id': 'اختاري محافظات صحيحة.',
      'duplicates_not_allowed': 'لا يمكن تكرار المحافظة.',
      'unknown_governorate': 'اختاري محافظات متاحة.',
      'one_to_seven_required': 'اختاري يوم عمل واحدًا على الأقل.',
      'invalid_working_day': 'راجعي يوم العمل المحدد.',
      'must_be_1_to_7': 'اختاري يوم عمل صحيحًا.',
      'duplicate_weekday': 'لا يمكن تكرار يوم العمل.',
      'at_least_one_required': 'أضيفي فترة عمل واحدة على الأقل.',
      'invalid_period': 'راجعي فترة العمل.',
      'invalid_time': 'أدخلي وقتًا صحيحًا.',
      'start_must_precede_end': 'تأكدي أن وقت البداية قبل وقت النهاية.',
      'overlap_not_allowed': 'فترات العمل لا يمكن أن تتداخل.',
      'periods_must_match_all_working_days':
        'يجب أن تتطابق الفترات في أيام العمل.',
      'required_or_unexpected_field': 'راجعي البيانات المطلوبة.',
      'invalid_object': 'راجعي بيانات الطلب.',
    };
    return messages[value];
  }

  bool _containsArabic(String value) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(value);

  String _messageFor(Object error) {
    if (error is ApiException) {
      if (error.isUnauthorized) {
        return 'انتهت الجلسة. سجّلي الدخول ثم أعيدي المحاولة.';
      }
      if (error.isForbidden) {
        return 'الحساب الحالي غير مسموح له بتعديل ملف مقدم الخدمة.';
      }
      if (error.isNetworkError || error.isTimeout) return error.message;
      return _arabicApiMessage(error);
    }
    return 'تعذر حفظ البيانات الآن. حاولي مرة أخرى.';
  }

  String _arabicApiMessage(ApiException error) {
    const messages = {
      'VALIDATION_ERROR': 'راجعي البيانات المدخلة ثم حاولي مرة أخرى.',
      'NOT_FOUND': 'بيانات مقدم الخدمة غير موجودة.',
      'SERVICE_UNAVAILABLE': 'الخدمة غير متاحة حاليًا. حاولي مرة أخرى لاحقًا.',
      'CONFLICT':
          'تعذر حفظ التعديل لأن البيانات تغيّرت. راجعيها ثم حاولي مرة أخرى.',
    };
    return messages[error.code] ??
        (error.isValidationError
            ? 'راجعي البيانات المدخلة ثم حاولي مرة أخرى.'
            : 'تعذر حفظ بيانات مقدم الخدمة الآن. حاولي مرة أخرى.');
  }
}
