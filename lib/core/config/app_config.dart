class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.environment,
  });

  final String apiBaseUrl;
  final String environment;

  factory AppConfig.fromEnvironment() {
    const env = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
    const baseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');
    return const AppConfig(
      apiBaseUrl: baseUrl,
      environment: env,
    );
  }
}
