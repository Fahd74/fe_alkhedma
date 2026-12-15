import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../application/provider_booking_cubit.dart';
import '../domain/booking_models.dart';

class CustomerBookingRequestScreen extends StatefulWidget {
  const CustomerBookingRequestScreen({
    required this.providerId,
    required this.providerServiceId,
    required this.serviceTitle,
    this.startingPricePiastres = 30000,
    this.defaultAddressSummary,
    super.key,
  });

  final String providerId;
  final String providerServiceId;
  final String serviceTitle;
  final int startingPricePiastres;
  final String? defaultAddressSummary;

  @override
  State<CustomerBookingRequestScreen> createState() =>
      _CustomerBookingRequestScreenState();
}

class _CustomerBookingRequestScreenState
    extends State<CustomerBookingRequestScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _offerEgpController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _mediaIdController = TextEditingController();

  DateTime _selectedAppointment = DateTime.now().add(const Duration(hours: 3));
  String? _localValidationError;

  @override
  void initState() {
    super.initState();
    final minEgp = ((widget.startingPricePiastres > 0
                ? widget.startingPricePiastres
                : 30000) /
            100)
        .toStringAsFixed(0);
    _offerEgpController.text = minEgp;
    if (widget.defaultAddressSummary != null) {
      _addressController.text = widget.defaultAddressSummary!;
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _offerEgpController.dispose();
    _noteController.dispose();
    _addressController.dispose();
    _mediaIdController.dispose();
    super.dispose();
  }

  Future<void> _pickAppointmentDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedAppointment.isAfter(now)
          ? _selectedAppointment
          : now.add(const Duration(hours: 3)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedAppointment),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _selectedAppointment = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      _localValidationError = null;
    });
  }

  void _submit() {
    final egpValue = double.tryParse(_offerEgpController.text.trim());
    final offerPiastres = egpValue == null ? 0 : (egpValue * 100).round();

    final draft = CreateBookingDraft(
      providerId: widget.providerId,
      providerServiceId: widget.providerServiceId,
      serviceTitle: widget.serviceTitle,
      startingPricePiastres: widget.startingPricePiastres,
      problemDescription: _descriptionController.text,
      initialOfferPiastres: offerPiastres,
      offerNote: _noteController.text,
      requestedAppointmentAt: _selectedAppointment,
      addressSummary: _addressController.text,
      attachmentMediaId: _mediaIdController.text,
    );

    final error = draft.validate();
    if (error != null) {
      setState(() => _localValidationError = error);
      return;
    }

    setState(() => _localValidationError = null);
    context.read<ProviderBookingCubit>().submitBookingRequest(draft);
  }

  @override
  Widget build(BuildContext context) {
    final floorEgp = ((widget.startingPricePiastres > 0
                ? widget.startingPricePiastres
                : 30000) /
            100)
        .toStringAsFixed(0);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text('طلب حجز: ${widget.serviceTitle}')),
        body: BlocBuilder<ProviderBookingCubit, ProviderBookingState>(
          builder: (context, state) {
            final activeError = _localValidationError ?? state.errorMessage;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('الخدمة', style: AppTypography.headingSection),
                        const SizedBox(height: AppSpacing.xs),
                        Text(widget.serviceTitle, style: AppTypography.bodySmall),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'الحد الأدنى للسعر المبدئي: $floorEgp ج.م',
                          style: AppTypography.captionRegular,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (activeError != null) ...[
                    AppCard(
                      child: Text(
                        activeError,
                        style: AppTypography.bodySmall.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (state.feedbackMessage != null) ...[
                    AppCard(
                      child: Text(
                        state.feedbackMessage!,
                        style: AppTypography.bodySmall,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppTextField(
                    label: 'وصف المشكلة (بحد أقصى 1000 حرف)',
                    hint: 'اشرح المشكلة المطلوب صيانتها بوضوح',
                    controller: _descriptionController,
                    onChanged: (_) {
                      if (_localValidationError != null) {
                        setState(() => _localValidationError = null);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'العرض السعري المبدئي (ج.م)',
                    hint: 'مثال: $floorEgp',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    controller: _offerEgpController,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'ملاحظة على العرض (اختياري)',
                    hint: 'أضف ملاحظة مختصرة لمقدم الخدمة',
                    controller: _noteController,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'عنوان الخدمة',
                    hint: 'الحي / الشارع / رقم العقار',
                    controller: _addressController,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'معرف الصورة المرفقة (اختياري - صورة واحدة كحد أقصى)',
                    hint: 'معرف الوسائط من Shared Media',
                    controller: _mediaIdController,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    onTap: state.isSubmitting ? null : _pickAppointmentDateTime,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'الموعد المطلوب',
                              style: AppTypography.headingSection,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${_selectedAppointment.year}-${_selectedAppointment.month.toString().padLeft(2, '0')}-${_selectedAppointment.day.toString().padLeft(2, '0')} '
                              '${_selectedAppointment.hour.toString().padLeft(2, '0')}:${_selectedAppointment.minute.toString().padLeft(2, '0')}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                        const Icon(Icons.calendar_today),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'إرسال طلب الحجز',
                    isLoading: state.isSubmitting,
                    onPressed: state.isSubmitting ? null : _submit,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
