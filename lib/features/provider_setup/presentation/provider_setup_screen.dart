import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/reference_catalogue.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/network/api_client.dart';
import '../../../core/tokens/app_colors.dart';
import '../../../core/tokens/app_dimensions.dart';
import '../../../core/tokens/app_radius.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../media/application/media_image_service.dart';
import '../../media/data/media_repository.dart';
import '../application/provider_setup_cubit.dart';
import '../data/provider_profile_picture_repository.dart';
import '../data/provider_setup_repository.dart';
import '../domain/provider_setup_data.dart';
import '../domain/provider_setup_validator.dart';

class ProviderSetupRoute extends StatefulWidget {
  const ProviderSetupRoute({super.key});

  @override
  State<ProviderSetupRoute> createState() => _ProviderSetupRouteState();
}

class _ProviderSetupRouteState extends State<ProviderSetupRoute> {
  late final Future<ReferenceCatalogue> _catalogue = ReferenceCatalogue.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ReferenceCatalogue>(
      future: _catalogue,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('إعداد ملف مقدم الخدمة')),
            body: const AppErrorState(
              message: 'تعذر تحميل قائمة الخدمات والمحافظات.',
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(body: AppLoadingState());
        }
        final catalogue = snapshot.data!;
        final config = sl<AppConfig>();
        if (config.apiBaseUrl.trim().isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('إعداد ملف مقدم الخدمة')),
            body: const AppErrorState(
              message:
                  'عنوان الخادم غير مضبوط. حددي API_BASE_URL لتفعيل الحفظ.',
            ),
          );
        }
        final client = sl<ApiClient>();
        final remote = ApiProviderSetupDataSource(client);
        final repository = ApiProviderSetupRepository(
          remote: remote,
          catalogue: catalogue,
        );
        return ProviderSetupScreen(
          catalogue: catalogue,
          repository: repository,
          profilePictures: ApiProviderProfilePictureRepository(
            accounts: remote,
            images: sl<MediaImageService>(),
            media: sl<MediaRepository>(),
            policy: sl<MediaCompressionPolicy>(),
          ),
        );
      },
    );
  }
}

class ProviderSetupScreen extends StatefulWidget {
  const ProviderSetupScreen({
    required this.catalogue,
    required this.repository,
    this.profilePictures,
    super.key,
  });

  final ReferenceCatalogue catalogue;
  final ProviderSetupRepository repository;
  final ProviderProfilePictureRepository? profilePictures;

  @override
  State<ProviderSetupScreen> createState() => _ProviderSetupScreenState();
}

class _ProviderSetupScreenState extends State<ProviderSetupScreen> {
  late final ProviderSetupCubit _cubit;
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _yearsController = TextEditingController();
  final _bioController = TextEditingController();
  final _priceController = TextEditingController();
  bool _synced = false;

  static const _weekdayLabels = <int, String>{
    6: 'السبت',
    7: 'الأحد',
    1: 'الاثنين',
    2: 'الثلاثاء',
    3: 'الأربعاء',
    4: 'الخميس',
    5: 'الجمعة',
  };

  @override
  void initState() {
    super.initState();
    _cubit = ProviderSetupCubit(
      repository: widget.repository,
      catalogue: widget.catalogue,
      profilePictures: widget.profilePictures,
    )..load();
  }

  @override
  void dispose() {
    _cubit.close();
    _nameController.dispose();
    _emailController.dispose();
    _yearsController.dispose();
    _bioController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _syncControllers(ProviderSetupData data, {bool force = false}) {
    if (_synced && !force) return;
    _nameController.text = data.fullName;
    _emailController.text = data.email;
    _yearsController.text = data.yearsOfExperience;
    _bioController.text = data.bio;
    _priceController.text = data.startingPriceEgp;
    _synced = true;
  }

  void _update(ProviderSetupData data) => _cubit.update(data);

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: BlocConsumer<ProviderSetupCubit, ProviderSetupState>(
        listener: (context, state) {
          if (!state.isLoading && !_synced) _syncControllers(state.data);
        },
        builder: (context, state) {
          if (state.isLoading) {
            return const Scaffold(body: AppLoadingState());
          }
          if (state.errorMessage != null && !_synced) {
            return Scaffold(
              appBar: AppBar(title: const Text('إعداد ملف مقدم الخدمة')),
              body: AppErrorState(
                message: state.errorMessage!,
                onRetry: _cubit.load,
              ),
            );
          }
          if (state.isComplete) return _buildComplete(state);
          return _buildStep(state);
        },
      ),
    );
  }

  Widget _buildStep(ProviderSetupState state) {
    final titles = [
      'المعلومات الأساسية',
      'الخدمات والأسعار',
      'مناطق العمل',
      'أيام وساعات العمل',
    ];
    final isLastStep = state.step == ProviderSetupSection.values.length - 1;
    final buttonLabel = state.isEditingSection
        ? 'حفظ التعديلات'
        : isLastStep
        ? 'حفظ ومتابعة'
        : 'التالي';

    return Scaffold(
      appBar: AppBar(
        leading: state.isEditingSection
            ? IconButton(
                tooltip: 'إلغاء التعديل',
                onPressed: state.isSaving || state.isPickingPicture
                    ? null
                    : _confirmCancelSectionEdit,
                icon: const Icon(Icons.close),
              )
            : state.step == 0
            ? IconButton(
                tooltip: 'العودة',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back),
              )
            : IconButton(
                tooltip: 'الخطوة السابقة',
                onPressed: state.isSaving ? null : _cubit.backToPreviousStep,
                icon: const Icon(Icons.arrow_back),
              ),
        title: const Text('إعداد ملف مقدم الخدمة'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: Column(
                children: [
                  Text(
                    'الخطوة ${state.step + 1} من ٤',
                    style: AppTypography.captionRegular.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    child: LinearProgressIndicator(
                      value: (state.step + 1) / 4,
                      minHeight: 4,
                      color: AppColors.brandPrimary,
                      backgroundColor: AppColors.borderDefault,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                children: [
                  Text(
                    titles[state.step],
                    textAlign: TextAlign.right,
                    style: AppTypography.titleLarge.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (state.errorMessage != null)
                    _errorBanner(state.errorMessage!),
                  _stepContent(state),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: AppButton(
                label: buttonLabel,
                isLoading: state.isSaving,
                onPressed: state.isSaving || state.isPickingPicture
                    ? null
                    : _cubit.continueOrSave,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepContent(ProviderSetupState state) => switch (state.section) {
    ProviderSetupSection.profile => _profileStep(state),
    ProviderSetupSection.service => _serviceStep(state),
    ProviderSetupSection.coverage => _coverageStep(state),
    ProviderSetupSection.schedule => _scheduleStep(state),
  };

  Future<void> _confirmCancelSectionEdit() async {
    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء التعديلات؟'),
        content: const Text('لن تُحفظ التغييرات التي أجريتها في هذا القسم.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('متابعة التعديل'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('إلغاء التعديلات'),
          ),
        ],
      ),
    );
    if (shouldDiscard == true && mounted) {
      await _cubit.cancelSectionEdit();
      if (mounted) _syncControllers(_cubit.state.data, force: true);
    }
  }

  Widget _profileStep(ProviderSetupState state) {
    final editing = state.isEditingSection;
    return Column(
      children: [
        _profilePicture(state),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'صورة الملف الشخصي اختيارية',
          style: AppTypography.captionRegular.copyWith(
            color: AppColors.brandPrimary,
          ),
        ),
        if (widget.profilePictures != null) ...[
          TextButton.icon(
            onPressed: state.isSaving || state.isPickingPicture
                ? null
                : _cubit.pickPicture,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(
              state.data.profilePictureMediaAssetId == null &&
                      state.pictureSelection == null
                  ? 'اختيار صورة'
                  : 'تغيير الصورة',
            ),
          ),
          if (state.pictureSelection != null)
            TextButton(
              onPressed: state.isSaving ? null : _cubit.clearPictureSelection,
              child: const Text('إلغاء الصورة المختارة'),
            ),
        ],
        const SizedBox(height: AppSpacing.xl),
        AppTextField(
          label: 'الاسم الكامل',
          controller: _nameController,
          errorText: state.fieldErrors['fullName'],
          onChanged: (value) => _update(state.data.copyWith(fullName: value)),
        ),
        if (editing) ...[
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'البريد الإلكتروني',
            controller: _emailController,
            enabled: false,
            readOnly: true,
            hint: 'البريد الإلكتروني ثابت ولا يمكن تغييره',
            semanticLabel: 'البريد الإلكتروني، للعرض فقط',
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'سنوات الخبرة (تُصرّح بها ذاتيًا)',
          controller: _yearsController,
          keyboardType: TextInputType.number,
          errorText: state.fieldErrors['yearsOfExperience'],
          onChanged: (value) =>
              _update(state.data.copyWith(yearsOfExperience: value)),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'نبذة عنك وعن خدماتك (اختياري)',
          controller: _bioController,
          minLines: 3,
          maxLines: 5,
          errorText: state.fieldErrors['bio'],
          onChanged: (value) => _update(state.data.copyWith(bio: value)),
        ),
      ],
    );
  }

  Widget _profilePicture(ProviderSetupState state) {
    final bytes = state.pictureSelection?.bytes ?? state.pictureBytes;
    final url = state.pictureUrl;
    final fallback = Stack(
      children: [
        SvgPicture.asset('assets/icons/provider_avatar_bg.svg'),
        Positioned(
          left: 22,
          top: 22,
          child: SvgPicture.asset('assets/icons/provider_avatar.svg'),
        ),
      ],
    );
    return Semantics(
      image: true,
      label: 'صورة الملف الشخصي لمقدم الخدمة',
      child: SizedBox(
        width: 100,
        height: 100,
        child: ClipOval(
          child: bytes != null
              ? Image.memory(bytes, fit: BoxFit.cover)
              : url != null
              ? Image.network(
                  url.toString(),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                )
              : fallback,
        ),
      ),
    );
  }

  Widget _serviceStep(ProviderSetupState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'اختاري فئة الخدمة التي تقدمينها',
          style: AppTypography.captionRegular.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: widget.catalogue.serviceCategories.map((item) {
            final selected = state.data.serviceCategoryId == item.id;
            return _selectionChip(
              label: item.localizedName,
              selected: selected,
              onSelected: (_) =>
                  _update(state.data.copyWith(serviceCategoryId: item.id)),
              semanticLabel: 'خدمة ${item.localizedName}',
            );
          }).toList(),
        ),
        if (state.fieldErrors['serviceCategoryId'] case final error?) ...[
          const SizedBox(height: AppSpacing.xs),
          _fieldError(error),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text(
          'الحد الأدنى لسعر الخدمة (جنيه)',
          textAlign: TextAlign.right,
          style: AppTypography.headingSection.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'السعر بالجنيه المصري',
          controller: _priceController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          hint: '٣٠٠ أو أكثر',
          errorText: state.fieldErrors['startingPriceEgp'],
          onChanged: (value) =>
              _update(state.data.copyWith(startingPriceEgp: value)),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'لا يقل السعر عن ٣٠٠ جنيه وفقًا لشروط الخدمة.',
          textAlign: TextAlign.right,
          style: AppTypography.captionRegular.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _coverageStep(ProviderSetupState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'اختاري محافظة أو أكثر من قائمة المحافظات الـ٢٧',
          textAlign: TextAlign.right,
          style: AppTypography.captionRegular.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: widget.catalogue.governorates.map((item) {
            final selected = state.data.governorateIds.contains(item.id);
            return _selectionChip(
              label: item.localizedName,
              selected: selected,
              onSelected: (_) {
                final next = {...state.data.governorateIds};
                if (selected) {
                  if (next.length > 1) next.remove(item.id);
                } else {
                  next.add(item.id);
                }
                _update(state.data.copyWith(governorateIds: next));
              },
              semanticLabel:
                  'محافظة ${item.localizedName}${selected ? '، محددة' : ''}',
            );
          }).toList(),
        ),
        if (state.fieldErrors['governorateIds'] case final error?) ...[
          const SizedBox(height: AppSpacing.md),
          _fieldError(error),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text(
          'سيظهر نطاق العمل على مستوى المحافظة، دون تحديد مدينة أو موقع دقيق.',
          textAlign: TextAlign.right,
          style: AppTypography.captionRegular.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _scheduleStep(ProviderSetupState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.start,
          children: _weekdayLabels.entries.map((entry) {
            final selected = state.data.weekdays.contains(entry.key);
            return _selectionChip(
              label: entry.value,
              selected: selected,
              compact: true,
              onSelected: (_) {
                final next = {...state.data.weekdays};
                if (selected) {
                  next.remove(entry.key);
                } else {
                  next.add(entry.key);
                }
                _update(state.data.copyWith(weekdays: next));
              },
              semanticLabel: 'يوم ${entry.value}${selected ? '، محدد' : ''}',
            );
          }).toList(),
        ),
        if (state.fieldErrors['weekdays'] case final error?) ...[
          const SizedBox(height: AppSpacing.sm),
          _fieldError(error),
        ],
        const SizedBox(height: AppSpacing.xl),
        ...state.data.periods.indexed.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _periodRow(state, entry.$1, entry.$2),
          ),
        ),
        TextButton.icon(
          onPressed: () {
            _update(
              state.data.copyWith(
                periods: [
                  ...state.data.periods,
                  const WorkingPeriod(startTime: '20:00', endTime: '22:00'),
                ],
              ),
            );
          },
          icon: const Icon(Icons.add_circle_outline),
          label: const Text('إضافة فترة عمل أخرى'),
        ),
        if (state.fieldErrors['periods'] case final error?) ...[
          const SizedBox(height: AppSpacing.xs),
          _fieldError(error),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          'تُطبق الفترات نفسها على كل يوم تختارينه. يحدد العميل موعدًا داخل هذه الأوقات، لكن ذلك لا يضمن التوافر ولا يمنع تداخل الحجوزات تلقائيًا.',
          textAlign: TextAlign.right,
          style: AppTypography.captionRegular.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _periodRow(ProviderSetupState state, int index, WorkingPeriod period) {
    return Row(
      children: [
        Expanded(child: _timeField(state, index, true, period.startTime)),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text('–'),
        ),
        Expanded(child: _timeField(state, index, false, period.endTime)),
        if (state.data.periods.length > 1)
          IconButton(
            tooltip: 'حذف الفترة ${index + 1}',
            onPressed: () {
              final next = [...state.data.periods]..removeAt(index);
              _update(state.data.copyWith(periods: next));
            },
            icon: const Icon(Icons.close),
          ),
      ],
    );
  }

  Widget _timeField(
    ProviderSetupState state,
    int index,
    bool isStart,
    String value,
  ) {
    return InkWell(
      borderRadius: AppRadius.mediumBorderRadius,
      onTap: () async {
        final parts = value.split(':');
        final selected = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(
            hour: int.parse(parts.first),
            minute: int.parse(parts.last),
          ),
          helpText: isStart ? 'اختاري وقت البداية' : 'اختاري وقت النهاية',
          cancelText: 'إلغاء',
          confirmText: 'تأكيد',
        );
        if (selected == null || !mounted) return;
        final nextPeriods = [...state.data.periods];
        final formatted =
            '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
        nextPeriods[index] = isStart
            ? WorkingPeriod(
                startTime: formatted,
                endTime: nextPeriods[index].endTime,
              )
            : WorkingPeriod(
                startTime: nextPeriods[index].startTime,
                endTime: formatted,
              );
        _update(state.data.copyWith(periods: nextPeriods));
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: isStart ? 'من' : 'إلى',
          filled: true,
          fillColor: AppColors.glassInputFill,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          suffixIcon: const Icon(Icons.access_time),
          constraints: const BoxConstraints(
            minHeight: AppDimensions.inputHeight,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          labelStyle: AppTypography.inputLabel.copyWith(
            color: AppColors.textSecondary,
          ),
          border: OutlineInputBorder(
            borderRadius: AppRadius.mediumBorderRadius,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: AppRadius.mediumBorderRadius,
            borderSide: const BorderSide(color: AppColors.brandPrimary),
          ),
        ),
        child: Semantics(
          button: true,
          label:
              '${isStart ? 'وقت بداية' : 'وقت نهاية'} فترة العمل: ${_displayTime(value)}',
          child: Text(
            _displayTime(value),
            textAlign: TextAlign.right,
            style: AppTypography.inputLabel,
          ),
        ),
      ),
    );
  }

  Widget _buildComplete(ProviderSetupState state) {
    final sections = [
      ('المعلومات الأساسية', ProviderSetupSection.profile),
      ('الخدمة والسعر', ProviderSetupSection.service),
      ('مناطق العمل', ProviderSetupSection.coverage),
      ('أيام وساعات العمل', ProviderSetupSection.schedule),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('اكتمال الملف الشخصي'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.borderDefault),
              borderRadius: AppRadius.mediumBorderRadius,
            ),
            child: Column(
              children: [
                Text(
                  '١٠٠٪',
                  style: AppTypography.titleLarge.copyWith(
                    color: AppColors.brandPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const LinearProgressIndicator(
                  value: 1,
                  color: AppColors.brandPrimary,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'تم حفظ بيانات الإعداد على الخادم.',
                  style: AppTypography.captionRegular,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final section in sections)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: OutlinedButton(
                onPressed: () {
                  _syncControllers(_cubit.state.data, force: true);
                  _cubit.editSection(section.$2);
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.mediumBorderRadius,
                  ),
                  side: const BorderSide(color: AppColors.borderDefault),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.brandPrimary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        section.$1,
                        textAlign: TextAlign.right,
                        style: AppTypography.bodySmall,
                      ),
                    ),
                    const Icon(Icons.edit_outlined, size: 18),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'التعديلات تسري على الطلبات الجديدة فقط، ولا تغيّر تفاصيل الحجوزات الحالية.',
            textAlign: TextAlign.center,
            style: AppTypography.captionRegular.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'العودة للرئيسية',
            onPressed: () => context.goNamed('home'),
          ),
        ],
      ),
    );
  }

  Widget _selectionChip({
    required String label,
    required bool selected,
    required ValueChanged<bool> onSelected,
    required String semanticLabel,
    bool compact = false,
  }) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: onSelected,
        showCheckmark: false,
        labelStyle:
            (compact ? AppTypography.captionRegular : AppTypography.bodySmall)
                .copyWith(
                  color: selected
                      ? AppColors.brandPrimary
                      : AppColors.textPrimary,
                ),
        backgroundColor: AppColors.bgSurface,
        selectedColor: AppColors.tintBrand,
        side: BorderSide(
          color: selected ? AppColors.brandPrimary : AppColors.borderDefault,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.fullBorderRadius),
      ),
    );
  }

  Widget _errorBanner(String message) => Container(
    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.statusDanger.withValues(alpha: 0.08),
      borderRadius: AppRadius.mediumBorderRadius,
      border: Border.all(color: AppColors.statusDanger),
    ),
    child: Semantics(
      liveRegion: true,
      child: Text(message, textAlign: TextAlign.right),
    ),
  );

  Widget _fieldError(String message) => Text(
    message,
    textAlign: TextAlign.right,
    style: AppTypography.captionRegular.copyWith(color: AppColors.statusDanger),
  );

  String _displayTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return value;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value;
    final suffix = hour < 12 ? 'ص' : 'م';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '$displayHour:${minute.toString().padLeft(2, '0')} $suffix';
  }
}
