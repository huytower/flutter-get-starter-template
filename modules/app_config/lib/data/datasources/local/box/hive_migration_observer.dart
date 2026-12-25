import 'hive_migration_event.dart';

/// An optional QA callback. Throwing simulates failure; pausing permits OS termination.
typedef HiveMigrationObserver = Future<void> Function(HiveMigrationEvent event);
