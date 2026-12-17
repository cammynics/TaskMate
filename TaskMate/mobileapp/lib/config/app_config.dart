class AppConfig {
  const AppConfig._();

  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.43.243/TaskMate/api/v1',
  );

  static String get resolvedApiBaseUrl {
    return apiBaseUrl.replaceFirst(RegExp(r'/$'), '');
  }
}
