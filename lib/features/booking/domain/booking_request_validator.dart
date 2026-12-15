import 'booking_request.dart';

class BookingRequestValidator {
  const BookingRequestValidator();

  Map<String, String> validate(
    BookingRequestDraft draft, {
    DateTime Function()? now,
  }) {
    final errors = <String, String>{};
    if (draft.providerId.trim().isEmpty) {
      errors['providerId'] = 'اختاري مقدم الخدمة.';
    }
    if (draft.providerServiceId.trim().isEmpty) {
      errors['providerServiceId'] = 'الخدمة المطلوبة غير محددة.';
    } else if (draft.providerServiceId.trim() != draft.providerId.trim()) {
      errors['providerServiceId'] = 'الخدمة لا تتبع مقدم الخدمة المحدد.';
    }

    final description = draft.problemDescription.trim();
    if (description.isEmpty) {
      errors['problemDescription'] = 'اكتبي وصف المشكلة.';
    } else if (description.length > 1000) {
      errors['problemDescription'] = 'الوصف يجب ألا يتجاوز ١٠٠٠ حرف.';
    }

    final offer = draft.initialOfferPiastres;
    if (offer == null) {
      errors['initialOffer'] = 'أدخلي عرضًا صحيحًا بالجنيه المصري.';
    } else if (offer < 30000) {
      errors['initialOffer'] = 'الحد الأدنى للعرض ٣٠٠ جنيه.';
    }
    if (draft.initialOfferNote.trim().length > 500) {
      errors['initialOfferNote'] = 'ملاحظة العرض يجب ألا تتجاوز ٥٠٠ حرف.';
    }

    final appointment = draft.requestedAppointmentAt;
    final current = (now ?? DateTime.now)();
    if (appointment == null) {
      errors['requestedAppointmentAt'] = 'اختاري موعدًا مطلوبًا.';
    } else if (!appointment.isAfter(current)) {
      errors['requestedAppointmentAt'] = 'اختاري موعدًا في المستقبل.';
    } else if (appointment.second != 0 ||
        appointment.millisecond != 0 ||
        appointment.microsecond != 0) {
      errors['requestedAppointmentAt'] = 'الموعد يجب أن يكون بدقة الدقائق.';
    }

    if (draft.mediaAssetIds.length > 1) {
      errors['mediaAssetIds'] = 'يمكن إرفاق صورة واحدة فقط.';
    } else if (draft.mediaAssetIds.any((id) => id.trim().isEmpty)) {
      errors['mediaAssetIds'] = 'معرّف الصورة غير صالح.';
    }

    final address = draft.serviceAddress;
    if (address != null) _validateAddress(address, errors);
    return errors;
  }

  void _validateAddress(BookingAddress address, Map<String, String> errors) {
    final required = <String, String>{
      'governorateId': address.governorateId,
      'cityArea': address.cityArea,
      'street': address.street,
      'buildingNumber': address.buildingNumber,
    };
    for (final entry in required.entries) {
      if (entry.value.trim().isEmpty) {
        errors['serviceAddress.${entry.key}'] = 'هذا الحقل مطلوب.';
      }
    }
    if (address.cityArea.trim().length > 120) {
      errors['serviceAddress.cityArea'] = 'المنطقة طويلة جدًا.';
    }
    if (address.street.trim().length > 160) {
      errors['serviceAddress.street'] = 'الشارع طويل جدًا.';
    }
    if (address.buildingNumber.trim().length > 32) {
      errors['serviceAddress.buildingNumber'] = 'رقم المبنى طويل جدًا.';
    }
    if (address.floorApartment.trim().length > 32) {
      errors['serviceAddress.floorApartment'] = 'الطابق/الشقة طويل جدًا.';
    }
    if (address.landmark.trim().length > 160) {
      errors['serviceAddress.landmark'] = 'العلامة المميزة طويلة جدًا.';
    }
  }
}
