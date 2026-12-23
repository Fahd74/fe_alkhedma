import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/firebase_app_configuration.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/network/api_models.dart';
import '../../notifications/application/notification_auth_lifecycle_adapter.dart';
import '../../notifications/application/notification_permission_login_adapter.dart';
import '../data/auth_repository.dart';
import '../domain/auth_models.dart';

class AuthState {
  const AuthState({
    this.isLoading = false,
    this.isCheckingSession = false,
    this.sessionCheckFailed = false,
    this.account,
    this.ownerUid,
    this.errorMessage,
    this.notice,
  });

  final bool isLoading;
  final bool isCheckingSession;
  final bool sessionCheckFailed;
  final AuthAccount? account;

  /// Firebase Auth UID used as cache/draft isolation key (`ownerUid`).
  final String? ownerUid;
  final String? errorMessage;
  final String? notice;

  AuthState copyWith({
    bool? isLoading,
    bool? isCheckingSession,
    bool? sessionCheckFailed,
    AuthAccount? account,
    String? ownerUid,
    bool clearAccount = false,
    String? errorMessage,
    bool clearError = false,
    String? notice,
    bool clearNotice = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isCheckingSession: isCheckingSession ?? this.isCheckingSession,
      sessionCheckFailed: sessionCheckFailed ?? this.sessionCheckFailed,
      account: clearAccount ? null : account ?? this.account,
      ownerUid: clearAccount ? null : ownerUid ?? this.ownerUid,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      notice: clearNotice ? null : notice ?? this.notice,
    );
  }
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(
    this._repository, {
    NotificationAuthLifecycleAdapter? notificationLifecycle,
    Future<String?> Function()? currentOwnerUid,
  }) : _notificationLifecycle = notificationLifecycle,
       _currentOwnerUid = currentOwnerUid,
       super(const AuthState());

  final AuthOperations _repository;
  final NotificationAuthLifecycleAdapter? _notificationLifecycle;
  final Future<String?> Function()? _currentOwnerUid;
  RegistrationDraft? _registrationDraft;
  String? _registrationIdempotencyKey;

  Future<void> restoreSession() async {
    if (state.isCheckingSession || state.account != null) return;
    emit(
      state.copyWith(
        isCheckingSession: true,
        sessionCheckFailed: false,
        clearError: true,
      ),
    );
    try {
      final account = await _repository.restoreSession();
      final ownerUid = account == null ? null : await _resolveOwnerUid();
      emit(
        state.copyWith(
          isCheckingSession: false,
          account: account,
          ownerUid: ownerUid,
          clearAccount: account == null,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isCheckingSession: false,
          sessionCheckFailed: true,
          clearAccount: true,
          errorMessage: _messageFor(error),
        ),
      );
    }
  }

  Future<void> signIn(String email, String password) async {
    emit(state.copyWith(isLoading: true, clearError: true, clearNotice: true));
    try {
      final account = await _repository.signIn(email, password);
      if (account == null) {
        throw const AuthRepositoryException('ACCOUNT_NOT_READY');
      }
      final ownerUid = await _resolveOwnerUid();
      emit(
        state.copyWith(
          isLoading: false,
          sessionCheckFailed: false,
          account: account,
          ownerUid: ownerUid,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _messageFor(error)));
    }
  }

  Future<void> register(RegistrationDraft draft) async {
    if (state.isLoading) return;
    if (_registrationDraft?.email != draft.email ||
        _registrationDraft?.role != draft.role ||
        _registrationDraft?.fullName != draft.fullName ||
        _registrationDraft?.phoneNumber != draft.phoneNumber ||
        _registrationDraft?.defaultAddress?.toString() !=
            draft.defaultAddress?.toString()) {
      _registrationDraft = draft;
      _registrationIdempotencyKey = RequestOptions.generateIdempotencyKey();
    }
    final key = _registrationIdempotencyKey!;
    emit(state.copyWith(isLoading: true, clearError: true, clearNotice: true));
    try {
      final account = await _repository.register(draft, key);
      final ownerUid = await _resolveOwnerUid();
      _clearRegistration();
      emit(
        state.copyWith(
          isLoading: false,
          sessionCheckFailed: false,
          account: account,
          ownerUid: ownerUid,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _messageFor(error)));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    emit(state.copyWith(isLoading: true, clearError: true, clearNotice: true));
    try {
      await _repository.sendPasswordResetEmail(email);
      emit(
        state.copyWith(
          isLoading: false,
          notice:
              'تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني إذا كان مسجلًا لدينا.',
          clearError: true,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _messageFor(error)));
    }
  }

  Future<void> signOut() async {
    // Deactivate while Firebase is still signed in so the protected Backend
    // request can authenticate successfully.
    await _notificationLifecycle?.onLogoutCompleted();
    await _repositorySignOut();
    _clearRegistration();
    emit(const AuthState());
  }

  Future<void> _repositorySignOut() async {
    try {
      await _repository.signOut();
    } catch (_) {
      // The public route remains locked even if Firebase sign-out is unavailable.
    }
  }

  Future<void> onAuthenticatedHomeShown({
    required ShowNotificationPermissionExplanation showPermissionExplanation,
  }) async {
    await _notificationLifecycle?.onLoginCompleted(
      showPermissionExplanation: showPermissionExplanation,
    );
  }

  Future<String?> _resolveOwnerUid() async {
    final resolver = _currentOwnerUid;
    if (resolver == null) return null;
    try {
      return await resolver();
    } catch (_) {
      return null;
    }
  }

  void _clearRegistration() {
    _registrationDraft = null;
    _registrationIdempotencyKey = null;
  }

  String _messageFor(Object error) {
    if (error is FirebaseAppConfigurationException ||
        (error is AuthRepositoryException &&
            error.code == 'FIREBASE_NOT_CONFIGURED')) {
      return 'إعداد Firebase غير مكتمل. راجع إعدادات التطبيق.';
    }
    if (error is AuthRepositoryException) {
      return switch (error.code) {
        'API_NOT_CONFIGURED' => 'إعداد الاتصال بالخادم غير مكتمل.',
        'ACCOUNT_NOT_READY' => 'الحساب غير مكتمل. أكمل التسجيل أولاً.',
        'REGISTRATION_ACCOUNT_EXISTS' =>
          'هذا البريد مسجل بالفعل. سجّل الدخول أو استخدم استعادة كلمة المرور.',
        'INVALID_ACCOUNT_RESPONSE' => 'تعذر التحقق من بيانات الحساب.',
        _ => 'تعذر إكمال الطلب. حاول مرة أخرى.',
      };
    }
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'invalid-email' => 'اكتب بريدًا إلكترونيًا صحيحًا.',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
        'email-already-in-use' =>
          'هذا البريد مسجل بالفعل. سجّل الدخول أو استخدم استعادة كلمة المرور.',
        'weak-password' => 'كلمة المرور لا تحقق الحد الأدنى المطلوب.',
        'user-disabled' => 'هذا الحساب غير متاح حاليًا.',
        'too-many-requests' => 'محاولات كثيرة. انتظر قليلًا ثم حاول مرة أخرى.',
        'network-request-failed' => 'تحقق من اتصال الإنترنت وحاول مرة أخرى.',
        _ => 'تعذر تسجيل الدخول. حاول مرة أخرى.',
      };
    }
    if (error is ApiException) {
      if (error.isRateLimited) {
        return 'محاولات كثيرة. انتظر قليلًا ثم حاول مرة أخرى.';
      }
      return switch (error.code) {
        'VALIDATION_ERROR' => 'راجع البيانات المدخلة وحاول مرة أخرى.',
        'UNAUTHENTICATED' => 'انتهت الجلسة. سجّل الدخول مرة أخرى.',
        'FORBIDDEN' => 'هذا الحساب غير مسموح له بفتح التطبيق.',
        'NOT_FOUND' => 'الحساب غير مكتمل. أكمل التسجيل أولاً.',
        'STATE_CONFLICT' || 'IDEMPOTENCY_KEY_REUSED' =>
          'هذا الحساب مسجل بالفعل أو تعذر إكمال الطلب.',
        'SERVICE_UNAVAILABLE' ||
        'INTERNAL_ERROR' => 'الخدمة غير متاحة مؤقتًا. حاول مرة أخرى لاحقًا.',
        _ when error.isNetworkError || error.isTimeout =>
          'تعذر الاتصال بالخادم. تحقق من الإنترنت وحاول مرة أخرى.',
        _ => 'تعذر إكمال الطلب. حاول مرة أخرى.',
      };
    }
    return 'تعذر إكمال الطلب. حاول مرة أخرى.';
  }
}
