import 'package:get_it/get_it.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/auth_token_interceptor.dart';
import '../../features/authentication/application/auth_cubit.dart';
import '../../features/authentication/data/auth_repository.dart';

final sl = GetIt.instance;

Future<void> initDependencies({AppConfig? config}) async {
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
  if (!sl.isRegistered<ApiClient>()) {
    sl.registerLazySingleton<ApiClient>(
      () => ApiClient(
        baseUrl: sl<AppConfig>().apiBaseUrl,
        authInterceptor: AuthTokenInterceptor(
          tokenProvider: sl<FirebaseAuthIdentityProvider>().getIdToken,
        ),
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
}
