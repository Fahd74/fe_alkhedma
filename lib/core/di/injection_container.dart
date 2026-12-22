import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/auth_token_interceptor.dart';
import '../network/firebase_auth_token_provider.dart';
import '../storage/encrypted_storage_service.dart';
import '../../features/authentication/application/auth_cubit.dart';
import '../../features/authentication/data/auth_repository.dart';
import '../../features/booking/application/booking_cubit.dart';
import '../../features/booking/data/booking_remote_data_source.dart';
import '../../features/booking/data/booking_repository_impl.dart';
import '../../features/booking/data/booking_draft_repository.dart';
import '../../features/booking/data/booking_request_repository.dart';
import '../../features/booking/domain/booking_repository.dart';
import '../../features/media/application/media_image_service.dart';
import '../../features/media/data/media_repository.dart';
import '../../features/chat/chat_repository_factory.dart';
import '../../features/notifications/application/notification_auth_lifecycle_adapter.dart';
import '../../features/notifications/application/notification_auth_lifecycle_factory.dart';
import '../../features/notifications/application/notification_permission_login_adapter.dart';
import '../../features/reviews/data/api_review_repository.dart';
import '../../features/reviews/domain/review_repository.dart';
import '../../features/discovery/data/api_discovery_repository.dart';
import '../../features/discovery/domain/discovery_repository.dart';
import '../storage/cache_refresh_coordinator.dart';

final sl = GetIt.instance;

Future<void> initDependencies({
  AppConfig? config,
  TokenProvider? tokenProvider,
  bool includeBookingDependencies = false,
  bool includeNotificationDependencies = false,
  Future<EncryptedStorageService> Function()? openStorage,
}) async {
  if (!sl.isRegistered<AppConfig>()) {
    sl.registerLazySingleton<AppConfig>(
      () => config ?? AppConfig.fromEnvironment(),
    );
  }
  if (!sl.isRegistered<FirebaseAuthIdentityProvider>()) {
    sl.registerLazySingleton<FirebaseAuthIdentityProvider>(
      FirebaseAuthIdentityProvider.new,
    );
  }
  if (!sl.isRegistered<AuthTokenInterceptor>()) {
    final authTokenProvider = tokenProvider ?? FirebaseAuthTokenProvider().call;
    sl.registerLazySingleton<AuthTokenInterceptor>(
      () => AuthTokenInterceptor(tokenProvider: authTokenProvider),
    );
  }
  if (!sl.isRegistered<ApiClient>()) {
    sl.registerLazySingleton<ApiClient>(
      () => ApiClient(
        baseUrl: sl<AppConfig>().apiBaseUrl,
        authInterceptor: sl<AuthTokenInterceptor>(),
      ),
    );
  }
  if (!sl.isRegistered<Connectivity>()) {
    sl.registerLazySingleton<Connectivity>(Connectivity.new);
  }
  if (!sl.isRegistered<Future<EncryptedStorageService>>()) {
    final storageOpener = openStorage ?? EncryptedStorageService.open;
    sl.registerLazySingleton<Future<EncryptedStorageService>>(storageOpener);
  }
  if (!sl.isRegistered<CacheRefreshCoordinator>()) {
    sl.registerLazySingleton<CacheRefreshCoordinator>(
      () => CacheRefreshCoordinator(
        storage: sl<Future<EncryptedStorageService>>(),
      ),
    );
  }
  if (!sl.isRegistered<AuthRepository>()) {
    sl.registerLazySingleton<AuthRepository>(
      () => AuthRepository(
        apiClient: sl<ApiClient>(),
        config: sl<AppConfig>(),
        identity: sl<FirebaseAuthIdentityProvider>(),
        cacheRefreshCoordinator: sl<CacheRefreshCoordinator>(),
      ),
    );
  }
  if (includeNotificationDependencies &&
      !sl.isRegistered<NotificationAuthLifecycleAdapter>()) {
    try {
      final preferences = await SharedPreferences.getInstance();
      sl.registerSingleton<NotificationAuthLifecycleAdapter>(
        NotificationAuthLifecycleFactory.create(
          apiClient: sl<ApiClient>(),
          preferences: preferences,
          permissionAdapter: NotificationPermissionLoginAdapter(
            FirebaseNotificationPermissionSession(preferences: preferences),
          ),
        ),
      );
    } catch (_) {
      // Notifications are optional; keep authentication and app startup alive.
    }
  }
  if (!sl.isRegistered<AuthCubit>()) {
    sl.registerLazySingleton<AuthCubit>(
      () => AuthCubit(
        sl<AuthRepository>(),
        notificationLifecycle:
            sl.isRegistered<NotificationAuthLifecycleAdapter>()
            ? sl<NotificationAuthLifecycleAdapter>()
            : null,
        currentOwnerUid: () => sl<FirebaseAuthIdentityProvider>().currentUid,
      ),
    );
  }
  if (includeBookingDependencies) {
    if (!sl.isRegistered<EncryptedStorageService>()) {
      try {
        sl.registerSingleton<EncryptedStorageService>(
          await sl<Future<EncryptedStorageService>>(),
        );
      } catch (error, stackTrace) {
        // Keep startup alive without downgrading to plaintext, while recording
        // a safe diagnostic for encrypted storage initialization failure.
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'encrypted storage init',
          ),
        );
      }
    }
    if (!sl.isRegistered<BookingRequestRepository>()) {
      sl.registerLazySingleton<BookingRequestRepository>(
        () => BookingRequestRepository(
          ApiBookingRequestRemoteDataSource(sl<ApiClient>()),
        ),
      );
    }
    if (!sl.isRegistered<BookingDraftPersistence>()) {
      if (sl.isRegistered<EncryptedStorageService>()) {
        sl.registerLazySingleton<BookingDraftPersistence>(
          () => EncryptedBookingDraftPersistence(sl<EncryptedStorageService>()),
        );
      } else {
        sl.registerSingleton<BookingDraftPersistence>(
          const UnavailableBookingDraftPersistence(),
        );
      }
    }
  }
  if (!sl.isRegistered<BookingRemoteDataSource>()) {
    sl.registerLazySingleton<BookingRemoteDataSource>(
      () => BookingRemoteDataSource(sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<BookingRepository>()) {
    sl.registerLazySingleton<BookingRepository>(
      () => BookingRepositoryImpl(sl<BookingRemoteDataSource>()),
    );
  }
  if (!sl.isRegistered<BookingCubit>()) {
    sl.registerFactory<BookingCubit>(
      () => BookingCubit(sl<BookingRepository>()),
    );
  }
  if (!sl.isRegistered<MediaImageService>()) {
    sl.registerLazySingleton<MediaImageService>(MediaImageService.new);
  }
  if (!sl.isRegistered<MediaCompressionPolicy>()) {
    sl.registerSingleton<MediaCompressionPolicy>(
      const MediaCompressionPolicy(
        minWidth: 1600,
        minHeight: 1600,
        quality: 80,
        format: CompressFormat.jpeg,
      ),
    );
  }
  if (!sl.isRegistered<MediaRepository>()) {
    sl.registerLazySingleton<MediaRepository>(
      () => MediaRepository(sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<ChatRepositoryFactory>()) {
    sl.registerLazySingleton<ChatRepositoryFactory>(
      () => ChatRepositoryFactory(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<ReviewRepository>()) {
    sl.registerLazySingleton<ReviewRepository>(
      () => ApiReviewRepository(sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<DiscoveryRepository>()) {
    sl.registerLazySingleton<DiscoveryRepository>(
      () => ApiDiscoveryRepository(
        sl<ApiClient>(),
        reviewRepository: sl<ReviewRepository>(),
      ),
    );
  }
}
