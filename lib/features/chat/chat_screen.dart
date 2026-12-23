import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/injection_container.dart';
import '../../core/tokens/app_colors.dart';
import '../../core/tokens/app_spacing.dart';
import '../../core/tokens/app_typography.dart';
import '../../core/widgets/app_state_view.dart';
import '../booking/application/booking_cubit.dart';
import '../booking/application/booking_state.dart';
import '../booking/domain/booking_models.dart';
import '../booking/presentation/booking_status_badge.dart';
import 'chat_cubit.dart';
import 'chat_repository_factory.dart';
import 'domain/chat_message.dart';

class ChatRouteArgs {
  const ChatRouteArgs({
    required this.bookingId,
    required this.ownerUid,
    required this.otherPartyName,
    required this.currentRole,
    required this.bookingStatus,
    this.bookingCubit,
  });

  final String bookingId;
  final String ownerUid;
  final String otherPartyName;
  final ChatSenderRole currentRole;
  final BookingStatus bookingStatus;
  final BookingCubit? bookingCubit;
}

class BookingChatScreen extends StatefulWidget {
  const BookingChatScreen({required this.args, super.key});

  final ChatRouteArgs args;

  @override
  State<BookingChatScreen> createState() => _BookingChatScreenState();
}

class _BookingChatScreenState extends State<BookingChatScreen> {
  late Future<ChatCubit> _cubitFuture;
  StreamSubscription<BookingState>? _bookingSubscription;

  @override
  void initState() {
    super.initState();
    _cubitFuture = _createCubit();
    _bookingSubscription = widget.args.bookingCubit?.stream.listen(
      _onBookingState,
    );
  }

  Future<ChatCubit> _createCubit() async {
    final repository = await sl<ChatRepositoryFactory>().create();
    final cubit = ChatCubit(
      repository: repository,
      ownerUid: widget.args.ownerUid,
      bookingId: widget.args.bookingId,
      bookingStatus: widget.args.bookingStatus,
    );
    await cubit.start();
    return cubit;
  }

  void _onBookingState(BookingState state) {
    final booking = state.selectedBooking;
    if (booking == null || booking.id != widget.args.bookingId) return;
    unawaited(
      _cubitFuture.then((cubit) => cubit.updateBookingStatus(booking.status)),
    );
  }

  @override
  void dispose() {
    _bookingSubscription?.cancel();
    unawaited(
      _cubitFuture.then<void>((cubit) => cubit.close(), onError: (_, _) {}),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ChatCubit>(
    future: _cubitFuture,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          appBar: AppBar(title: const Text('المحادثة')),
          body: AppErrorState(
            message: 'تعذر فتح المحادثة.',
            onRetry: () => setState(() => _cubitFuture = _createCubit()),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Scaffold(body: AppLoadingState());
      }
      return ChatConversationScreen(
        cubit: snapshot.data!,
        otherPartyName: widget.args.otherPartyName,
        currentRole: widget.args.currentRole,
      );
    },
  );
}

class ChatConversationScreen extends StatelessWidget {
  const ChatConversationScreen({
    required this.cubit,
    required this.otherPartyName,
    required this.currentRole,
    super.key,
  });

  final ChatCubit cubit;
  final String otherPartyName;
  final ChatSenderRole currentRole;

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: cubit,
    child: _ChatConversation(
      otherPartyName: otherPartyName,
      currentRole: currentRole,
    ),
  );
}

class _ChatConversation extends StatefulWidget {
  const _ChatConversation({
    required this.otherPartyName,
    required this.currentRole,
  });

  final String otherPartyName;
  final ChatSenderRole currentRole;

  @override
  State<_ChatConversation> createState() => _ChatConversationState();
}

class _ChatConversationState extends State<_ChatConversation> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  /// In the reversed list the oldest messages sit at maxScrollExtent;
  /// approaching it loads the next older page. The cubit guards against
  /// duplicate, offline and exhausted loads, and the footer button covers
  /// the case where the list cannot scroll.
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final cubit = context.read<ChatCubit>();
    // After a failure only the footer's retry button retries; scrolling
    // must not hammer the endpoint automatically.
    if (cubit.state.loadOlderError != null) return;
    if (position.maxScrollExtent - position.pixels <= 240) {
      unawaited(cubit.loadOlderMessages());
    }
  }

  String get otherPartyName => widget.otherPartyName;
  ChatSenderRole get currentRole => widget.currentRole;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bgScreen,
    appBar: AppBar(
      leading: const BackButton(),
      title: BlocBuilder<ChatCubit, ChatState>(
        builder: (context, state) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              otherPartyName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.headingSection,
            ),
            const SizedBox(height: AppSpacing.xs),
            BookingStatusBadge(status: state.bookingStatus),
          ],
        ),
      ),
      centerTitle: true,
      backgroundColor: AppColors.bgSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    body: BlocBuilder<ChatCubit, ChatState>(
      builder: (context, state) => Column(
        children: [
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  state.errorMessage!,
                  style: AppTypography.captionRegular.copyWith(
                    color: AppColors.statusDanger,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          Expanded(child: _messageContent(context, state)),
          if (state.isReadOnly)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              color: AppColors.tintNeutral,
              child: const Text(
                'هذه المحادثة للقراءة فقط.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall,
              ),
            )
          else if (state.isAvailable)
            _Composer(state: state),
        ],
      ),
    ),
  );

  Widget _messageContent(BuildContext context, ChatState state) {
    if (state.isLoading) {
      return const AppLoadingState(label: 'جارٍ تحميل المحادثة');
    }
    if (!state.isAvailable) {
      return AppErrorState(
        message: state.errorMessage ?? 'المحادثة متاحة بعد قبول الحجز فقط.',
        onRetry: context.read<ChatCubit>().retry,
      );
    }
    if (state.isOffline) {
      return const AppEmptyState(
        title: 'المحادثة غير متاحة دون اتصال',
        description: 'اتصل بالإنترنت لعرض الرسائل.',
      );
    }
    if (state.errorMessage != null && state.messages.isEmpty) {
      return AppErrorState(
        message: state.errorMessage!,
        onRetry: context.read<ChatCubit>().retry,
      );
    }
    if (state.messages.isEmpty) {
      return const AppEmptyState(
        title: 'لا توجد رسائل بعد',
        description: 'ابدأ المحادثة بإرسال رسالة.',
      );
    }
    final showLoadOlderFooter =
        !state.isOffline &&
        (state.hasMoreOlder ||
            state.isLoadingOlder ||
            state.loadOlderError != null);
    // Reversed list: index 0 is the newest message at the bottom and the
    // load-older footer is the last index at the top. Older pages append
    // above the viewport, so the scroll position is preserved with no
    // jump or animation.
    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: state.messages.length + (showLoadOlderFooter ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.messages.length) {
          return _LoadOlderFooter(state: state);
        }
        final message = state.messages[index];
        return _MessageBubble(
          key: ValueKey(message.messageId),
          message: message,
          isMine: message.senderRole == currentRole,
        );
      },
    );
  }
}

class _LoadOlderFooter extends StatelessWidget {
  const _LoadOlderFooter({required this.state});

  final ChatState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ChatCubit>();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Center(
        child: switch ((state.isLoadingOlder, state.loadOlderError)) {
          (true, _) => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(
                key: ValueKey('chat-load-older-spinner'),
                strokeWidth: 2,
              ),
            ),
          ),
          (false, final String error) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: AppTypography.captionRegular.copyWith(
                    color: AppColors.statusDanger,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              TextButton(
                key: const ValueKey('chat-load-older-retry'),
                onPressed: cubit.loadOlderMessages,
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
          _ => TextButton(
            key: const ValueKey('chat-load-older-button'),
            onPressed: cubit.loadOlderMessages,
            child: const Text('عرض رسائل أقدم'),
          ),
        },
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMine,
    super.key,
  });

  final ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final time = message.createdAt.toLocal();
    final timeLabel =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: isMine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: isMine ? AppColors.tintBrand : AppColors.bgSurface,
            border: Border.all(
              color: isMine
                  ? AppColors.borderBrandSoft
                  : AppColors.borderDefault,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(message.text, style: AppTypography.bodySmall),
              const SizedBox(height: AppSpacing.xs),
              Text(
                timeLabel,
                style: AppTypography.captionRegular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatefulWidget {
  const _Composer({required this.state});

  final ChatState state;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.state.draftText);
  }

  @override
  void didUpdateWidget(covariant _Composer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.draftText != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.state.draftText,
        selection: TextSelection.collapsed(
          offset: widget.state.draftText.length,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ChatCubit>();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.xs,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Semantics(
                  button: true,
                  label: 'إرسال الرسالة',
                  child: IconButton.filled(
                    tooltip: 'إرسال الرسالة',
                    onPressed:
                        widget.state.isSending ||
                            widget.state.draftText.isEmpty ||
                            widget.state.draftText.length >
                                ChatMessage.maxLength
                        ? null
                        : cubit.sendDraft,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.brandPrimary,
                      foregroundColor: AppColors.textOnBrand,
                      disabledBackgroundColor: AppColors.stateDisabledBrand,
                    ),
                    icon: widget.state.isSending
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textOnBrand,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    maxLength: ChatMessage.maxLength,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.start,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => cubit.sendDraft(),
                    onChanged: cubit.updateDraft,
                    decoration: InputDecoration(
                      hintText: 'اكتب رسالة...',
                      counterText: '',
                      filled: true,
                      fillColor: AppColors.bgSurface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(
                          color: AppColors.borderDefault,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(
                          color: AppColors.borderDefault,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(
                          color: AppColors.borderBrandSoft,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (widget.state.validationMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  widget.state.validationMessage!,
                  style: AppTypography.captionRegular.copyWith(
                    color: AppColors.statusDanger,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
