import 'package:fe_alkhedma/features/booking/domain/booking_models.dart';
import 'package:fe_alkhedma/core/network/api_models.dart';
import 'package:fe_alkhedma/features/reviews/domain/review_models.dart';
import 'package:fe_alkhedma/features/reviews/domain/review_repository.dart';
import 'package:fe_alkhedma/features/reviews/presentation/review_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('hides the customer form before booking completion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        CustomerReviewScreen(
          repository: _FakeReviewRepository(),
          bookingId: 'booking-1',
          bookingStatus: BookingStatus.accepted,
          providerName: 'مقدم الخدمة',
        ),
      ),
    );

    expect(find.text('المراجعة متاحة بعد إتمام الحجز فقط.'), findsOneWidget);
    expect(find.text('إرسال التقييم'), findsNothing);
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('submits a completed customer review and shows immutable state', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        CustomerReviewScreen(
          repository: _FakeReviewRepository(),
          bookingId: 'booking-1',
          bookingStatus: BookingStatus.completed,
          providerName: 'مقدم الخدمة',
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('review-star-5')));
    await tester.enterText(find.byType(TextFormField), 'خدمة ممتازة');
    await tester.tap(find.text('إرسال التقييم'));
    await tester.pump();

    expect(find.text('تم نشر تقييمك'), findsOneWidget);
    expect(find.text('لا يمكن تعديل المحتوى المنشور أو حذفه.'), findsOneWidget);
    expect(find.text('إرسال التقييم'), findsNothing);
  });

  testWidgets('renders an existing provider reply without edit controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        ProviderReplyScreen(
          repository: _FakeReviewRepository(),
          reviewId: 'review-1',
          customerName: 'العميلة',
          existingReview: _review(withReply: true),
        ),
      ),
    );

    expect(find.text('تم نشر ردك'), findsOneWidget);
    expect(find.text('لا يمكن تعديل المحتوى المنشور أو حذفه.'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('إرسال الرد'), findsNothing);
  });
}

Widget _app(Widget child) => MaterialApp(
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

Review _review({bool withReply = false}) => Review(
  reviewId: 'review-1',
  bookingId: 'booking-1',
  providerId: 'provider-1',
  customerDisplayName: 'عميلة',
  rating: 5,
  comment: 'رائع',
  createdAt: DateTime.utc(2026, 12, 18),
  reply: withReply
      ? ProviderReply(text: 'شكرًا', createdAt: DateTime.utc(2026, 12, 18))
      : null,
);

class _FakeReviewRepository implements ReviewRepository {
  @override
  Future<Review> submitReview({
    required String bookingId,
    required int rating,
    required String? comment,
    required String idempotencyKey,
  }) async => _review();

  @override
  Future<Review> submitProviderReply({
    required String reviewId,
    required String text,
    required String idempotencyKey,
  }) async => _review(withReply: true);

  @override
  Future<PaginatedResponse<Review>> listProviderReviews({
    required String providerId,
    String? cursor,
    int limit = 20,
  }) async => throw UnimplementedError();
}
