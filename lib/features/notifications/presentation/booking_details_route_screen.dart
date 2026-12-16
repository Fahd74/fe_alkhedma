import 'package:flutter/material.dart';

typedef RestoreSession = Future<void> Function();
typedef LoadBookingPage = Future<Widget> Function(String bookingId);

class BookingDetailsRouteArgs {
  const BookingDetailsRouteArgs({
    required this.bookingId,
    required this.restoreSession,
    required this.loadBookingPage,
  });

  final String bookingId;
  final RestoreSession restoreSession;
  final LoadBookingPage loadBookingPage;
}

class BookingDetailsRouteScreen extends StatefulWidget {
  const BookingDetailsRouteScreen({required this.args, super.key});

  final BookingDetailsRouteArgs args;

  @override
  State<BookingDetailsRouteScreen> createState() =>
      _BookingDetailsRouteScreenState();
}

class _BookingDetailsRouteScreenState extends State<BookingDetailsRouteScreen> {
  late final Future<Widget> _pageFuture;

  @override
  void initState() {
    super.initState();
    _pageFuture = _restoreAndLoad();
  }

  Future<Widget> _restoreAndLoad() async {
    await widget.args.restoreSession();
    return widget.args.loadBookingPage(widget.args.bookingId);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Widget>(
    future: _pageFuture,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Scaffold(
          body: Center(child: Text('تعذر تحميل بيانات الحجز الحالية.')),
        );
      }
      if (!snapshot.hasData) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
      return snapshot.data!;
    },
  );
}
