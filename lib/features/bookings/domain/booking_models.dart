enum BookingLifecycleStatus {
  pending,
  negotiating,
  accepted,
  onTheWay,
  inProgress,
  completed,
  cancelled,
  rejected;

  static BookingLifecycleStatus fromApi(String? value) {
    switch (value?.toLowerCase().replaceAll('-', '_')) {
      case 'negotiating':
        return BookingLifecycleStatus.negotiating;
      case 'accepted':
      case 'confirmed':
        return BookingLifecycleStatus.accepted;
      case 'on_the_way':
      case 'ontheway':
        return BookingLifecycleStatus.onTheWay;
      case 'in_progress':
      case 'inprogress':
        return BookingLifecycleStatus.inProgress;
      case 'completed':
        return BookingLifecycleStatus.completed;
      case 'cancelled':
      case 'canceled':
      case 'expired':
        return BookingLifecycleStatus.cancelled;
      case 'rejected':
      case 'declined':
        return BookingLifecycleStatus.rejected;
      case 'pending':
      default:
        return BookingLifecycleStatus.pending;
    }
  }

  String get arabicLabel {
    switch (this) {
      case BookingLifecycleStatus.pending:
        return 'قيد المراجعة';
      case BookingLifecycleStatus.negotiating:
        return 'قيد التفاوض';
      case BookingLifecycleStatus.accepted:
        return 'مقبول';
      case BookingLifecycleStatus.onTheWay:
        return 'في الطريق';
      case BookingLifecycleStatus.inProgress:
        return 'جاري التنفيذ';
      case BookingLifecycleStatus.completed:
        return 'مكتمل';
      case BookingLifecycleStatus.cancelled:
        return 'ملغي';
      case BookingLifecycleStatus.rejected:
        return 'مرفوض';
    }
  }

  bool get isTerminal =>
      this == BookingLifecycleStatus.completed ||
      this == BookingLifecycleStatus.cancelled ||
      this == BookingLifecycleStatus.rejected;
}

enum BookingUserRole {
  provider,
  customer;

  static BookingUserRole fromApi(String? value) {
    if (value?.toLowerCase() == 'customer') return BookingUserRole.customer;
    return BookingUserRole.provider;
  }
}

enum ServerSyncState {
  synced,
  conflict409,
  error,
}

class CreateBookingDraft {
  final String providerId;
  final String providerServiceId;
  final String serviceTitle;
  final int startingPricePiastres;
  final String problemDescription;
  final int initialOfferPiastres;
  final String? offerNote;
  final DateTime requestedAppointmentAt;
  final String? addressSummary;
  final String? attachmentMediaId;

  const CreateBookingDraft({
    required this.providerId,
    required this.providerServiceId,
    required this.serviceTitle,
    required this.startingPricePiastres,
    required this.problemDescription,
    required this.initialOfferPiastres,
    this.offerNote,
    required this.requestedAppointmentAt,
    this.addressSummary,
    this.attachmentMediaId,
  });

  static const int maxDescriptionLength = 1000;
  static const int maxAttachmentsCount = 1;

  String? validate() {
    final desc = problemDescription.trim();
    if (desc.isEmpty) {
      return 'يرجى إدخال وصف مختصر للمشكلة.';
    }
    if (desc.length > maxDescriptionLength) {
      return 'يجب ألا يتجاوز وصف المشكلة $maxDescriptionLength حرفاً.';
    }
    final floor = startingPricePiastres > 0 ? startingPricePiastres : 30000;
    if (initialOfferPiastres < floor) {
      final minEgp = (floor / 100).toStringAsFixed(0);
      return 'قيمة العرض المبدئي يجب ألا تقل عن الحد الأدنى ($minEgp ج.م).';
    }
    if (!requestedAppointmentAt.isAfter(DateTime.now())) {
      return 'يرجى اختيار موعد مستقبلي صحيح.';
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'providerId': providerId,
      'providerServiceId': providerServiceId,
      'problemDescription': problemDescription.trim(),
      'initialOfferPiastres': initialOfferPiastres,
      'requestedAppointmentAt': requestedAppointmentAt.toUtc().toIso8601String(),
    };
    if (offerNote != null && offerNote!.trim().isNotEmpty) {
      map['offerNote'] = offerNote!.trim();
    }
    if (addressSummary != null && addressSummary!.trim().isNotEmpty) {
      map['serviceAddressSummary'] = addressSummary!.trim();
    }
    if (attachmentMediaId != null && attachmentMediaId!.trim().isNotEmpty) {
      map['attachmentMediaIds'] = [attachmentMediaId!.trim()];
    }
    return map;
  }
}

class BookingOffer {
  final String id;
  final int amountPiastres;
  final String? note;
  final String proposedByRole;
  final String status;
  final DateTime? createdAt;

  const BookingOffer({
    required this.id,
    required this.amountPiastres,
    this.note,
    required this.proposedByRole,
    required this.status,
    this.createdAt,
  });

  double get amountEgp => amountPiastres / 100.0;

  factory BookingOffer.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amountPiastres'] ?? json['amount_piastres'] ?? 0;
    return BookingOffer(
      id: (json['id'] ?? json['offerId'] ?? '').toString(),
      amountPiastres: rawAmount is int
          ? rawAmount
          : int.tryParse(rawAmount.toString()) ?? 0,
      note: json['note']?.toString(),
      proposedByRole:
          (json['proposedByRole'] ?? json['proposed_by_role'] ?? 'customer')
              .toString(),
      status: (json['status'] ?? 'pending').toString(),
      createdAt: _parseDate(json['createdAt'] ?? json['created_at']),
    );
  }
}

class AppointmentProposal {
  final String id;
  final DateTime proposedAt;
  final String? note;
  final String proposedByRole;
  final String status;

  const AppointmentProposal({
    required this.id,
    required this.proposedAt,
    this.note,
    required this.proposedByRole,
    required this.status,
  });

  factory AppointmentProposal.fromJson(Map<String, dynamic> json) {
    final parsed =
        _parseDate(
          json['proposedAt'] ??
              json['proposed_at'] ??
              json['requestedAppointmentAt'],
        ) ??
        DateTime.now().toUtc();
    return AppointmentProposal(
      id: (json['id'] ?? json['proposalId'] ?? '').toString(),
      proposedAt: parsed,
      note: json['note']?.toString(),
      proposedByRole:
          (json['proposedByRole'] ?? json['proposed_by_role'] ?? 'customer')
              .toString(),
      status: (json['status'] ?? 'pending').toString(),
    );
  }
}

class BookingClarification {
  final String id;
  final String senderRole;
  final String message;
  final DateTime createdAt;

  const BookingClarification({
    required this.id,
    required this.senderRole,
    required this.message,
    required this.createdAt,
  });

  factory BookingClarification.fromJson(Map<String, dynamic> json) {
    return BookingClarification(
      id: (json['id'] ?? '').toString(),
      senderRole:
          (json['senderRole'] ?? json['sender_role'] ?? 'customer').toString(),
      message: (json['message'] ?? json['note'] ?? '').toString(),
      createdAt:
          _parseDate(json['createdAt'] ?? json['created_at']) ??
          DateTime.now().toUtc(),
    );
  }
}

class BookingItem {
  final String id;
  final String serviceTitle;
  final String customerName;
  final String problemDescription;
  final String? serviceAddressSummary;
  final int? version;
  final BookingLifecycleStatus status;
  final DateTime? scheduledAt;
  final List<BookingOffer> offers;
  final List<AppointmentProposal> proposals;
  final List<BookingClarification> clarifications;

  const BookingItem({
    required this.id,
    required this.serviceTitle,
    required this.customerName,
    required this.problemDescription,
    this.serviceAddressSummary,
    this.version,
    required this.status,
    this.scheduledAt,
    this.offers = const [],
    this.proposals = const [],
    this.clarifications = const [],
  });

  BookingItem copyWith({
    String? id,
    String? serviceTitle,
    String? customerName,
    String? problemDescription,
    String? serviceAddressSummary,
    int? version,
    BookingLifecycleStatus? status,
    DateTime? scheduledAt,
    List<BookingOffer>? offers,
    List<AppointmentProposal>? proposals,
    List<BookingClarification>? clarifications,
  }) {
    return BookingItem(
      id: id ?? this.id,
      serviceTitle: serviceTitle ?? this.serviceTitle,
      customerName: customerName ?? this.customerName,
      problemDescription: problemDescription ?? this.problemDescription,
      serviceAddressSummary:
          serviceAddressSummary ?? this.serviceAddressSummary,
      version: version ?? this.version,
      status: status ?? this.status,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      offers: offers ?? this.offers,
      proposals: proposals ?? this.proposals,
      clarifications: clarifications ?? this.clarifications,
    );
  }

  factory BookingItem.fromJson(Map<String, dynamic> json) {
    final addressObj = json['serviceAddress'];
    String? addressSummary;
    if (addressObj is Map<String, dynamic>) {
      final parts = [
        addressObj['cityArea'],
        addressObj['street'],
        addressObj['buildingNumber'],
      ].where((e) => e != null && e.toString().trim().isNotEmpty);
      if (parts.isNotEmpty) {
        addressSummary = parts.join(' - ');
      }
    } else if (json['serviceAddressSummary'] != null) {
      addressSummary = json['serviceAddressSummary'].toString();
    }

    final rawVersion = json['version'] ?? json['expectedVersion'];
    final parsedVersion = rawVersion is int
        ? rawVersion
        : int.tryParse(rawVersion?.toString() ?? '');

    final rawOffers = json['offers'] as List<dynamic>? ?? const [];
    final rawProposals =
        json['appointmentProposals'] as List<dynamic>? ??
        json['appointment_proposals'] as List<dynamic>? ??
        const [];
    final rawClarifications =
        json['clarifications'] as List<dynamic>? ?? const [];

    return BookingItem(
      id: (json['id'] ?? json['bookingId'] ?? '').toString(),
      serviceTitle:
          (json['serviceTitle'] ??
                  json['providerServiceTitle'] ??
                  json['providerServiceId'] ??
                  'خدمة صيانة')
              .toString(),
      customerName:
          (json['customerName'] ?? json['customerId'] ?? 'عميل')
              .toString(),
      problemDescription:
          (json['problemDescription'] ?? json['description'] ?? '')
              .toString(),
      serviceAddressSummary: addressSummary,
      version: parsedVersion,
      status: BookingLifecycleStatus.fromApi(json['status']?.toString()),
      scheduledAt: _parseDate(
        json['scheduledAt'] ?? json['requestedAppointmentAt'],
      ),
      offers: rawOffers
          .whereType<Map<String, dynamic>>()
          .map(BookingOffer.fromJson)
          .toList(),
      proposals: rawProposals
          .whereType<Map<String, dynamic>>()
          .map(AppointmentProposal.fromJson)
          .toList(),
      clarifications: rawClarifications
          .whereType<Map<String, dynamic>>()
          .map(BookingClarification.fromJson)
          .toList(),
    );
  }
}

DateTime? _parseDate(Object? raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  return DateTime.tryParse(raw.toString());
}




