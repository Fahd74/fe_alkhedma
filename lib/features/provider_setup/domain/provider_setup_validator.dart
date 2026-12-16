import '../../../core/config/reference_catalogue.dart';
import 'provider_setup_data.dart';

enum ProviderSetupSection { profile, service, coverage, schedule }

class ProviderSetupValidator {
  const ProviderSetupValidator(this.catalogue);

  final ReferenceCatalogue catalogue;

  Map<String, String> validate(
    ProviderSetupData data, {
    ProviderSetupSection? section,
  }) {
    final errors = <String, String>{};
    final sections = section == null ? ProviderSetupSection.values : [section];

    if (sections.contains(ProviderSetupSection.profile)) {
      final name = data.fullName.trim();
      if (name.isEmpty || name.length > 100) {
        errors['fullName'] = 'اكتبي الاسم الكامل بحد أقصى ١٠٠ حرف.';
      }
      if (data.bio.trim().length > 2000) {
        errors['bio'] = 'النبذة لا يمكن أن تتجاوز ٢٠٠٠ حرف.';
      }
      if (data.yearsOfExperience.trim().isNotEmpty) {
        final years = data.yearsValue;
        if (years == null || years < 0 || years > 80) {
          errors['yearsOfExperience'] = 'أدخلي عدد سنوات من ٠ إلى ٨٠.';
        }
      }
    }

    if (sections.contains(ProviderSetupSection.service)) {
      final categories = catalogue.serviceCategories
          .map((item) => item.id)
          .toSet();
      if (data.serviceCategoryId == null ||
          !categories.contains(data.serviceCategoryId)) {
        errors['serviceCategoryId'] = 'اختاري نوع الخدمة.';
      }
      final price = data.startingPricePiastres;
      if (price == null || price < 30000) {
        errors['startingPriceEgp'] = 'الحد الأدنى لسعر الخدمة ٣٠٠ جنيه.';
      }
    }

    if (sections.contains(ProviderSetupSection.coverage)) {
      final governorates = catalogue.governorates
          .map((item) => item.id)
          .toSet();
      if (data.governorateIds.isEmpty) {
        errors['governorateIds'] = 'اختاري محافظة واحدة على الأقل.';
      } else if (!governorates.containsAll(data.governorateIds)) {
        errors['governorateIds'] = 'راجعي المحافظات المختارة.';
      }
    }

    if (sections.contains(ProviderSetupSection.schedule)) {
      if (data.weekdays.isEmpty ||
          data.weekdays.any((weekday) => weekday < 1 || weekday > 7)) {
        errors['weekdays'] = 'اختاري يوم عمل واحدًا على الأقل.';
      }
      if (data.periods.isEmpty) {
        errors['periods'] = 'أضيفي فترة عمل واحدة على الأقل.';
      } else {
        for (var index = 0; index < data.periods.length; index++) {
          final period = data.periods[index];
          final start = _minutes(period.startTime);
          final end = _minutes(period.endTime);
          if (start == null || end == null || start >= end) {
            errors['periods'] = 'تأكدي أن وقت البداية قبل وقت النهاية.';
            break;
          }
          for (var other = index + 1; other < data.periods.length; other++) {
            final otherStart = _minutes(data.periods[other].startTime);
            final otherEnd = _minutes(data.periods[other].endTime);
            if (otherStart == null ||
                otherEnd == null ||
                (start < otherEnd && otherStart < end)) {
              errors['periods'] = 'فترات العمل لا يمكن أن تتداخل.';
              break;
            }
          }
          if (errors.containsKey('periods')) break;
        }
      }
    }

    return errors;
  }

  static int? _minutes(String value) {
    final match = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(value);
    if (match == null) return null;
    return int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
  }
}
