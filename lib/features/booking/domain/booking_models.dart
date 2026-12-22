enum BookingStatus {
  pending,
  clarification,
  accepted,
  onTheWay,
  inProgress,
  completed,
  rejected,
  cancelled;

  bool get isActive =>
      this == pending ||
      this == clarification ||
      this == accepted ||
      this == onTheWay ||
      this == inProgress;

  bool get isTerminal =>
      this == completed || this == cancelled || this == rejected;

  bool get isScheduled =>
      this == accepted || this == onTheWay || this == inProgress;

  bool get isProviderRequestInbox => this == pending || this == clarification;

  bool get allowsCancellationBeforeTravel =>
      this == pending || this == clarification || this == accepted;

  String get wireValue => switch (this) {
    pending => 'pending',
    clarification => 'clarification',
    accepted => 'accepted',
    onTheWay => 'onTheWay',
    inProgress => 'inProgress',
    completed => 'completed',
    rejected => 'rejected',
    cancelled => 'cancelled',
  };

  static BookingStatus fromWire(String? raw) {
    switch (raw?.trim().toUpperCase()) {
      case 'CLARIFICATION':
        return clarification;
      case 'ACCEPTED':
        return accepted;
      case 'ON_THE_WAY':
      case 'ONTHEWAY':
        return onTheWay;
      case 'IN_PROGRESS':
      case 'INPROGRESS':
        return inProgress;
      case 'COMPLETED':
        return completed;
      case 'REJECTED':
        return rejected;
      case 'CANCELLED':
      case 'CANCELED':
        return cancelled;
      case 'PENDING':
        return pending;
      default:
        throw FormatException(
          "Unknown BookingStatus wire value: ${raw ?? 'null'}",
        );
    }
  }
}

enum BookingRejectionReason {
  serviceUnavailable('serviceUnavailable', 'الخدمة غير متاحة حالياً'),
  outsideCoverage('outsideCoverage', 'الموقع خارج نطاق التغطية'),
  outsideServiceScope('outsideServiceScope', 'الطلب خارج نطاق الخدمة المقدمة'),
  scheduleUnavailable('scheduleUnavailable', 'المواعيد غير متاحة حالياً'),
  other('other', 'سبب آخر');

  const BookingRejectionReason(this.code, this.labelAr);
  final String code;
  final String labelAr;
}

enum BookingCancellationReason {
  noLongerNeedService('noLongerNeedService', 'لم أعد بحاجة للخدمة'),
  foundAnotherProvider('foundAnotherProvider', 'تم الاتفاق مع مزود آخر'),
  priceNotSuitable('priceUnsuitable', 'السعر غير مناسب'),
  appointmentNotSuitable('appointmentUnsuitable', 'الموعد غير مناسب'),
  customerUnableToReceive(
    'customerUnableToReceiveProvider',
    'تعذر استقبال المزود',
  ),
  providerSchedulingConflict(
    'providerUnableToAttendOrSchedulingConflict',
    'تعذر الحضور أو يوجد تعارض في المواعيد',
  ),
  outsideOfferedScope(
    'serviceOutsideOfferedScope',
    'الخدمة خارج النطاق المعروض',
  ),
  unableToCompleteService('unableToCompleteService', 'تعذر إتمام الخدمة'),
  emergencyOrPersonal(
    'emergencyOrPersonalCircumstances',
    'ظروف شخصية أو طارئة',
  ),
  other('other', 'سبب آخر');

  const BookingCancellationReason(this.code, this.labelAr);
  final String code;
  final String labelAr;
}

/// One cursor page of bookings returned by a booking list endpoint.
class BookingPage {
  const BookingPage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<Booking> items;
  final String? nextCursor;
  final bool hasMore;
}

class PriceOffer {
  final String id;
  final String senderRole;
  final int amountPiastres;
  final String? note;
  final DateTime createdAt;
  final String status;

  const PriceOffer({
    required this.id,
    required this.senderRole,
    required this.amountPiastres,
    required this.createdAt,
    this.note,
    this.status = 'PROPOSED',
  });
}

class AppointmentProposal {
  final String id;
  final String proposedByRole;
  final DateTime proposedAt;
  final String status;
  final DateTime createdAt;
  final String? note;

  const AppointmentProposal({
    required this.id,
    required this.proposedByRole,
    required this.proposedAt,
    required this.status,
    required this.createdAt,
    this.note,
  });
}

String formatPiastresAsEgp(int piastres) {
  final whole = piastres ~/ 100;
  final fraction = (piastres.abs() % 100).toString().padLeft(2, '0');
  return fraction == '00' ? '$whole ج.م' : '$whole.$fraction ج.م';
}

String bookingRoleLabelAr(String? role) => switch (role?.trim().toLowerCase()) {
  'customer' => 'العميل',
  'provider' => 'مقدم الخدمة',
  _ => 'غير محدد',
};

String bookingSubStatusLabelAr(String? status) =>
    switch (status?.trim().toLowerCase()) {
      'pending' || 'proposed' => 'قيد الانتظار',
      'accepted' => 'مقبول',
      'rejected' => 'مرفوض',
      'declined' => 'مرفوض',
      'superseded' => 'مُستبدل',
      'cancelled' || 'canceled' => 'ملغي',
      'open' => 'مفتوح',
      'answered' => 'تم الرد',
      _ => status ?? '',
    };

class ClarificationEntry {
  final String id;
  final String? senderRole;
  final String? text;
  final String? responseText;
  final List<String> mediaAssetIds;
  final List<String> responseMediaAssetIds;
  final DateTime createdAt;
  final bool isOpen;

  const ClarificationEntry({
    required this.id,
    this.senderRole,
    required this.createdAt,
    this.text,
    this.responseText,
    this.mediaAssetIds = const [],
    this.responseMediaAssetIds = const [],
    this.isOpen = false,
  });
}

class Booking {
  final String id;
  final int version;
  final BookingStatus status;
  final String serviceCategory;
  final String customerName;
  final String providerName;
  final String counterpartDisplayName;
  final String problemSummary;
  final int startingPricePiastres;
  final int currentPricePiastres;
  final bool isPriceAgreed;
  final bool isAppointmentAgreed;
  final DateTime requestedAppointment;
  final DateTime? confirmedAppointment;
  final DateTime updatedAt;
  final String? serviceAddress;

  /// True when a Review already exists for this Booking (contract
  /// `hasReview`, only possible after Completed). The Customer review
  /// entry hides when this is true; the Backend stays the authority and
  /// a racing submit still returns 409 DUPLICATE_REVIEW.
  final bool hasReview;
  final String? cancellationReasonCode;
  final String? cancellationDetails;
  final String? rejectionReasonCode;
  final String? rejectionDetails;
  final List<PriceOffer> offers;
  final List<AppointmentProposal> appointmentProposals;
  final List<ClarificationEntry> clarifications;

  const Booking({
    required this.id,
    required this.version,
    required this.status,
    required this.serviceCategory,
    required this.customerName,
    required this.providerName,
    this.counterpartDisplayName = '',
    required this.problemSummary,
    required this.startingPricePiastres,
    required this.currentPricePiastres,
    required this.isPriceAgreed,
    required this.isAppointmentAgreed,
    required this.requestedAppointment,
    required this.updatedAt,
    this.confirmedAppointment,
    this.serviceAddress,
    this.hasReview = false,
    this.cancellationReasonCode,
    this.cancellationDetails,
    this.rejectionReasonCode,
    this.rejectionDetails,
    this.offers = const [],
    this.appointmentProposals = const [],
    this.clarifications = const [],
  });

  int get initialOfferPiastres =>
      offers.isNotEmpty ? offers.last.amountPiastres : currentPricePiastres;

  String get otherPartyDisplayName => counterpartDisplayName.isNotEmpty
      ? counterpartDisplayName
      : customerName.isNotEmpty
      ? customerName
      : providerName;

  bool get hasOpenClarification =>
      status == BookingStatus.clarification ||
      clarifications.any((item) => item.isOpen);

  bool get hasPendingAppointmentProposal => appointmentProposals.any(
    (p) =>
        p.status.toUpperCase() == 'PENDING' ||
        p.status.toUpperCase() == 'PROPOSED',
  );

  Booking copyWith({
    String? id,
    int? version,
    BookingStatus? status,
    String? serviceCategory,
    String? customerName,
    String? providerName,
    String? counterpartDisplayName,
    String? problemSummary,
    int? startingPricePiastres,
    int? currentPricePiastres,
    bool? isPriceAgreed,
    bool? isAppointmentAgreed,
    DateTime? requestedAppointment,
    DateTime? confirmedAppointment,
    DateTime? updatedAt,
    String? serviceAddress,
    bool? hasReview,
    String? cancellationReasonCode,
    String? cancellationDetails,
    String? rejectionReasonCode,
    String? rejectionDetails,
    List<PriceOffer>? offers,
    List<AppointmentProposal>? appointmentProposals,
    List<ClarificationEntry>? clarifications,
  }) {
    return Booking(
      id: id ?? this.id,
      version: version ?? this.version,
      status: status ?? this.status,
      serviceCategory: serviceCategory ?? this.serviceCategory,
      customerName: customerName ?? this.customerName,
      providerName: providerName ?? this.providerName,
      counterpartDisplayName:
          counterpartDisplayName ?? this.counterpartDisplayName,
      problemSummary: problemSummary ?? this.problemSummary,
      startingPricePiastres:
          startingPricePiastres ?? this.startingPricePiastres,
      currentPricePiastres: currentPricePiastres ?? this.currentPricePiastres,
      isPriceAgreed: isPriceAgreed ?? this.isPriceAgreed,
      isAppointmentAgreed: isAppointmentAgreed ?? this.isAppointmentAgreed,
      requestedAppointment: requestedAppointment ?? this.requestedAppointment,
      confirmedAppointment: confirmedAppointment ?? this.confirmedAppointment,
      updatedAt: updatedAt ?? this.updatedAt,
      serviceAddress: serviceAddress ?? this.serviceAddress,
      hasReview: hasReview ?? this.hasReview,
      cancellationReasonCode:
          cancellationReasonCode ?? this.cancellationReasonCode,
      cancellationDetails: cancellationDetails ?? this.cancellationDetails,
      rejectionReasonCode: rejectionReasonCode ?? this.rejectionReasonCode,
      rejectionDetails: rejectionDetails ?? this.rejectionDetails,
      offers: offers ?? this.offers,
      appointmentProposals: appointmentProposals ?? this.appointmentProposals,
      clarifications: clarifications ?? this.clarifications,
    );
  }
}
