import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../application/booking_cubit.dart';
import '../domain/booking_models.dart';
import '../domain/booking_repository.dart';
import 'booking_details_screen.dart';

class BookingNotificationDetailsPage extends StatelessWidget {
  const BookingNotificationDetailsPage({
    required this.booking,
    required this.repository,
    super.key,
  });

  final Booking booking;
  final BookingRepository repository;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => BookingCubit(repository, initialBooking: booking),
    child: BookingDetailsScreen(bookingId: booking.id),
  );
}
