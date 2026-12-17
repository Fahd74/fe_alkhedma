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

    // Keep only fields the Provider form can render. Unknown server keys remain
    // covered by the section-level error message rather than being guessed.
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
      if (!supportedFields.contains(entry.key)) continue;
      final value = entry.value;
      final message = value is String
          ? value
          : value is List
          ? value
                .whereType<String>()
                .where((item) => item.isNotEmpty)
                .join('، ')
          : null;
      if (message != null && message.isNotEmpty) {
        messages[entry.key] = message;
      }
    }
    return messages;
  }

  String _messageFor(Object error) {
    if (error is ApiException) {
      if (error.isUnauthorized) {
        return 'انتهت الجلسة. سجّلي الدخول ثم أعيدي المحاولة.';
      }
      if (error.isForbidden) {
        return 'الحساب الحالي غير مسموح له بتعديل ملف مقدم الخدمة.';
      }
      if (error.isNetworkError || error.isTimeout) return error.message;
      return error.message;
    }
    return 'تعذر حفظ البيانات الآن. حاولي مرة أخرى.';
  }
}
