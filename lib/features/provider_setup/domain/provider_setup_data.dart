class WorkingPeriod {
  const WorkingPeriod({required this.startTime, required this.endTime});

  final String startTime;
  final String endTime;

  Map<String, String> toJson() => {'startTime': startTime, 'endTime': endTime};
}

class ProviderSetupData {
  const ProviderSetupData({
    this.fullName = '',
    this.email = '',
    this.profilePictureMediaAssetId,
    this.bio = '',
    this.yearsOfExperience = '',
    this.serviceCategoryId,
    this.startingPriceEgp = '',
    this.governorateIds = const {},
    this.weekdays = const {},
    this.periods = const [WorkingPeriod(startTime: '10:00', endTime: '20:00')],
  });

  final String fullName;
  final String email;
  final String? profilePictureMediaAssetId;
  final String bio;
  final String yearsOfExperience;
  final String? serviceCategoryId;
  final String startingPriceEgp;
  final Set<String> governorateIds;
  final Set<int> weekdays;
  final List<WorkingPeriod> periods;

  ProviderSetupData copyWith({
    String? fullName,
    String? email,
    String? profilePictureMediaAssetId,
    String? bio,
    String? yearsOfExperience,
    String? serviceCategoryId,
    bool clearServiceCategory = false,
    String? startingPriceEgp,
    Set<String>? governorateIds,
    Set<int>? weekdays,
    List<WorkingPeriod>? periods,
  }) {
    return ProviderSetupData(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      profilePictureMediaAssetId:
          profilePictureMediaAssetId ?? this.profilePictureMediaAssetId,
      bio: bio ?? this.bio,
      yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
      serviceCategoryId: clearServiceCategory
          ? null
          : serviceCategoryId ?? this.serviceCategoryId,
      startingPriceEgp: startingPriceEgp ?? this.startingPriceEgp,
      governorateIds: governorateIds ?? this.governorateIds,
      weekdays: weekdays ?? this.weekdays,
      periods: periods ?? this.periods,
    );
  }

  int? get yearsValue => int.tryParse(yearsOfExperience.trim());

  int? get startingPricePiastres {
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$')
        .firstMatch(startingPriceEgp.trim());
    if (match == null) return null;
    final pounds = int.parse(match.group(1)!);
    final fraction = (match.group(2) ?? '').padRight(2, '0');
    return pounds * 100 + (fraction.isEmpty ? 0 : int.parse(fraction));
  }

  List<Map<String, Object>> get workingDaysPayload {
    final sortedDays = weekdays.toList()..sort();
    return sortedDays
        .map(
          (weekday) => <String, Object>{
            'weekday': weekday,
            'periods': periods.map((period) => period.toJson()).toList(),
          },
        )
        .toList();
  }
}
