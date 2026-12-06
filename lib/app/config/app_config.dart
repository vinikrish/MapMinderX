/// Application configuration handling environment values passed via `--dart-define`
/// or runtime fallback defaults.
class AppConfig {
  final String environment;
  final String firebaseApiKey;
  final String firebaseAppId;
  final String firebaseMessagingSenderId;
  final String firebaseProjectId;
  final String firebaseStorageBucket;
  final String appCheckAndroidDebugToken;
  final String appCheckIosDebugToken;

  const AppConfig({
    required this.environment,
    required this.firebaseApiKey,
    required this.firebaseAppId,
    required this.firebaseMessagingSenderId,
    required this.firebaseProjectId,
    required this.firebaseStorageBucket,
    required this.appCheckAndroidDebugToken,
    required this.appCheckIosDebugToken,
  });

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      environment: String.fromEnvironment('ENV', defaultValue: 'development'),
      firebaseApiKey: String.fromEnvironment('FIREBASE_API_KEY', defaultValue: ''),
      firebaseAppId: String.fromEnvironment('FIREBASE_APP_ID', defaultValue: ''),
      firebaseMessagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID', defaultValue: ''),
      firebaseProjectId: String.fromEnvironment('FIREBASE_PROJECT_ID', defaultValue: ''),
      firebaseStorageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET', defaultValue: ''),
      appCheckAndroidDebugToken: String.fromEnvironment('APP_CHECK_ANDROID_DEBUG_TOKEN', defaultValue: ''),
      appCheckIosDebugToken: String.fromEnvironment('APP_CHECK_IOS_DEBUG_TOKEN', defaultValue: ''),
    );
  }

  bool get isDevelopment => environment == 'development';
  bool get isProduction => environment == 'production';
}
