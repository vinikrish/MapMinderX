import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import 'config/app_config.dart';

/// Provider for global application configuration
final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});

/// Provider for the single Drift database instance across the app lifecycle
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});
