import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/firebase_app_configuration.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/network/api_models.dart';
import '../domain/auth_models.dart';

abstract interface class AuthIdentityProvider {
  Future<void> createAccount(String email, String password);
  Future<void> signIn(String email, String password);
  Future<void> signOut();
  Future<String?> get currentEmail;
  Future<String?> getIdToken({bool forceRefresh = false});
}

class FirebaseAuthIdentityProvider implements AuthIdentityProvider {
  Future<void> _ensureInitialized() =>
      FirebaseAppConfiguration.ensureInitialized();

  @override
  Future<void> createAccount(String email, String password) async {
    await _ensureInitialized();
    await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _ensureInitialized();
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<void> signOut() async {
    if (!FirebaseAppConfiguration.isConfigured) return;
    await _ensureInitialized();
    await FirebaseAuth.instance.signOut();
  }

  @override
  Future<String?> get currentEmail async {
    await _ensureInitialized();
    return FirebaseAuth.instance.currentUser?.email?.toLowerCase();
  }

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async {
    await _ensureInitialized();
    return FirebaseAuth.instance.currentUser?.getIdToken(forceRefresh);
  }
}

abstract interface class AuthOperations {
  Future<void> signOut();
  Future<AuthAccount?> restoreSession();
  Future<AuthAccount?> signIn(String email, String password);
  Future<void> startRegistration(RegistrationDraft draft);
  Future<void> resendRegistrationOtp(String email);
  Future<AuthAccount> verifyRegistration(
    RegistrationDraft draft,
    String code,
    String idempotencyKey,
  );
  Future<void> requestPasswordResetOtp(String email);
  Future<void> resendPasswordResetOtp(String email);
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
    required String idempotencyKey,
  });
}

class AuthRepository implements AuthOperations {
  AuthRepository({
    required ApiClient apiClient,
    required AppConfig config,
    required AuthIdentityProvider identity,
  }) : _apiClient = apiClient,
       _config = config,
       _identity = identity;

  final ApiClient _apiClient;
  final AppConfig _config;
  final AuthIdentityProvider _identity;

  @override
  Future<void> signOut() => _identity.signOut();

  @override
  Future<AuthAccount?> restoreSession() async {
    if (!FirebaseAppConfiguration.isConfigured) return null;
    final email = await _identity.currentEmail;
    if (email == null) return null;
    try {
      return await _loadCurrentAccount();
    } on AuthRepositoryException catch (error) {
      if (error.code != 'ACCOUNT_NOT_READY') rethrow;
      await _identity.signOut();
      return null;
    }
  }

  @override
  Future<AuthAccount?> signIn(String email, String password) async {
    _requireApiConfiguration();
    final normalizedEmail = _normalizeEmail(email);
    await _identity.signIn(normalizedEmail, password);
    try {
      return await _loadCurrentAccount();
    } on AuthRepositoryException catch (error) {
      if (error.code != 'ACCOUNT_NOT_READY') rethrow;
      await _identity.signOut();
      throw const AuthRepositoryException('ACCOUNT_NOT_READY');
    }
  }

  @override
  Future<void> startRegistration(RegistrationDraft draft) async {
    _requireApiConfiguration();
    final email = _normalizeEmail(draft.email);
    final currentEmail = await _identity.currentEmail;
    if (currentEmail == email) {
      final existingAccount = await _accountForExistingIdentity();
      if (existingAccount != null) {
        await _identity.signOut();
        throw const AuthRepositoryException('REGISTRATION_ACCOUNT_EXISTS');
      }
    } else {
      try {
        await _identity.createAccount(email, draft.password);
      } on FirebaseAuthException catch (error) {
        if (error.code != 'email-already-in-use') rethrow;
        await _identity.signIn(email, draft.password);
        final existingAccount = await _accountForExistingIdentity();
        if (existingAccount != null) {
          await _identity.signOut();
          throw const AuthRepositoryException('REGISTRATION_ACCOUNT_EXISTS');
        }
      }
    }

    await _requestOtp('registration-otp', email);
  }

  @override
  Future<void> resendRegistrationOtp(String email) =>
      _requestOtp('registration-otp', _normalizeEmail(email));

  @override
  Future<AuthAccount> verifyRegistration(
    RegistrationDraft draft,
    String code,
    String idempotencyKey,
  ) async {
    _requireApiConfiguration();
    final response = await _apiClient.post(
      '/api/v1/auth/register',
      body: draft.toRequest(code),
      options: RequestOptions(
        requiresAuth: true,
        idempotencyKey: idempotencyKey,
      ),
    );
    return _accountFromResponse(response);
  }

  @override
  Future<void> requestPasswordResetOtp(String email) =>
      _requestOtp('password-reset-otp', _normalizeEmail(email));

  @override
  Future<void> resendPasswordResetOtp(String email) =>
      requestPasswordResetOtp(email);

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
    required String idempotencyKey,
  }) async {
    _requireApiConfiguration();
    await _apiClient.post(
      '/api/v1/auth/password-reset',
      body: {
        'email': _normalizeEmail(email),
        'verificationCode': code,
        'newPassword': newPassword,
      },
      options: RequestOptions(
        requiresAuth: false,
        idempotencyKey: idempotencyKey,
      ),
    );
    if (FirebaseAppConfiguration.isConfigured &&
        await _identity.currentEmail == _normalizeEmail(email)) {
      await _identity.signOut();
    }
  }

  Future<AuthAccount?> _accountForExistingIdentity() async {
    try {
      return await _loadCurrentAccount();
    } on AuthRepositoryException catch (error) {
      if (error.code == 'ACCOUNT_NOT_READY') return null;
      await _identity.signOut();
      rethrow;
    } catch (_) {
      await _identity.signOut();
      rethrow;
    }
  }

  Future<AuthAccount> _loadCurrentAccount() async {
    _requireApiConfiguration();
    try {
      final response = await _apiClient.get('/api/v1/accounts/me');
      return _accountFromResponse(response);
    } on ApiException catch (error) {
      if (error.statusCode == 401 ||
          error.statusCode == 403 ||
          error.statusCode == 404) {
        throw const AuthRepositoryException('ACCOUNT_NOT_READY');
      }
      rethrow;
    }
  }

  AuthAccount _accountFromResponse(dynamic response) {
    final data = response is Map<String, dynamic> ? response['data'] : null;
    if (data is! Map<String, dynamic>) {
      throw const AuthRepositoryException('INVALID_ACCOUNT_RESPONSE');
    }
    return AuthAccount.fromJson(data);
  }

  Future<void> _requestOtp(String path, String email) async {
    _requireApiConfiguration();
    await _apiClient.post(
      '/api/v1/auth/$path',
      body: {'email': email},
      options: const RequestOptions(requiresAuth: false),
    );
  }

  void _requireApiConfiguration() {
    final uri = Uri.tryParse(_config.apiBaseUrl.trim());
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw const AuthRepositoryException('API_NOT_CONFIGURED');
    }
  }

  String _normalizeEmail(String value) => value.trim().toLowerCase();
}

