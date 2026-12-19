import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fe_alkhedma/core/config/app_config.dart';
import 'package:fe_alkhedma/core/network/api_client.dart';
import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/core/network/auth_token_interceptor.dart';
import 'package:fe_alkhedma/core/storage/cache_refresh_coordinator.dart';
import 'package:fe_alkhedma/core/storage/encrypted_storage_service.dart';
import 'package:fe_alkhedma/features/authentication/data/auth_repository.dart';
import 'package:fe_alkhedma/features/authentication/domain/auth_models.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthRepository.startRegistration', () {
    test('does not turn an active Firebase identity into app access', () async {
      final paths = <String>[];
      final server = await _startServer(
        paths,
        accountHttpStatus: HttpStatus.ok,
        accountStatus: 'active',
      );
      addTearDown(() => server.close(force: true));
      final identity = _ExistingIdentity();
      final repository = _repository(server, identity);

      await expectLater(
        repository.startRegistration(_draft),
        throwsA(
          isA<AuthRepositoryException>().having(
            (error) => error.code,
            'code',
            'REGISTRATION_ACCOUNT_EXISTS',
          ),
        ),
      );

      expect(identity.signInCalls, 1);
      expect(identity.signOutCalls, 1);
      expect(paths, ['/api/v1/accounts/me']);
    });

    test('keeps the pending identity email verification retry flow', () async {
      final paths = <String>[];
      final server = await _startServer(
        paths,
        accountHttpStatus: HttpStatus.notFound,
      );
      addTearDown(() => server.close(force: true));
      final identity = _ExistingIdentity();
      final repository = _repository(server, identity);

      await repository.startRegistration(_draft);

      expect(identity.signInCalls, 1);
      expect(identity.signOutCalls, 0);
      expect(paths, ['/api/v1/accounts/me', '/api/v1/auth/registration-otp']);
    });

    test(
      'rejects registration when currentEmail already matches an active account',
      () async {
        final paths = <String>[];
        final server = await _startServer(
          paths,
          accountHttpStatus: HttpStatus.ok,
          accountStatus: 'active',
        );
        addTearDown(() => server.close(force: true));
        final identity = _ExistingIdentity(currentEmail: _draft.email);
        final repository = _repository(server, identity);

        await expectLater(
          repository.startRegistration(_draft),
          throwsA(
            isA<AuthRepositoryException>().having(
              (error) => error.code,
              'code',
              'REGISTRATION_ACCOUNT_EXISTS',
            ),
          ),
        );

        expect(identity.signInCalls, 0);
        expect(identity.signOutCalls, 1);
        expect(paths, ['/api/v1/accounts/me']);
      },
    );

    test('requests OTP when currentEmail matches a pending identity', () async {
      final paths = <String>[];
      final server = await _startServer(
        paths,
        accountHttpStatus: HttpStatus.notFound,
      );
      addTearDown(() => server.close(force: true));
      final identity = _ExistingIdentity(currentEmail: _draft.email);
      final repository = _repository(server, identity);

      await repository.startRegistration(_draft);

      expect(identity.signInCalls, 0);
      expect(identity.signOutCalls, 0);
      expect(paths, ['/api/v1/accounts/me', '/api/v1/auth/registration-otp']);
    });

    test('signs out if the existing account check fails', () async {
      final paths = <String>[];
      final server = await _startServer(
        paths,
        accountHttpStatus: HttpStatus.internalServerError,
      );
      addTearDown(() => server.close(force: true));
      final identity = _ExistingIdentity();
      final repository = _repository(server, identity);

      await expectLater(
        repository.startRegistration(_draft),
        throwsA(isA<ApiException>()),
      );

      expect(identity.signInCalls, 1);
      expect(identity.signOutCalls, 1);
      expect(paths, ['/api/v1/accounts/me']);
    });
  });

  test('invalidates the old cache session before Firebase sign-out', () async {
    final identity = _ExistingIdentity(currentUid: 'owner-a');
    final coordinator = _RecordingCacheRefreshCoordinator();
    final repository = AuthRepository(
      apiClient: ApiClient(
        baseUrl: 'http://localhost',
        authInterceptor: AuthTokenInterceptor(
          tokenProvider: ({forceRefresh = false}) async => 'test-token',
        ),
      ),
      config: AppConfig(apiBaseUrl: 'http://localhost', environment: 'test'),
      identity: identity,
      cacheRefreshCoordinator: coordinator,
    );

    await repository.signOut();

    expect(coordinator.invalidatedOwnerUid, 'owner-a');
    expect(identity.signOutCalls, 1);
  });
}

Future<HttpServer> _startServer(
  List<String> paths, {
  required int accountHttpStatus,
  String? accountStatus,
}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    paths.add(request.uri.path);
    request.response.headers.contentType = ContentType.json;
    if (request.uri.path == '/api/v1/accounts/me') {
      request.response.statusCode = accountHttpStatus;
      if (accountHttpStatus != HttpStatus.ok) {
        request.response.write(
          jsonEncode({
            'error': {
              'code': accountHttpStatus == HttpStatus.notFound
                  ? 'NOT_FOUND'
                  : 'INTERNAL_ERROR',
              'message': 'Account lookup failed',
            },
          }),
        );
      } else {
        request.response.write(
          jsonEncode({
            'data': {
              'accountId': 'account-1',
              'fullName': 'منى حسن',
              'email': _draft.email,
              'role': _draft.role,
              'status': accountStatus,
            },
          }),
        );
      }
    } else {
      request.response.statusCode = HttpStatus.accepted;
      request.response.write(
        jsonEncode({
          'data': {'accepted': true},
        }),
      );
    }
    await request.response.close();
  });
  return server;
}

AuthRepository _repository(HttpServer server, _ExistingIdentity identity) {
  final baseUrl = 'http://${server.address.address}:${server.port}';
  return AuthRepository(
    apiClient: ApiClient(
      baseUrl: baseUrl,
      authInterceptor: AuthTokenInterceptor(
        tokenProvider: ({forceRefresh = false}) async => 'test-token',
      ),
    ),
    config: AppConfig(apiBaseUrl: baseUrl, environment: 'test'),
    identity: identity,
  );
}

class _ExistingIdentity implements AuthIdentityProvider {
  _ExistingIdentity({this._currentEmail, this._currentUid});

  int signInCalls = 0;
  int signOutCalls = 0;
  String? _currentEmail;
  String? _currentUid;

  @override
  Future<void> createAccount(String email, String password) async {
    throw FirebaseAuthException(code: 'email-already-in-use');
  }

  @override
  Future<void> signIn(String email, String password) async {
    signInCalls++;
    _currentEmail = email;
    _currentUid = email;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _currentEmail = null;
    _currentUid = null;
  }

  @override
  Future<String?> get currentEmail async => _currentEmail;

  @override
  Future<String?> get currentUid async => _currentUid;

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async => 'test-token';
}

class _RecordingCacheRefreshCoordinator extends CacheRefreshCoordinator {
  _RecordingCacheRefreshCoordinator()
    : super(storage: Completer<EncryptedStorageService>().future);

  String? invalidatedOwnerUid;

  @override
  void invalidateSession({String? ownerUid}) {
    invalidatedOwnerUid = ownerUid;
    super.invalidateSession(ownerUid: ownerUid);
  }
}

const _draft = RegistrationDraft(
  fullName: 'منى حسن',
  email: 'mona@example.com',
  password: 'password123',
  role: 'provider',
);
