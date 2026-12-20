import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/storage/encrypted_storage_service.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../media/application/media_image_service.dart';
import '../../media/data/media_repository.dart';
import '../../media/domain/media_models.dart';
import '../application/booking_request_cubit.dart';
import '../data/booking_draft_repository.dart';
import '../data/booking_request_repository.dart';
import '../domain/booking_request.dart';

import '../../../core/di/injection_container.dart';

typedef BookingImagePicker = Future<String?> Function();

class BookingRequestRouteArgs {
  const BookingRequestRouteArgs({
    required this.providerId,
    required this.providerServiceId,
    required this.providerName,
    required this.serviceName,
    required this.ownerUid,
    required this.repository,
    required this.draftPersistence,
    this.defaultAddress,
    this.pickImage,
    this.mediaImageService,
    this.mediaRepository,
    this.mediaCompressionPolicy,
    this.imageSource = ImageSource.gallery,
    this.onSubmitted,
  });

  final String providerId;
  final String providerServiceId;
  final String providerName;
  final String serviceName;
  final String ownerUid;
  final BookingRequestRepository repository;
  final BookingDraftPersistence draftPersistence;
  final BookingAddress? defaultAddress;
  final BookingImagePicker? pickImage;
  final MediaImageService? mediaImageService;
  final MediaRepository? mediaRepository;
  final MediaCompressionPolicy? mediaCompressionPolicy;
  final ImageSource imageSource;
  final ValueChanged<BookingCreationResult>? onSubmitted;
}

class BookingRequestScreen extends StatefulWidget {
  const BookingRequestScreen({
    required this.providerId,
    required this.providerServiceId,
    required this.providerName,
    required this.serviceName,
    required this.ownerUid,
    required this.repository,
    required this.draftPersistence,
    this.defaultAddress,
    this.pickImage,
    this.mediaImageService,
    this.mediaRepository,
    this.mediaCompressionPolicy,
    this.imageSource = ImageSource.gallery,
    this.onSubmitted,
    super.key,
  });

  final String providerId;
  final String providerServiceId;
  final String providerName;
  final String serviceName;
  final String ownerUid;
  final BookingRequestRepository repository;
  final BookingDraftPersistence draftPersistence;
  final BookingAddress? defaultAddress;
  final BookingImagePicker? pickImage;
  final MediaImageService? mediaImageService;
  final MediaRepository? mediaRepository;
  final MediaCompressionPolicy? mediaCompressionPolicy;
  final ImageSource imageSource;
  final ValueChanged<BookingCreationResult>? onSubmitted;

  @override
  State<BookingRequestScreen> createState() => _BookingRequestScreenState();
}

class _BookingRequestScreenState extends State<BookingRequestScreen> {
  late final BookingRequestCubit _cubit;
  late final TextEditingController _descriptionController;
  late final TextEditingController _offerController;
  late final TextEditingController _noteController;
  late final TextEditingController _governorateController;
  late final TextEditingController _cityController;
  late final TextEditingController _streetController;
  late final TextEditingController _buildingController;
  late final TextEditingController _floorController;
  late final TextEditingController _landmarkController;
  DateTime? _appointment;
  bool _useCustomAddress = false;
  String? _mediaError;
  MediaImageSelection? _draftImage;
  bool _draftImagePersisted = false;
  bool _isPreparingMedia = false;

  bool get _canPickImage =>
      widget.pickImage != null ||
      (_resolvedMediaImageService != null &&
          _resolvedMediaRepository != null &&
          _resolvedMediaCompressionPolicy != null);

  MediaImageService? get _resolvedMediaImageService =>
      widget.mediaImageService ??
      (sl.isRegistered<MediaImageService>() ? sl<MediaImageService>() : null);

  MediaRepository? get _resolvedMediaRepository =>
      widget.mediaRepository ??
      (sl.isRegistered<MediaRepository>() ? sl<MediaRepository>() : null);

  MediaCompressionPolicy? get _resolvedMediaCompressionPolicy =>
      widget.mediaCompressionPolicy ??
      (sl.isRegistered<MediaCompressionPolicy>()
          ? sl<MediaCompressionPolicy>()
          : null);

  EncryptedStorageService? get _draftMediaStorage =>
      sl.isRegistered<EncryptedStorageService>()
      ? sl<EncryptedStorageService>()
      : null;

  @override
  void initState() {
    super.initState();
    _descriptionController = TextEditingController();
    _offerController = TextEditingController();
    _noteController = TextEditingController();
    _governorateController = TextEditingController(
      text: widget.defaultAddress?.governorateId ?? '',
    );
    _cityController = TextEditingController();
    _streetController = TextEditingController();
    _buildingController = TextEditingController();
    _floorController = TextEditingController();
    _landmarkController = TextEditingController();
    _cubit = BookingRequestCubit(
      initialDraft: BookingRequestDraft(
        providerId: widget.providerId,
        providerServiceId: widget.providerServiceId,
        serviceAddress: widget.defaultAddress,
      ),
      repository: widget.repository,
      draftPersistence: widget.draftPersistence,
      ownerUid: widget.ownerUid,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _restoreDraft());
  }

  Future<void> _restoreDraft() async {
    final stored = await _cubit.restoreDraft();
    if (!mounted || stored == null) return;
    final draft = stored.draft;
    _descriptionController.text = draft.problemDescription;
    _offerController.text = draft.initialOfferEgp;
    _noteController.text = draft.initialOfferNote;
    _appointment = draft.requestedAppointmentAt;
    final address = draft.serviceAddress;
    if (address != null) {
      _governorateController.text = address.governorateId;
      _cityController.text = address.cityArea;
      _streetController.text = address.street;
      _buildingController.text = address.buildingNumber;
      _floorController.text = address.floorApartment;
      _landmarkController.text = address.landmark;
      _useCustomAddress = widget.defaultAddress == null;
    }
    final mediaType = draft.draftMediaContentType;
    final sourceName = draft.draftMediaSourceName;
    final storage = _draftMediaStorage;
    if (mediaType != null && sourceName != null && storage != null) {
      final matchingTypes = MediaContentType.values
          .where((type) => type.value == mediaType)
          .toList();
      final contentType = matchingTypes.isEmpty ? null : matchingTypes.first;
      if (contentType != null) {
        try {
          final bytes = await storage.readDraftMedia(
            ownerUid: widget.ownerUid,
            mediaId: stored.draftId,
          );
          if (bytes != null) {
            _draftImage = MediaImageSelection(
              bytes: bytes,
              contentType: contentType,
              sourceName: sourceName,
            );
            _draftImagePersisted = true;
          } else {
            _mediaError =
                'تعذر استعادة صورة المسودة. أعد اختيارها قبل الإرسال.';
          }
        } catch (_) {
          _mediaError = 'تعذر استعادة صورة المسودة. أعد اختيارها قبل الإرسال.';
        }
      }
    }
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _cubit.close();
    _descriptionController.dispose();
    _offerController.dispose();
    _noteController.dispose();
    _governorateController.dispose();
    _cityController.dispose();
    _streetController.dispose();
    _buildingController.dispose();
    _floorController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  void _updateDraft(BookingRequestDraft draft) => _cubit.updateDraft(draft);

  void _updateCustomAddress() {
    final current =
        _cubit.state.draft.serviceAddress ??
        const BookingAddress(
          governorateId: '',
          cityArea: '',
          street: '',
          buildingNumber: '',
        );
    _updateDraft(
      _cubit.state.draft.copyWith(
        serviceAddress: current.copyWith(
          governorateId: _governorateController.text,
          cityArea: _cityController.text,
          street: _streetController.text,
          buildingNumber: _buildingController.text,
          floorApartment: _floorController.text,
          landmark: _landmarkController.text,
        ),
      ),
    );
  }

  Future<void> _selectAppointment() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: _appointment ?? DateTime.now().add(const Duration(days: 1)),
      locale: const Locale('ar'),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: _appointment == null
          ? const TimeOfDay(hour: 10, minute: 0)
          : TimeOfDay.fromDateTime(_appointment!),
    );
    if (time == null) return;
    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() => _appointment = selected);
    _updateDraft(_cubit.state.draft.copyWith(requestedAppointmentAt: selected));
  }

  Future<void> _pickImage() async {
    final picker = widget.pickImage;
    if (!_canPickImage ||
        _isPreparingMedia ||
        _draftImage != null ||
        _cubit.state.draft.mediaAssetIds.isNotEmpty) {
      return;
    }
    try {
      if (picker != null) {
        final mediaId = await picker();
        if (!mounted || mediaId == null || mediaId.trim().isEmpty) return;
        _updateDraft(
          _cubit.state.draft.copyWith(mediaAssetIds: [mediaId.trim()]),
        );
        return;
      }

      final selection = await _resolvedMediaImageService!.pickAndCompress(
        source: widget.imageSource,
        policy: _resolvedMediaCompressionPolicy!,
      );
      if (!mounted || selection == null) return;
      _draftImage = selection;
      _draftImagePersisted = false;
      _updateDraft(
        _cubit.state.draft.copyWith(
          draftMediaContentType: selection.contentType.value,
          draftMediaSourceName: selection.sourceName,
        ),
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _mediaError = error.message);
    } on Object {
      if (mounted) setState(() => _mediaError = 'تعذر تجهيز الصورة.');
    } finally {
      if (mounted) setState(() {});
    }
  }

  Future<bool> _persistDraftImage() async {
    final selection = _draftImage;
    final storage = _draftMediaStorage;
    if (selection == null || storage == null || _draftImagePersisted) {
      return true;
    }
    try {
      await storage.saveDraftMedia(
        ownerUid: widget.ownerUid,
        draftId: _cubit.draftId,
        mediaId: _cubit.draftId,
        bytes: selection.bytes,
        mimeType: selection.contentType.value,
        createdAt: DateTime.now(),
      );
      _draftImagePersisted = true;
      return true;
    } catch (_) {
      if (mounted) {
        setState(() => _mediaError = 'تعذر حفظ الصورة في المسودة المشفرة.');
      }
      return false;
    }
  }

  Future<void> _saveDraft() async {
    if (_draftImage != null && _draftMediaStorage == null) {
      setState(
        () => _mediaError = 'التخزين المحلي المشفر غير متاح لحفظ صورة المسودة.',
      );
      return;
    }
    if (!await _cubit.saveDraft()) return;
    await _persistDraftImage();
  }

  Future<void> _submit() async {
    if (_isPreparingMedia) return;
    final selection = _draftImage;
    final draft = _cubit.state.draft;
    if (selection == null &&
        draft.draftMediaContentType != null &&
        draft.mediaAssetIds.isEmpty) {
      setState(
        () => _mediaError =
            'تعذر استعادة صورة المسودة. أعد اختيارها قبل الإرسال.',
      );
      return;
    }
    if (selection == null) {
      await _cubit.submit();
      return;
    }
    if (draft.mediaAssetIds.isNotEmpty) {
      if (_draftMediaStorage != null && !await _cubit.saveDraft()) return;
      await _cubit.submit();
      return;
    }

    final storage = _draftMediaStorage;
    if (storage == null) {
      setState(
        () => _mediaError = 'التخزين المحلي المشفر غير متاح لحفظ صورة المسودة.',
      );
      return;
    }

    final repository = _resolvedMediaRepository;
    if (repository == null) {
      setState(() => _mediaError = 'خدمة رفع الصور غير متاحة حاليًا.');
      return;
    }

    setState(() {
      _isPreparingMedia = true;
      _mediaError = null;
    });
    try {
      if (!await _cubit.saveDraft() || !await _persistDraftImage()) return;

      final asset = await repository.uploadSelection(
        selection: selection,
        purpose: MediaPurpose.bookingRequest,
      );
      _cubit.updateDraft(
        _cubit.state.draft.copyWith(mediaAssetIds: [asset.mediaAssetId]),
      );
      if (!await _cubit.saveDraft()) return;
      await _cubit.submit();
    } on ApiException catch (error) {
      if (mounted) setState(() => _mediaError = error.message);
    } on Object {
      if (mounted) setState(() => _mediaError = 'تعذر تجهيز الصورة.');
    } finally {
      if (mounted) setState(() => _isPreparingMedia = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: BlocConsumer<BookingRequestCubit, BookingRequestState>(
        listener: (context, state) {
          final result = state.result;
          if (result == null) return;
          final onSubmitted = widget.onSubmitted;
          if (onSubmitted != null) {
            onSubmitted(result);
          } else if (GoRouter.maybeOf(context) case final router?) {
            // Land on the حجوزاتي tab inside the customer shell so the
            // الرئيسية tab stays reachable instead of replacing the
            // whole stack with a lone list screen.
            router.go('/?tab=bookings');
          } else if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop(result);
          }
        },
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: const Text('طلب خدمة')),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text(
                widget.providerName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(widget.serviceName),
              const SizedBox(height: AppSpacing.lg),
              if (state.errorMessage != null) _ErrorBanner(state.errorMessage!),
              if (_mediaError != null) _ErrorBanner(_mediaError!),
              AppTextField(
                label: 'وصف المشكلة',
                controller: _descriptionController,
                minLines: 4,
                maxLines: 6,
                errorText: state.validationErrors['problemDescription'],
                onChanged: (value) => _updateDraft(
                  state.draft.copyWith(problemDescription: value),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: 'العرض المبدئي بالجنيه',
                controller: _offerController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                errorText: state.validationErrors['initialOffer'],
                onChanged: (value) =>
                    _updateDraft(state.draft.copyWith(initialOfferEgp: value)),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: 'ملاحظة العرض (اختياري)',
                controller: _noteController,
                minLines: 2,
                maxLines: 4,
                errorText: state.validationErrors['initialOfferNote'],
                onChanged: (value) =>
                    _updateDraft(state.draft.copyWith(initialOfferNote: value)),
              ),
              const SizedBox(height: AppSpacing.lg),
              _AppointmentButton(
                appointment: _appointment,
                errorText: state.validationErrors['requestedAppointmentAt'],
                onPressed: state.isBusy ? null : _selectAppointment,
              ),
              const SizedBox(height: AppSpacing.lg),
              _AddressSummary(address: widget.defaultAddress),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _useCustomAddress,
                onChanged: state.isBusy
                    ? null
                    : (value) {
                        setState(() => _useCustomAddress = value ?? false);
                        if (_useCustomAddress) {
                          _updateDraft(
                            state.draft.copyWith(
                              serviceAddress: const BookingAddress(
                                governorateId: '',
                                cityArea: '',
                                street: '',
                                buildingNumber: '',
                              ),
                            ),
                          );
                        } else {
                          _updateDraft(
                            widget.defaultAddress == null
                                ? state.draft.copyWith(
                                    clearServiceAddress: true,
                                  )
                                : state.draft.copyWith(
                                    serviceAddress: widget.defaultAddress,
                                  ),
                          );
                        }
                      },
                title: const Text('استخدام عنوان مختلف لهذا الطلب'),
              ),
              if (_useCustomAddress) ...[
                AppTextField(
                  label: 'المحافظة أو معرّف المحافظة',
                  controller: _governorateController,
                  errorText:
                      state.validationErrors['serviceAddress.governorateId'],
                  onChanged: (_) => _updateCustomAddress(),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'المنطقة',
                  controller: _cityController,
                  errorText: state.validationErrors['serviceAddress.cityArea'],
                  onChanged: (_) => _updateCustomAddress(),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'الشارع',
                  controller: _streetController,
                  errorText: state.validationErrors['serviceAddress.street'],
                  onChanged: (_) => _updateCustomAddress(),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'رقم المبنى',
                  controller: _buildingController,
                  errorText:
                      state.validationErrors['serviceAddress.buildingNumber'],
                  onChanged: (_) => _updateCustomAddress(),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'الطابق/الشقة (اختياري)',
                  controller: _floorController,
                  errorText:
                      state.validationErrors['serviceAddress.floorApartment'],
                  onChanged: (_) => _updateCustomAddress(),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'علامة مميزة (اختياري)',
                  controller: _landmarkController,
                  errorText: state.validationErrors['serviceAddress.landmark'],
                  onChanged: (_) => _updateCustomAddress(),
                ),
              ],
              if (_canPickImage) ...[
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton.icon(
                  onPressed: state.isBusy ? null : _pickImage,
                  icon: const Icon(Icons.image_outlined),
                  label: Text(
                    state.draft.mediaAssetIds.isEmpty && _draftImage == null
                        ? 'إضافة صورة واحدة اختيارية'
                        : 'تمت إضافة صورة واحدة',
                  ),
                ),
              ],
              if (!_canPickImage)
                const _InlineError('اختيار الصور سيتاح بعد ربط خدمة الوسائط.'),
              if (state.validationErrors['mediaAssetIds'] != null)
                _InlineError(state.validationErrors['mediaAssetIds']!),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'حفظ كمسودة',
                variant: AppButtonVariant.secondary,
                isLoading: state.isSavingDraft,
                onPressed: state.isBusy || _isPreparingMedia
                    ? null
                    : _saveDraft,
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'إرسال طلب الحجز',
                isLoading: state.isSubmitting || _isPreparingMedia,
                onPressed: state.isBusy || _isPreparingMedia ? null : _submit,
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'الحفظ كمسودة لا يرسل طلب حجز. الإرسال يحتاج اتصالًا بالخادم.',
                textAlign: TextAlign.right,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppointmentButton extends StatelessWidget {
  const _AppointmentButton({this.appointment, this.errorText, this.onPressed});

  final DateTime? appointment;
  final String? errorText;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.calendar_month_outlined),
        label: Text(
          appointment == null
              ? 'اختيار الموعد المطلوب'
              : 'الموعد: ${appointment!.day}/${appointment!.month}/${appointment!.year} ${appointment!.hour.toString().padLeft(2, '0')}:${appointment!.minute.toString().padLeft(2, '0')}',
        ),
      ),
      if (errorText != null) _InlineError(errorText!),
    ],
  );
}

class _AddressSummary extends StatelessWidget {
  const _AddressSummary({required this.address});

  final BookingAddress? address;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Text(
        address == null
            ? 'سيستخدم الخادم عنوانك الافتراضي عند الإرسال.'
            : 'العنوان الافتراضي: ${address!.cityArea}، ${address!.street}، مبنى ${address!.buildingNumber}',
        textAlign: TextAlign.right,
      ),
    ),
  );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.errorContainer,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Text(message, textAlign: TextAlign.right),
    ),
  );
}

class _InlineError extends StatelessWidget {
  const _InlineError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Text(
      message,
      textAlign: TextAlign.right,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
