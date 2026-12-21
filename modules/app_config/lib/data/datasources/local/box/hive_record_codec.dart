import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
// Hive CE has no public equivalent; compatibility is covered by real-model tests.
// ignore: implementation_imports
import 'package:hive_ce/src/binary/binary_reader_impl.dart';
// ignore: implementation_imports
import 'package:hive_ce/src/binary/binary_writer_impl.dart';

/// Uses the registered adapters for detached copies and complete comparisons.
/// shortcut: Hive CE has no public record codec; run the real-model migration
/// tests before upgrading Hive CE's pinned implementation.
abstract final class HiveRecordCodec {
  static Uint8List encode(Object? value) {
    final writer = BinaryWriterImpl(Hive)..write(value);
    return Uint8List.fromList(writer.toBytes());
  }

  static Object? decode(Uint8List bytes) =>
      BinaryReaderImpl(bytes, Hive).read();

  static bool matches(Uint8List expected, Object? actual) =>
      listEquals(expected, encode(actual));
}
