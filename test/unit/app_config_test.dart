import 'package:flutter_test/flutter_test.dart';
import 'package:mapminder/app/config/app_config.dart';

void main() {
  group('AppConfig Tests', () {
    test('default environment configuration values', () {
      final config = AppConfig.fromEnvironment();

      expect(config.environment, equals('development'));
      expect(config.isDevelopment, isTrue);
      expect(config.isProduction, isFalse);
      expect(config.firebaseApiKey, isEmpty);
      expect(config.firebaseAppId, isEmpty);
    });
  });
}
