import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/reference_catalogue.dart';
import '../../../core/network/api_exceptions.dart';
import '../../media/application/media_image_service.dart';
import '../data/provider_profile_picture_repository.dart';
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
    this.isPickingPicture = false,
    this.pictureSelection,
    this.pictureBytes,
    this.pictureUrl,
    this.step = 0,
    this.errorMessage,
    this.fieldErrors = const {},
  });

  final ProviderSetupData data;
  final bool isLoading;
  final bool isSaving;
  final bool isComplete;
  final bool isEditingSection;
  final bool isPickingPicture;
  final MediaImageSelection? pictureSelection;
  final Uint8List? pictureBytes;
  final Uri? pictureUrl;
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
    bool? isPickingPicture,
    MediaImageSelection? pictureSelection,
    bool clearPictureSelection = false,
    Uint8List? pictureBytes,
    bool clearPictureBytes = false,
    Uri? pictureUrl,
    bool clearPictureUrl = false,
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
    isPickingPicture: isPickingPicture ?? this.isPickingPicture,
    pictureSelection: clearPictureSelection
        ? null
        : pictureSelection ?? this.pictureSelection,
    pictureBytes: clearPictureBytes ? null : pictureBytes ?? this.pictureBytes,
    pictureUrl: clearPictureUrl ? null : pictureUrl ?? this.pictureUrl,
    step: step ?? this.step,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    fieldErrors: fieldErrors ?? this.fieldErrors,
  );
}

class ProviderSetupCubit extends Cubit<ProviderSetupState> {
  ProviderSetupCubit({
    required ProviderSetupRepository repository,
    required ReferenceCatalogue catalogue,
    ProviderProfilePictureRepository? profilePictures,
  }) : _repository = repository,
       _profilePictures = profilePictures,
       _validator = ProviderSetupValidator(catalogue),
       super(const ProviderSetupState());

  final ProviderSetupRepository _repository;
  final ProviderProfilePictureRepository? _profilePictures;
  final ProviderSetupValidator _validator;
  ProviderSetupData? _sectionEditSnapshot;
  String? _pendingPictureAssetId;
  bool _refreshOnCancel = false;
  final _confirmedSections = <ProviderSetupSection, ProviderSetupData>{};

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final data = await _repository.load();
      if (isClosed) return;
      final pictureChanged =
          data.profilePictureMediaAssetId !=
          state.data.profilePictureMediaAssetId;
      emit(
        state.copyWith(
          data: data,
          isLoading: false,
          isComplete: _validator.validate(data).isEmpty,
          clearPictureBytes: pictureChanged,
          clearPictureUrl: pictureChanged,
        ),
      );
      await _loadPictureUrl(data.profilePictureMediaAssetId);
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(isLoading: false, errorMessage: _messageFor(error)),
        );
      }
    }
  }

  Future<void> _loadPictureUrl(String? id) async {
    final pictures = _profilePictures;
    if (id == null || id.isEmpty || pictures == null) return;
    try {
      final url = await pictures.downloadUrl(id);
      if (!isClosed && state.data.profilePictureMediaAssetId == id) {
        emit(state.copyWith(pictureUrl: url));
      }
    } catch (_) {
      // The profile remains usable if its thumbnail cannot be loaded.
    }
  }

  Future<void> pickPicture() async {
    final pictures = _profilePictures;
    if (pictures == null || state.isPickingPicture || state.isSaving) return;
    emit(state.copyWith(isPickingPicture: true, clearError: true));
    try {
      final selection = await pictures.pick();
      if (isClosed) return;
      if (selection != null) {
        _pendingPictureAssetId = null;
        emit(state.copyWith(pictureSelection: selection));
      }
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(errorMessage: _messageFor(error)));
      }
    } finally {
      if (!isClosed) emit(state.copyWith(isPickingPicture: false));
    }
  }

  void clearPictureSelection() {
    if (state.isSaving || state.isPickingPicture) return;
    _pendingPictureAssetId = null;
    emit(state.copyWith(clearPictureSelection: true, clearError: true));
  }

  void update(ProviderSetupData data) =>
      emit(state.copyWith(data: data, clearError: true, fieldErrors: const {}));

  void editSection(ProviderSetupSection section) {
    _confirmedSections.clear();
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

  Future<void> cancelSectionEdit() async {
    if (state.isSaving || state.isPickingPicture) return;
    final refresh = _refreshOnCancel;
    _refreshOnCancel = false;
    _confirmedSections.clear();
    if (state.section == ProviderSetupSection.profile) {
      _pendingPictureAssetId = null;
    }
    emit(
      state.copyWith(
        data: _sectionEditSnapshot ?? state.data,
        isEditingSection: false,
        isComplete: !refresh,
        clearError: true,
        fieldErrors: const {},
        clearPictureSelection: state.section == ProviderSetupSection.profile,
      ),
    );
    _sectionEditSnapshot = null;
    if (refresh) await load();
  }

  void backToPreviousStep() {
    if (state.step > 0) {
      emit(state.copyWith(step: state.step - 1, clearError: true));
    }
  }

  Future<bool> continueOrSave() async {
    if (state.isPickingPicture || state.isSaving) return false;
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
    if (state.isEditingSection) _refreshOnCancel = true;
    emit(
      state.copyWith(isSaving: true, clearError: true, fieldErrors: const {}),
    );
    String? attachedPictureId;
    MediaImageSelection? attachedSelection;
    try {
      for (final section in sections) {
        final confirmed = _confirmedSections[section];
        if (confirmed == null ||
            !_sameSection(section, confirmed, state.data)) {
          final submitted = state.data;
          await _repository.saveSection(section, submitted);
          if (isClosed) return false;
          _confirmedSections[section] = submitted;
        }
        final selection = state.pictureSelection;
        final pictures = _profilePictures;
        if (section == ProviderSetupSection.profile &&
            selection != null &&
            pictures != null) {
          final id = _pendingPictureAssetId ?? await pictures.upload(selection);
          if (isClosed) return false;
          _pendingPictureAssetId = id;
          await pictures.attach(id);
          if (isClosed) return false;
          attachedPictureId = id;
          attachedSelection = selection;
          _pendingPictureAssetId = null;
          emit(
            state.copyWith(
              data: state.data.copyWith(profilePictureMediaAssetId: id),
              pictureBytes: selection.bytes,
              clearPictureSelection: true,
              clearPictureUrl: true,
            ),
          );
        }
      }
      final saved = await _repository.load();
      if (isClosed) return false;
      final complete = _validator.validate(saved).isEmpty;
      final changed = _confirmedSections.entries
          .where((entry) => !_sameSection(entry.key, entry.value, saved))
          .map((entry) => entry.key)
          .toList();
      for (final section in changed) {
        _confirmedSections.remove(section);
      }
      final pictureMismatch =
          attachedPictureId != null &&
          saved.profilePictureMediaAssetId != attachedPictureId;
      if (!complete || changed.isNotEmpty || pictureMismatch) {
        final firstIncomplete = pictureMismatch
            ? ProviderSetupSection.profile
            : !complete
            ? ProviderSetupSection.values.firstWhere(
                (section) =>
                    _validator.validate(saved, section: section).isNotEmpty,
              )
            : changed.first;
        if (pictureMismatch) _pendingPictureAssetId = attachedPictureId;
        emit(
          state.copyWith(
            isSaving: false,
            isComplete: false,
            isEditingSection:
                state.isEditingSection && state.section == firstIncomplete,
            step: firstIncomplete.index,
            pictureSelection: pictureMismatch ? attachedSelection : null,
            clearPictureBytes: pictureMismatch,
            clearPictureUrl: pictureMismatch,
            errorMessage: 'راجعي بيانات الإعداد المتبقية قبل الإكمال.',
          ),
        );
        return false;
      }
      _sectionEditSnapshot = null;
      _refreshOnCancel = false;
      _confirmedSections.clear();
      emit(
        state.copyWith(
          data: saved,
          isSaving: false,
          isComplete: true,
          isEditingSection: false,
        ),
      );
      return true;
    } catch (error) {
      if (isClosed) return false;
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

  bool _sameSection(
    ProviderSetupSection section,
    ProviderSetupData before,
    ProviderSetupData after,
  ) => switch (section) {
    ProviderSetupSection.profile =>
      before.fullName.trim() == after.fullName.trim() &&
          before.bio.trim() == after.bio.trim() &&
          (before.yearsOfExperience.trim().isEmpty
                  ? null
                  : before.yearsValue) ==
              (after.yearsOfExperience.trim().isEmpty
                  ? null
                  : after.yearsValue),
    ProviderSetupSection.service =>
      before.serviceCategoryId == after.serviceCategoryId &&
          before.startingPricePiastres == after.startingPricePiastres,
    ProviderSetupSection.coverage =>
      before.governorateIds.length == after.governorateIds.length &&
          before.governorateIds.containsAll(after.governorateIds),
    ProviderSetupSection.schedule =>
      before.weekdays.length == after.weekdays.length &&
          before.weekdays.containsAll(after.weekdays) &&
          before.periods.length == after.periods.length &&
          before.periods
              .map((period) => '${period.startTime}/${period.endTime}')
              .toSet()
              .containsAll(
                after.periods.map(
                  (period) => '${period.startTime}/${period.endTime}',
                ),
              ),
  };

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
    if (wireField == 'workingDays' || wireField.startsWith('workingDays[')) {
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
    return messages.isEmpty ? 'راجعي البيانات المدخلة.' : messages.join('، ');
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
      if (error.code?.startsWith('MEDIA_') ?? false) return error.message;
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
