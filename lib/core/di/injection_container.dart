import 'package:get_it/get_it.dart';
import '../config/app_config.dart';

final sl = GetIt.instance;

Future<void> initDependencies({AppConfig? config}) async {
  if (!sl.isRegistered<AppConfig>()) {
    sl.registerLazySingleton<AppConfig>(
      () => config ?? AppConfig.fromEnvironment(),
    );
  }
}
