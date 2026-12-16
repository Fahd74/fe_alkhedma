import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../data/booking_repository.dart';
import '../domain/booking_data.dart';

class BookingsState {
  const BookingsState({
    this.bookings = const [],
    this.isLoading = true,
    this.isSubmitting = false,
    this.errorMessage,
    this.hasConflict = false,
  });

  final List<BookingData> bookings;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;
  final bool hasConflict;

  BookingsState copyWith({
    List<BookingData>? bookings,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool? hasConflict,
    bool clearError = false,
  }) {
    return BookingsState(
      bookings: bookings ?? this.bookings,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      hasConflict: hasConflict ?? this.hasConflict,
    );
  }
}

class BookingsCubit extends Cubit<BookingsState> {
  BookingsCubit({required BookingRepository repository})
    : _repository = repository,
      super(const BookingsState());

  final BookingRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true, hasConflict: false));
    try {
      final items = await _repository.loadBookings();
      emit(state.copyWith(bookings: items, isLoading: false, hasConflict: false));
    } catch (error) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: _messageFor(error),
          hasConflict: _isConflict(error),
        ),
      );
    }
  }

  Future<bool> createBooking(BookingData booking) async {
    if (booking.serviceName.trim().isEmpty || booking.scheduledAt.trim().isEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'يرجى إدخال اسم الخدمة والموعد المطلوب.',
          hasConflict: false,
        ),
      );
      return false;
    }

    emit(state.copyWith(isSubmitting: true, clearError: true, hasConflict: false));
    try {
      final created = await _repository.createBooking(booking);
      emit(
        state.copyWith(
          bookings: [created, ...state.bookings],
          isSubmitting: false,
          hasConflict: false,
        ),
      );
      return true;
    } catch (error) {
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: _messageFor(error),
          hasConflict: _isConflict(error),
        ),
      );
      return false;
    }
  }

  Future<bool> submitPriceOffer({
    required BookingData booking,
    required int pricePiastres,
    String note = '',
  }) async {
    if (pricePiastres <= 0) {
      emit(
        state.copyWith(
          errorMessage: 'يرجى إدخال مبلغ عرض سعر صحيح.',
          hasConflict: false,
        ),
      );
      return false;
    }

    return _runMutation(() async {
      final updated = await _repository.submitPriceOffer(
        bookingId: booking.id,
        expectedVersion: booking.version,
        pricePiastres: pricePiastres,
        note: note,
      );
      _replaceBooking(updated);
    });
  }

  Future<bool> proposeAppointment({
    required BookingData booking,
    required String scheduledAt,
    String note = '',
  }) async {
    if (scheduledAt.trim().isEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'يرجى تحديد موعد مقترح.',
          hasConflict: false,
        ),
      );
      return false;
    }

    return _runMutation(() async {
      final updated = await _repository.proposeAppointment(
        bookingId: booking.id,
        expectedVersion: booking.version,
        scheduledAt: scheduledAt,
        note: note,
      );
      _replaceBooking(updated);
    });
  }

  Future<bool> requestClarification({
    required BookingData booking,
    required String prompt,
  }) async {
    if (prompt.trim().isEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'يرجى كتابة نص طلب التوضيح.',
          hasConflict: false,
        ),
      );
      return false;
    }

    return _runMutation(() async {
      final updated = await _repository.requestClarification(
        bookingId: booking.id,
        expectedVersion: booking.version,
        prompt: prompt,
      );
      _replaceBooking(updated);
    });
  }

  Future<bool> replyClarification({
    required BookingData booking,
    required String reply,
  }) async {
    if (reply.trim().isEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'يرجى كتابة رد التوضيح.',
          hasConflict: false,
        ),
      );
      return false;
    }

    return _runMutation(() async {
      final updated = await _repository.replyClarification(
        bookingId: booking.id,
        expectedVersion: booking.version,
        reply: reply,
      );
      _replaceBooking(updated);
    });
  }

  Future<bool> rejectBooking({
    required BookingData booking,
    required String reason,
    String details = '',
  }) async {
    if (reason.trim().isEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'يرجى اختيار سبب الرفض.',
          hasConflict: false,
        ),
      );
      return false;
    }

    return _runMutation(() async {
      final updated = await _repository.rejectBooking(
        bookingId: booking.id,
        expectedVersion: booking.version,
        reason: reason,
        details: details,
      );
      _replaceBooking(updated);
    });
  }

  Future<bool> cancelBooking({
    required BookingData booking,
    required String reason,
    String details = '',
  }) async {
    if (reason.trim().isEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'يرجى اختيار سبب الإلغاء.',
          hasConflict: false,
        ),
      );
      return false;
    }

    return _runMutation(() async {
      final updated = await _repository.cancelBooking(
        bookingId: booking.id,
        expectedVersion: booking.version,
        reason: reason,
        details: details,
      );
      _replaceBooking(updated);
    });
  }

  Future<bool> updateExecutionStatus({
    required BookingData booking,
    required String nextStatus,
  }) async {
    if (nextStatus.trim().isEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'يرجى تحديد حالة التنفيذ.',
          hasConflict: false,
        ),
      );
      return false;
    }

    return _runMutation(() async {
      final updated = await _repository.updateExecutionStatus(
        bookingId: booking.id,
        expectedVersion: booking.version,
        nextStatus: nextStatus,
      );
      _replaceBooking(updated);
    });
  }

  Future<bool> _runMutation(Future<void> Function() action) async {
    emit(state.copyWith(isSubmitting: true, clearError: true, hasConflict: false));
    try {
      await action();
      emit(state.copyWith(isSubmitting: false, hasConflict: false));
      return true;
    } catch (error) {
      final conflict = _isConflict(error);
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: _messageFor(error),
          hasConflict: conflict,
        ),
      );
      if (conflict) {
        await _refreshSilently();
      }
      return false;
    }
  }

  Future<void> _refreshSilently() async {
    try {
      final items = await _repository.loadBookings();
      emit(state.copyWith(bookings: items));
    } catch (_) {
      // نبقي رسالة التعارض الظاهرة للمستخدم ليراجعها.
    }
  }

  void _replaceBooking(BookingData updated) {
    final index = state.bookings.indexWhere((item) => item.id == updated.id);
    if (index == -1) {
      emit(state.copyWith(bookings: [updated, ...state.bookings]));
      return;
    }
    final next = List<BookingData>.from(state.bookings);
    next[index] = updated;
    emit(state.copyWith(bookings: next));
  }

  bool _isConflict(Object error) {
    if (error is ApiException) {
      return error.statusCode == 409;
    }
    return false;
  }

  String _messageFor(Object error) {
    if (error is ApiException) {
      if (error.isUnauthorized) {
        return 'انتهت الجلسة. سجلي الدخول ثم أعيدي المحاولة.';
      }
      if (error.isForbidden) {
        return 'الحساب الحالي غير مسموح له بإدارة الحجوزات.';
      }
      if (error.statusCode == 409) {
        return 'تم تحديث الحجز من جهة أخرى (تعارض نسخة). تم تحديث البيانات، راجعيها ثم أعيدي المحاولة.';
      }
      return error.message;
    }
    return 'تعذر إتمام العملية الآن. حاولي مرة أخرى.';
  }
}
