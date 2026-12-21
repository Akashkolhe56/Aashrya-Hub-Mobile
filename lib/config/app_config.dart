import 'package:meta/meta.dart';

@immutable
class AppConfig {
  const AppConfig._();

  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Aashrya Hub',
  );

  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  /// Local preview/demo mode is strictly disabled in production builds.
  static const bool allowLocalPreview = appEnv != 'production';

  /// Android emulator localhost alias defaults to 10.0.2.2:4000.
  /// Pass production HTTPS API domain via --dart-define-from-file in release builds.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:4000/api/v1',
  );

  static const bool enableFcm = String.fromEnvironment(
        'ENABLE_FCM',
        defaultValue: 'false',
      ) ==
      'true';
}
