class BookingData {
  const BookingData({
    this.id = '',
    this.serviceName = '',
    this.providerName = '',
    this.customerName = '',
    this.serviceCategory = '',
    this.serviceAddress = '',
    this.scheduledAt = '',
    this.proposedScheduledAt = '',
    this.confirmedScheduledAt = '',
    this.status = 'pending',
    this.notes = '',
    this.version = 1,
    this.offeredPricePiastres,
    this.agreedPricePiastres,
    this.clarificationPrompt = '',
    this.clarificationReply = '',
    this.cancellationReason = '',
    this.rejectionReason = '',
  });

  final String id;
  final String serviceName;
  final String providerName;
  final String customerName;
  final String serviceCategory;
  final String serviceAddress;
  final String scheduledAt;
  final String proposedScheduledAt;
  final String confirmedScheduledAt;
  final String status;
  final String notes;
  final int version;
  final int? offeredPricePiastres;
  final int? agreedPricePiastres;
  final String clarificationPrompt;
  final String clarificationReply;
  final String cancellationReason;
  final String rejectionReason;

  BookingData copyWith({
    String? id,
    String? serviceName,
    String? providerName,
    String? customerName,
    String? serviceCategory,
    String? serviceAddress,
    String? scheduledAt,
    String? proposedScheduledAt,
    String? confirmedScheduledAt,
    String? status,
    String? notes,
    int? version,
    int? offeredPricePiastres,
    int? agreedPricePiastres,
    String? clarificationPrompt,
    String? clarificationReply,
    String? cancellationReason,
    String? rejectionReason,
  }) {
    return BookingData(
      id: id ?? this.id,
      serviceName: serviceName ?? this.serviceName,
      providerName: providerName ?? this.providerName,
      customerName: customerName ?? this.customerName,
      serviceCategory: serviceCategory ?? this.serviceCategory,
      serviceAddress: serviceAddress ?? this.serviceAddress,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      proposedScheduledAt: proposedScheduledAt ?? this.proposedScheduledAt,
      confirmedScheduledAt: confirmedScheduledAt ?? this.confirmedScheduledAt,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      version: version ?? this.version,
      offeredPricePiastres: offeredPricePiastres ?? this.offeredPricePiastres,
      agreedPricePiastres: agreedPricePiastres ?? this.agreedPricePiastres,
      clarificationPrompt: clarificationPrompt ?? this.clarificationPrompt,
      clarificationReply: clarificationReply ?? this.clarificationReply,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }
}
