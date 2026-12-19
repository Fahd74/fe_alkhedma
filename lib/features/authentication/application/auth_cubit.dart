import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/firebase_app_configuration.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/network/api_models.dart';
import '../data/auth_repository.dart';
import '../domain/auth_models.dart';
import 'auth_notification_lifecycle.dart';

class AuthState {
  const AuthState({
    this.isLoading = false,
    this.isCheckingSession = false,
    this.sessionCheckFailed = false,
    this.account,
    this.errorMessage,
    this.notice,
    this.registrationChallengeSent = false,
    this.passwordResetChallengeSent = false,
  });

  final bool isLoading;
  final bool isCheckingSession;
  final bool sessionCheckFailed;
  final AuthAccount? account;
  final String? errorMessage;
  final String? notice;
  final bool registrationChallengeSent;
  final bool passwordResetChallengeSent;

  AuthState copyWith({
    bool? isLoading,
    bool? isCheckingSession,
    bool? sessionCheckFailed,
    AuthAccount? account,
    bool clearAccount = false,
    String? errorMessage,
    bool clearError = false,
    String? notice,
    bool clearNotice = false,
    bool? registrationChallengeSent,
    bool? passwordResetChallengeSent,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isCheckingSession: isCheckingSession ?? this.isCheckingSession,
      sessionCheckFailed: sessionCheckFailed ?? this.sessionCheckFailed,
      account: clearAccount ? null : account ?? this.account,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      notice: clearNotice ? null : notice ?? this.notice,
      registrationChallengeSent:
          registrationChallengeSent ?? this.registrationChallengeSent,
      passwordResetChallengeSent:
          passwordResetChallengeSent ?? this.passwordResetChallengeSent,
    );
  }
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(
    this._repository, {
    AuthNotificationLifecycle? notificationLifecycle,
  }) : _notificationLifecycle = notificationLifecycle,
       super(const AuthState());

  final AuthOperations _repository;
  AuthNotificationLifecycle? _notificationLifecycle;
  Future<void>? _sessionRestoreRequest;
  RegistrationDraft? _registrationDraft;
  String? _registrationIdempotencyKey;
  String? _registrationOperationCode;
  String? _passwordResetEmail;
  String? _passwordResetIdempotencyKey;
  String? _passwordResetOperationPayload;

  bool get hasRegistrationDraft => _registrationDraft != null;
  bool get hasPasswordResetChallenge => _passwordResetEmail != null;
  String? get registrationEmail => _registrationDraft?.email;

  void attachNotificationLifecycle(AuthNotificationLifecycle lifecycle) {
    _notificationLifecycle = lifecycle;
  }

  Future<void> restoreSession() {
    if (state.account != null) return Future<void>.value();
    final pendingRequest = _sessionRestoreRequest;
    if (pendingRequest != null) return pendingRequest;
    if (state.isCheckingSession) return Future<void>.value();
    final request = _restoreSession();
    _sessionRestoreRequest = request;
    return request.whenComplete(() {
      if (identical(_sessionRestoreRequest, request)) {
        _sessionRestoreRequest = null;
      }
    });
  }

  Future<void> _restoreSession() async {
    emit(
      state.copyWith(
        isCheckingSession: true,
        sessionCheckFailed: false,
        clearError: true,
      ),
    );
    try {
      final account = await _repository.restoreSession();
      emit(
        state.copyWith(
          isCheckingSession: false,
          account: account,
          clearAccount: account == null,
          clearError: true,
        ),
      );
      if (account != null) await _notifyLoginCompleted();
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
      emit(
        state.copyWith(
          isLoading: false,
          sessionCheckFailed: false,
          account: account,
          clearError: true,
        ),
      );
      await _notifyLoginCompleted();
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _messageFor(error)));
    }
  }

  Future<void> startRegistration(RegistrationDraft draft) async {
    emit(
      state.copyWith(
        isLoading: true,
        registrationChallengeSent: false,
        clearError: true,
        clearNotice: true,
      ),
    );
    try {
      await _repository.startRegistration(draft);
      _registrationDraft = draft;
      _registrationIdempotencyKey = null;
      _registrationOperationCode = null;
      emit(
        state.copyWith(
          isLoading: false,
          registrationChallengeSent: true,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _messageFor(error)));
    }
  }

  Future<void> resendRegistrationCode() async {
    final draft = _registrationDraft;
    if (draft == null || state.isLoading) return;
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await _repository.resendRegistrationOtp(draft.email);
      _registrationIdempotencyKey = null;
      _registrationOperationCode = null;
      emit(
        state.copyWith(
          isLoading: false,
          registrationChallengeSent: true,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _messageFor(error)));
    }
  }

  Future<void> verifyRegistrationCode(String code) async {
    final draft = _registrationDraft;
    if (draft == null || state.isLoading) return;
    if (_registrationOperationCode != code) {
      _registrationOperationCode = code;
      _registrationIdempotencyKey = RequestOptions.generateIdempotencyKey();
    }
    final key = _registrationIdempotencyKey!;
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final account = await _repository.verifyRegistration(draft, code, key);
      _clearRegistration();
      emit(
        state.copyWith(
          isLoading: false,
          sessionCheckFailed: false,
          account: account,
          registrationChallengeSent: false,
          clearError: true,
        ),
      );
      await _notifyLoginCompleted();
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _messageFor(error)));
    }
  }

  Future<void> cancelRegistration() async {
    final hadDraft = _registrationDraft != null;
    _clearRegistration();
    if (hadDraft) await _repositorySignOut();
    emit(
      state.copyWith(
        isLoading: false,
        registrationChallengeSent: false,
        clearAccount: true,
        clearError: true,
      ),
    );
  }

  Future<void> expireRegistrationChallenge() => cancelRegistration();

  Future<void> requestPasswordResetCode(String email) async {
    emit(
      state.copyWith(
        isLoading: true,
        passwordResetChallengeSent: false,
        clearError: true,
        clearNotice: true,
      ),
    );
    try {
      await _repository.requestPasswordResetOtp(email);
      _passwordResetEmail = email.trim().toLowerCase();
      _passwordResetIdempotencyKey = null;
      _passwordResetOperationPayload = null;
      emit(
        state.copyWith(
          isLoading: false,
          passwordResetChallengeSent: true,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _messageFor(error)));
    }
  }

  Future<void> resendPasswordResetCode() async {
    final email = _passwordResetEmail;
    if (email == null || state.isLoading) return;
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await _repository.resendPasswordResetOtp(email);
      _passwordResetIdempotencyKey = null;
      _passwordResetOperationPayload = null;
      emit(
        state.copyWith(
          isLoading: false,
          passwordResetChallengeSent: true,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _messageFor(error)));
    }
  }

  Future<void> completePasswordReset({
    required String code,
    required String newPassword,
  }) async {
    final email = _passwordResetEmail;
    if (email == null || state.isLoading) return;
    final operationPayload = '$code\u0000$newPassword';
    if (_passwordResetOperationPayload != operationPayload) {
      _passwordResetOperationPayload = operationPayload;
      _passwordResetIdempotencyKey = RequestOptions.generateIdempotencyKey();
    }
    final key = _passwordResetIdempotencyKey!;
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await _repository.resetPassword(
        email: email,
        code: code,
        newPassword: newPassword,
        idempotencyKey: key,
      );
      _passwordResetEmail = null;
      _passwordResetIdempotencyKey = null;
      _passwordResetOperationPayload = null;
      emit(
        state.copyWith(
          isLoading: false,
          passwordResetChallengeSent: false,
          notice: 'تم تغيير كلمة المرور. يمكنك تسجيل الدخول الآن.',
          clearError: true,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _messageFor(error)));
    }
  }

  Future<void> cancelPasswordReset() async {
    _passwordResetEmail = null;
    _passwordResetIdempotencyKey = null;
    _passwordResetOperationPayload = null;
    emit(
      state.copyWith(
        isLoading: false,
        passwordResetChallengeSent: false,
        clearError: true,
      ),
    );
  }

  Future<void> signOut() async {
    await _notifyLogoutCompleted();
    await _repositorySignOut();
    _clearRegistration();
    _passwordResetEmail = null;
    _passwordResetIdempotencyKey = null;
    _passwordResetOperationPayload = null;
    emit(
      const AuthState(
        registrationChallengeSent: false,
        passwordResetChallengeSent: false,
      ),
    );
  }

  Future<void> _repositorySignOut() async {
    try {
      await _repository.signOut();
    } catch (_) {
      // The public route remains locked even if Firebase sign-out is unavailable.
    }
  }

  Future<void> _notifyLoginCompleted() async {
    try {
      await _notificationLifecycle?.onLoginCompleted();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'notification login integration',
        ),
      );
    }
  }

  Future<void> _notifyLogoutCompleted() async {
    try {
      await _notificationLifecycle?.onLogoutCompleted();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'notification logout integration',
        ),
      );
    }
  }

  void _clearRegistration() {
    _registrationDraft = null;
    _registrationIdempotencyKey = null;
    _registrationOperationCode = null;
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
        'ACCOUNT_NOT_READY' =>
          'الحساب غير مكتمل أو لم يتم التحقق من البريد. أكمل التسجيل أولاً.',
        'REGISTRATION_ACCOUNT_EXISTS' => 'تعذر بدء التسجيل. لو كان لديك حساب، سجّل الدخول أو استخدم استعادة كلمة المرور.',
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
        'email-already-in-use' => 'تعذر بدء التسجيل. لو كان لديك حساب، سجّل الدخول أو استخدم استعادة كلمة المرور.',
        'weak-password' => 'كلمة المرور لا تحقق الحد الأدنى المطلوب.',
        'user-disabled' => 'هذا الحساب غير متاح حاليًا.',
        'too-many-requests' => 'محاولات كثيرة. انتظر قليلًا ثم حاول مرة أخرى.',
        'network-request-failed' => 'تحقق من اتصال الإنترنت وحاول مرة أخرى.',
        _ => 'تعذر تسجيل الدخول. حاول مرة أخرى.',
      };
    }
    if (error is ApiException) {
      return switch (error.code) {
        'VALIDATION_ERROR' => 'راجع البيانات المدخلة وحاول مرة أخرى.',
        'RATE_LIMITED' => 'طلبت رموزًا كثيرة. انتظر دقيقة قبل إعادة المحاولة.',
        'UNAUTHENTICATED' => 'انتهت الجلسة. سجّل الدخول مرة أخرى.',
        'FORBIDDEN' => 'هذا الحساب غير مسموح له بفتح التطبيق.',
        'NOT_FOUND' => 'الحساب غير مكتمل. أكمل التسجيل والتحقق من البريد.',
        'STATE_CONFLICT' || 'IDEMPOTENCY_KEY_REUSED' =>
          'الرمز غير صحيح أو انتهت صلاحيته. راجع الرمز أو أعد إرساله.',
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
