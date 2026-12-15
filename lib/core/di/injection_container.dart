import 'package:get_it/get_it.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/auth_token_interceptor.dart';
import '../network/firebase_auth_token_provider.dart';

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
}
