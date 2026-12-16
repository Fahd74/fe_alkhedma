import 'package:get_it/get_it.dart';
import '../../features/bookings/application/booking_cubit.dart';
import '../../features/bookings/data/booking_repository.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';

final sl = GetIt.instance;

Future<void> initDependencies({AppConfig? config}) async {
  if (!sl.isRegistered<AppConfig>()) {
    final resolvedConfig = config ?? AppConfig.fromEnvironment();
    sl.registerLazySingleton<AppConfig>(() => resolvedConfig);
  }
  if (!sl.isRegistered<ApiClient>()) {
    sl.registerLazySingleton<ApiClient>(
      () => ApiClient(baseUrl: sl<AppConfig>().apiBaseUrl),
    );
  }
  if (!sl.isRegistered<BookingRemoteDataSource>()) {
    sl.registerLazySingleton<BookingRemoteDataSource>(
      () => ApiBookingDataSource(sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<BookingRepository>()) {
    sl.registerLazySingleton<BookingRepository>(
      () => ApiBookingRepository(remote: sl<BookingRemoteDataSource>()),
    );
  }
  if (!sl.isRegistered<BookingsCubit>()) {
    sl.registerFactory<BookingsCubit>(
      () => BookingsCubit(repository: sl<BookingRepository>()),
    );
  }
}
