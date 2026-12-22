import 'dart:async';

import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/core/network/api_models.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_models.dart';
import 'package:fe_alkhedma/features/reviews/application/review_cubit.dart';
import 'package:fe_alkhedma/features/reviews/data/review_draft_persistence.dart';
import 'package:fe_alkhedma/features/reviews/domain/review_draft.dart';
import 'package:fe_alkhedma/features/reviews/domain/review_models.dart';
import 'package:fe_alkhedma/features/reviews/domain/review_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fe_alkhedma/features/reviews/presentation/review_screens.dart';

void main() {
  testWidgets('waits for storage before creating the review form', (
    tester,
  ) async {
    final ready = Completer<ReviewDraftPersistence>();
    final drafts = _FakeReviewDraftPersistence();
    final repository = _FakeReviewRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewDraftGate<ReviewDraftPersistence>(
          future: ready.future,
          builder: (persistence) => ProviderReplyScreen(
            repository: repository,
            reviewId: 'review-1',
            customerName: 'Customer',
            ownerUid: 'test-owner',
            draftPersistence: persistence,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(ReviewFormScreen), findsNothing);
    ready.complete(drafts);
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(ReviewFormScreen));
    context.read<ReviewCubit>().updateReplyText('reply');
    await tester.pumpAndSettle();
    expect(drafts.draft?.replyText, 'reply');
  });

  testWidgets('storage failure does not mount an unprotected form', (
    tester,
  ) async {
    final ready = Completer<ReviewDraftPersistence>();
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewDraftGate<ReviewDraftPersistence>(
          future: ready.future,
          builder: (_) => const Text('unsafe form'),
        ),
      ),
    );
    ready.completeError(StateError('storage unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('unsafe form'), findsNothing);
    expect(find.text('تعذر فتح التخزين المحمي للمسودات.'), findsOneWidget);
  });

  for (final sessionChanged in [false, true]) {
    test(
      'does not submit after ${sessionChanged ? 'session switch' : 'close'} during local save',
      () async {
        final drafts = _DelayedReviewDraftPersistence();
        final repository = _FakeReviewRepository();
        var current = true;
        final cubit = ReviewCubit.providerReply(
          repository: repository,
          reviewId: 'review-1',
          draftPersistence: drafts,
          ownerUid: 'test-owner',
          isSessionCurrent: () => current,
        );
        cubit.updateReplyText('reply');
        final pending = cubit.submit();
        if (sessionChanged) {
          current = false;
        } else {
          await cubit.close();
        }
        drafts.ready.complete();
        await pending;
        expect(repository.replyCalls, 0);
        if (sessionChanged) await cubit.close();
      },
    );
  }

  for (final published in <bool?>[null, true, false]) {
    test('expired retry reconciles first; published=$published', () async {
      final drafts = _FakeReviewDraftPersistence();
      final repository = _FakeReviewRepository()..failFirstReply = true;
      var now = DateTime.utc(2026, 12, 20);
      final first = ReviewCubit.providerReply(
        repository: repository,
        reviewId: 'review-1',
        draftPersistence: drafts,
        ownerUid: 'test-owner',
        now: () => now,
      );
      first.updateReplyText('reply');
      await first.submit();
      final oldKey = repository.replyKeys.single;
      expect(drafts.draft?.firstAttemptAt, now);
      await first.close();
      now = now.add(const Duration(hours: 24));
      var checks = 0;
      final second = ReviewCubit.providerReply(
        repository: repository,
        reviewId: 'review-1',
        draftPersistence: drafts,
        ownerUid: 'test-owner',
        now: () => now,
        checkPublication: () async {
          checks++;
          return published;
        },
      );
      await second.loadDraft();
      expect(second.state.requiresReconciliation, isTrue);
      expect(repository.replyCalls, 1);
      second.updateReplyText('edited while expired');
      expect(second.state.replyText, 'reply');
      await second.submit();
      expect(checks, 1);
      expect(repository.replyCalls, 1, reason: 'reconcile must not send');
      if (published == null) {
        expect(drafts.draft?.idempotencyKey, oldKey);
        expect(second.state.requiresReconciliation, isTrue);
      } else if (published) {
        expect(second.state.alreadyPublished, isTrue);
        expect(drafts.draft, isNull);
      } else {
        expect(second.state.requiresReconciliation, isFalse);
        expect(drafts.draft?.firstAttemptAt, isNull);
        await second.submit();
        expect(repository.replyCalls, 2);
        expect(repository.replyKeys.last, isNot(oldKey));
      }
      await second.close();
    });
  }

  test(
    'customer review retries within 24 hours with original key and never auto-sends',
    () async {
      final drafts = _FakeReviewDraftPersistence();
      final repository = _FakeReviewRepository()..failFirstReview = true;
      var now = DateTime.utc(2026, 12, 20);
      ReviewCubit create() => ReviewCubit.customer(
        repository: repository,
        bookingId: 'booking-1',
        bookingStatus: BookingStatus.completed,
        draftPersistence: drafts,
        ownerUid: 'test-owner',
        now: () => now,
      );
      final first = create();
      first.selectRating(5);
      await first.submit();
      final original = repository.reviewKeys.single;
      await first.close();
      now = now.add(const Duration(hours: 23, minutes: 59));
      final restored = create();
      await restored.loadDraft();
      expect(repository.reviewCalls, 1);
      await restored.submit();
      expect(repository.reviewKeys, [original, original]);
      await restored.close();
    },
  );

  test('failed draft load prevents a submission', () async {
    final drafts = _FakeReviewDraftPersistence()..failLoad = true;
    final repository = _FakeReviewRepository();
    final cubit = ReviewCubit.providerReply(
      repository: repository,
      reviewId: 'review-1',
      draftPersistence: drafts,
      ownerUid: 'test-owner',
    );
    await cubit.loadDraft();
    expect(cubit.state.draftLoadFailed, isTrue);
    cubit.updateReplyText('reply');
    await cubit.submit();
    expect(repository.replyCalls, 0);
    await cubit.close();
  });

  test(
    'restored review draft retries with the key sent before restart',
    () async {
      final drafts = _FakeReviewDraftPersistence();
      final repository = _FakeReviewRepository()..failFirstReview = true;
      final first = ReviewCubit.customer(
        repository: repository,
        bookingId: 'booking-1',
        bookingStatus: BookingStatus.completed,
        draftPersistence: drafts,
        ownerUid: 'test-owner',
      );
      first.selectRating(4);
      first.updateComment('  خدمة جيدة  ');
      await first.submit();
      final sentKey = repository.reviewKeys.single;
      expect(drafts.draft!.idempotencyKey, sentKey);
      await first.close();

      final restored = ReviewCubit.customer(
        repository: repository,
        bookingId: 'booking-1',
        bookingStatus: BookingStatus.completed,
        draftPersistence: drafts,
        ownerUid: 'test-owner',
      );
      await restored.loadDraft();
      await restored.submit();
      expect(repository.reviewKeys, [sentKey, sentKey]);
      expect(restored.state.isPublished, isTrue);
      expect(drafts.draft, isNull);
      await restored.close();
    },
  );

  test('restored reply retries with the same key', () async {
    final drafts = _FakeReviewDraftPersistence();
    final repository = _FakeReviewRepository()..failFirstReply = true;
    final first = ReviewCubit.providerReply(
      repository: repository,
      reviewId: 'review-1',
      draftPersistence: drafts,
      ownerUid: 'test-owner',
    );
    first.updateReplyText('  شكرًا  ');
    await first.submit();
    final sentKey = repository.replyKeys.single;
    await first.close();

    final restored = ReviewCubit.providerReply(
      repository: repository,
      reviewId: 'review-1',
      draftPersistence: drafts,
      ownerUid: 'test-owner',
    );
    await restored.loadDraft();
    await restored.submit();
    expect(repository.replyKeys, [sentKey, sentKey]);
    expect(restored.state.isPublished, isTrue);
    await restored.close();
  });

  test('restored reply keeps its key until its payload changes', () async {
    final drafts = _FakeReviewDraftPersistence();
    final repository = _FakeReviewRepository()..failFirstReply = true;
    final first = ReviewCubit.providerReply(
      repository: repository,
      reviewId: 'review-1',
      draftPersistence: drafts,
      ownerUid: 'test-owner',
    );
    first.updateReplyText('شكرًا');
    await first.submit();
    final sentKey = repository.replyKeys.single;
    expect(drafts.draft!.idempotencyKey, sentKey);
    await first.close();

    final restored = ReviewCubit.providerReply(
      repository: repository,
      reviewId: 'review-1',
      draftPersistence: drafts,
      ownerUid: 'test-owner',
    );
    await restored.loadDraft();
    restored.updateReplyText('رد جديد');
    await restored.submit();
    expect(repository.replyKeys, hasLength(2));
    expect(repository.replyKeys.last, isNot(sentKey));
    expect(restored.state.isPublished, isTrue);
    await restored.close();
  });

  test('does not send a draft when its request key cannot be saved', () async {
    final drafts = _FakeReviewDraftPersistence()..failSave = true;
    final repository = _FakeReviewRepository();
    final cubit = ReviewCubit.customer(
      repository: repository,
      bookingId: 'booking-1',
      bookingStatus: BookingStatus.completed,
      draftPersistence: drafts,
      ownerUid: 'test-owner',
    );
    cubit.selectRating(5);
    await cubit.submit();
    expect(repository.reviewCalls, 0);
    expect(cubit.state.isSubmitting, isFalse);
    expect(cubit.state.errorMessage, contains('تعذر حفظ المسودة'));
    await cubit.close();
  });

  test(
    'a local cleanup failure does not report a confirmed reply as failed',
    () async {
      final drafts = _FakeReviewDraftPersistence()..failDelete = true;
      final repository = _FakeReviewRepository();
      final cubit = ReviewCubit.providerReply(
        repository: repository,
        reviewId: 'review-1',
        draftPersistence: drafts,
        ownerUid: 'test-owner',
      );
      cubit.updateReplyText('شكرًا');
      await cubit.submit();
      expect(repository.replyCalls, 1);
      expect(cubit.state.isPublished, isTrue);
      expect(cubit.state.errorMessage, isNull);
      await cubit.close();
    },
  );
  for (final isReply in [false, true]) {
    for (final succeeds in [false, true]) {
      test(
        'closing during ${isReply ? 'reply' : 'review'} submission (success=$succeeds) is safe',
        () async {
          final repository = _DelayedReviewRepository();
          final cubit = isReply
              ? ReviewCubit.providerReply(
                  repository: repository,
                  reviewId: 'review-1',
                )
              : ReviewCubit.customer(
                  repository: repository,
                  bookingId: 'booking-1',
                  bookingStatus: BookingStatus.completed,
                );
          if (isReply) {
            cubit.updateReplyText('شكرًا');
          } else {
            cubit.selectRating(5);
          }
          final pending = cubit.submit();
          if (isReply) {
            cubit.updateReplyText('changed during submit');
            expect(cubit.state.replyText, 'شكرًا');
          } else {
            cubit.selectRating(1);
            expect(cubit.state.rating, 5);
          }
          await repository.started.future;
          await cubit.close();
          if (succeeds) {
            repository.result.complete(_review(withReply: isReply));
          } else {
            repository.result.completeError(
              const ApiException(
                message: 'Network failure',
                isNetworkError: true,
              ),
            );
          }
          await expectLater(pending, completes);
        },
      );
    }
  }

  group('ReviewCubit customer flow', () {
    test('blocks publication before Completed', () async {
      final repository = _FakeReviewRepository();
      final cubit = ReviewCubit.customer(
        repository: repository,
        bookingId: 'booking-1',
        bookingStatus: BookingStatus.accepted,
      );

      cubit.selectRating(5);
      await cubit.submit();

      expect(repository.reviewCalls, 0);
      expect(cubit.state.errorMessage, 'المراجعة متاحة بعد إتمام الحجز فقط.');
      await cubit.close();
    });

    test('validates rating and the 1000-character comment limit', () async {
      final repository = _FakeReviewRepository();
      final cubit = ReviewCubit.customer(
        repository: repository,
        bookingId: 'booking-1',
        bookingStatus: BookingStatus.completed,
      );

      cubit.updateComment('أ' * 1001);
      await cubit.submit();

      expect(repository.reviewCalls, 0);
      expect(
        cubit.state.fieldErrors.keys,
        containsAll(<String>['rating', 'comment']),
      );
      expect(cubit.state.errorMessage, 'راجعي البيانات المدخلة قبل الإرسال.');
      await cubit.close();
    });

    test(
      'publishes a completed booking review and becomes immutable',
      () async {
        final repository = _FakeReviewRepository();
        final cubit = ReviewCubit.customer(
          repository: repository,
          bookingId: 'booking-1',
          bookingStatus: BookingStatus.completed,
        );

        cubit.selectRating(5);
        cubit.updateComment('خدمة ممتازة');
        await cubit.submit();

        expect(cubit.state.isPublished, isTrue);
        expect(repository.reviewCalls, 1);
        expect(repository.lastRating, 5);
        expect(repository.lastComment, 'خدمة ممتازة');

        cubit.selectRating(1);
        cubit.updateComment('تعديل غير مسموح');
        await cubit.submit();

        expect(cubit.state.rating, 5);
        expect(cubit.state.comment, 'خدمة ممتازة');
        expect(repository.reviewCalls, 1);
        await cubit.close();
      },
    );

    test('reuses the idempotency key for an explicit retry', () async {
      final repository = _FakeReviewRepository()..failFirstReview = true;
      final cubit = ReviewCubit.customer(
        repository: repository,
        bookingId: 'booking-1',
        bookingStatus: BookingStatus.completed,
      );
      cubit.selectRating(4);

      await cubit.submit();
      expect(cubit.state.isPublished, isFalse);
      expect(repository.reviewCalls, 1);

      await cubit.retry();
      expect(cubit.state.isPublished, isTrue);
      expect(repository.reviewCalls, 2);
      expect(repository.reviewKeys[0], repository.reviewKeys[1]);
      await cubit.close();
    });

    test(
      'generates a new key when the review payload changes after failure',
      () async {
        final repository = _FakeReviewRepository()..failFirstReview = true;
        final cubit = ReviewCubit.customer(
          repository: repository,
          bookingId: 'booking-1',
          bookingStatus: BookingStatus.completed,
        );
        cubit.selectRating(4);

        await cubit.submit();
        final firstKey = repository.reviewKeys.single;
        cubit.updateComment('تغيير بعد فشل الإرسال');

        await cubit.retry();

        expect(cubit.state.isPublished, isTrue);
        expect(repository.reviewKeys, hasLength(2));
        expect(repository.reviewKeys[1], isNot(firstKey));
        expect(repository.lastComment, 'تغيير بعد فشل الإرسال');
        await cubit.close();
      },
    );

    test(
      'shows duplicate publication as a conflict without retrying',
      () async {
        final repository = _FakeReviewRepository()..duplicateReview = true;
        final cubit = ReviewCubit.customer(
          repository: repository,
          bookingId: 'booking-1',
          bookingStatus: BookingStatus.completed,
        );
        cubit.selectRating(3);

        await cubit.submit();

        expect(cubit.state.isPublished, isFalse);
        expect(cubit.state.alreadyPublished, isTrue);
        expect(
          cubit.state.errorMessage,
          'تم إرسال هذه المراجعة أو الرد من قبل.',
        );
        expect(repository.reviewCalls, 1);

        // A duplicate is terminal: resubmitting must not hit the API again.
        cubit.selectRating(5);
        await cubit.submit();
        expect(cubit.state.rating, 3);
        expect(repository.reviewCalls, 1);
        await cubit.close();
      },
    );
  });

  group('ReviewCubit provider reply flow', () {
    test('validates, publishes and then locks a provider reply', () async {
      final repository = _FakeReviewRepository();
      final cubit = ReviewCubit.providerReply(
        repository: repository,
        reviewId: 'review-1',
      );

      cubit.updateReplyText('شكرًا لتقييمك');
      await cubit.submit();

      expect(cubit.state.isPublished, isTrue);
      expect(repository.replyCalls, 1);
      expect(repository.lastReply, 'شكرًا لتقييمك');

      cubit.updateReplyText('تعديل غير مسموح');
      await cubit.submit();
      expect(cubit.state.replyText, 'شكرًا لتقييمك');
      expect(repository.replyCalls, 1);
      await cubit.close();
    });

    test('rejects an empty or over-limit reply before the API call', () async {
      final repository = _FakeReviewRepository();
      final cubit = ReviewCubit.providerReply(
        repository: repository,
        reviewId: 'review-1',
      );

      await cubit.submit();
      expect(repository.replyCalls, 0);
      expect(cubit.state.fieldErrors['text'], isNotNull);

      cubit.updateReplyText('أ' * 1001);
      await cubit.submit();
      expect(repository.replyCalls, 0);
      expect(cubit.state.fieldErrors['text'], isNotNull);
      await cubit.close();
    });

    test('existing reply is presented as immutable', () async {
      final repository = _FakeReviewRepository();
      final cubit = ReviewCubit.providerReply(
        repository: repository,
        reviewId: 'review-1',
        existingReview: _review(withReply: true),
      );

      expect(cubit.state.isPublished, isTrue);
      cubit.updateReplyText('تعديل غير مسموح');
      await cubit.submit();

      expect(cubit.state.replyText, 'شكرًا');
      expect(repository.replyCalls, 0);
      await cubit.close();
    });

    test(
      'ambiguous reply conflict retains the draft and key for review',
      () async {
        final repository = _FakeReviewRepository()..duplicateReply = true;
        final cubit = ReviewCubit.providerReply(
          repository: repository,
          reviewId: 'review-1',
        );
        cubit.updateReplyText('شكرًا لتقييمك');

        await cubit.submit();

        expect(cubit.state.isPublished, isFalse);
        expect(cubit.state.alreadyPublished, isFalse);
        expect(cubit.state.errorMessage, contains('تعذر تأكيد الإرسال'));
        expect(repository.replyCalls, 1);

        expect(cubit.state.replyText, 'شكرًا لتقييمك');
        repository.duplicateReply = false;
        await cubit.submit();
        expect(cubit.state.replyText, 'شكرًا لتقييمك');
        expect(cubit.state.isPublished, isTrue);
        expect(repository.replyCalls, 2);
        expect(repository.replyKeys[1], repository.replyKeys[0]);
        await cubit.close();
      },
    );

    test(
      'generates a new key when the reply payload changes after failure',
      () async {
        final repository = _FakeReviewRepository()..failFirstReply = true;
        final cubit = ReviewCubit.providerReply(
          repository: repository,
          reviewId: 'review-1',
        );
        cubit.updateReplyText('الرد الأول');

        await cubit.submit();
        final firstKey = repository.replyKeys.single;
        cubit.updateReplyText('الرد المعدل');

        await cubit.retry();

        expect(cubit.state.isPublished, isTrue);
        expect(repository.replyKeys, hasLength(2));
        expect(repository.replyKeys[1], isNot(firstKey));
        expect(repository.lastReply, 'الرد المعدل');
        await cubit.close();
      },
    );
  });
}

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

class _FakeReviewDraftPersistence implements ReviewDraftPersistence {
  ReviewDraft? draft;
  bool failSave = false;
  bool failLoad = false;
  bool failDelete = false;

  @override
  Future<ReviewDraft?> load({
    required String ownerUid,
    required String targetId,
    required bool isReply,
  }) async {
    if (failLoad) throw StateError('load failed');
    return draft;
  }

  @override
  Future<void> save({
    required String ownerUid,
    required String targetId,
    required bool isReply,
    required ReviewDraft draft,
  }) async {
    if (failSave) throw StateError('save failed');
    this.draft = draft;
  }

  @override
  Future<void> delete({
    required String ownerUid,
    required String draftId,
  }) async {
    if (failDelete) throw StateError('delete failed');
    draft = null;
  }
}

class _FakeReviewRepository implements ReviewRepository {
  int reviewCalls = 0;
  int replyCalls = 0;
  bool failFirstReview = false;
  bool failFirstReply = false;
  bool duplicateReview = false;
  bool duplicateReply = false;
  final reviewKeys = <String>[];
  final replyKeys = <String>[];
  int? lastRating;
  String? lastComment;
  String? lastReply;

  @override
  Future<Review> submitReview({
    required String bookingId,
    required int rating,
    required String? comment,
    required String idempotencyKey,
  }) async {
    reviewCalls++;
    reviewKeys.add(idempotencyKey);
    lastRating = rating;
    lastComment = comment;
    if (duplicateReview) {
      throw const ApiException(
        message: 'Duplicate review',
        statusCode: 409,
        code: 'DUPLICATE_REVIEW',
      );
    }
    if (failFirstReview && reviewCalls == 1) {
      throw const ApiException(
        message: 'Network failure',
        isNetworkError: true,
      );
    }
    return _review();
  }

  @override
  Future<Review> submitProviderReply({
    required String reviewId,
    required String text,
    required String idempotencyKey,
  }) async {
    replyCalls++;
    replyKeys.add(idempotencyKey);
    lastReply = text;
    if (duplicateReply) {
      throw const ApiException(
        message: 'Reply already exists',
        statusCode: 409,
        code: 'STATE_CONFLICT',
      );
    }
    if (failFirstReply && replyCalls == 1) {
      throw const ApiException(
        message: 'Network failure',
        isNetworkError: true,
      );
    }
    return _review(withReply: true);
  }

  @override
  Future<PaginatedResponse<Review>> listProviderReviews({
    required String providerId,
    String? cursor,
    int limit = 20,
  }) async => PaginatedResponse<Review>(items: [_review()], hasMore: false);
}

class _DelayedReviewRepository extends _FakeReviewRepository {
  final result = Completer<Review>();
  final started = Completer<void>();
  @override
  Future<Review> submitReview({
    required String bookingId,
    required int rating,
    required String? comment,
    required String idempotencyKey,
  }) {
    started.complete();
    return result.future;
  }

  @override
  Future<Review> submitProviderReply({
    required String reviewId,
    required String text,
    required String idempotencyKey,
  }) {
    started.complete();
    return result.future;
  }
}

class _DelayedReviewDraftPersistence extends _FakeReviewDraftPersistence {
  final ready = Completer<void>();
  @override
  Future<void> save({
    required String ownerUid,
    required String targetId,
    required bool isReply,
    required ReviewDraft draft,
  }) async {
    await ready.future;
    await super.save(
      ownerUid: ownerUid,
      targetId: targetId,
      isReply: isReply,
      draft: draft,
    );
  }
}
