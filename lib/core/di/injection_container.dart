import 'package:get_it/get_it.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/auth_token_interceptor.dart';
import '../network/firebase_auth_token_provider.dart';
import '../../features/authentication/application/auth_cubit.dart';
import '../../features/authentication/data/auth_repository.dart';
import '../../features/media/application/media_image_service.dart';
import '../../features/media/data/media_repository.dart';
import '../../features/chat/chat_repository_factory.dart';

final sl = GetIt.instance;

Future<void> initDependencies({
  AppConfig? config,
  TokenProvider? tokenProvider,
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
  if (!sl.isRegistered<AuthRepository>()) {
    sl.registerLazySingleton<AuthRepository>(
      () => AuthRepository(
        apiClient: sl<ApiClient>(),
        config: sl<AppConfig>(),
        identity: sl<FirebaseAuthIdentityProvider>(),
      ),
    );
  }
  if (!sl.isRegistered<AuthCubit>()) {
    sl.registerLazySingleton<AuthCubit>(() => AuthCubit(sl<AuthRepository>()));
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
}
