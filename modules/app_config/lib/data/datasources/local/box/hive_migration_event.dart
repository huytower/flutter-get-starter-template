import 'hive_migration_checkpoint.dart';

/// Contains only phase and box name; never records content, credentials or keys.
class HiveMigrationEvent {
  const HiveMigrationEvent(this.checkpoint, {this.boxName});

  final HiveMigrationCheckpoint checkpoint;
  final String? boxName;
}
