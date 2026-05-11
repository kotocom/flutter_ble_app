// lib/src/log/ble_log.dart
import 'dart:async';
import 'package:flutter/foundation.dart';

// Named AppLogLevel to avoid collision with flutter_blue_plus's LogLevel enum.
enum AppLogLevel { debug, info, success, warning, error }
enum LogCategory { scan, connect, gatt, blerpc, grpc, system }

class LogEntry {
  final DateTime    timestamp;
  final AppLogLevel level;
  final LogCategory category;
  final String      message;
  final String?     hexData;

  LogEntry({
    required this.timestamp,
    required this.level,
    required this.category,
    required this.message,
    this.hexData,
  });

  String get levelTag => switch (level) {
    AppLogLevel.debug   => 'DBG',
    AppLogLevel.info    => 'INF',
    AppLogLevel.success => 'OK ',
    AppLogLevel.warning => 'WRN',
    AppLogLevel.error   => 'ERR',
  };

  String get categoryTag => switch (category) {
    LogCategory.scan    => 'SCAN  ',
    LogCategory.connect => 'CONN  ',
    LogCategory.gatt    => 'GATT  ',
    LogCategory.blerpc  => 'bleRPC',
    LogCategory.grpc    => 'gRPC  ',
    LogCategory.system  => 'SYS   ',
  };

  String get timeStr {
    final h  = timestamp.hour.toString().padLeft(2, '0');
    final m  = timestamp.minute.toString().padLeft(2, '0');
    final s  = timestamp.second.toString().padLeft(2, '0');
    final ms = (timestamp.millisecond ~/ 10).toString().padLeft(2, '0');
    return '$h:$m:$s.$ms';
  }
}

class BleLogService extends ChangeNotifier {
  static const int _maxEntries = 500;
  final _logs            = <LogEntry>[];
  final _streamController = StreamController<LogEntry>.broadcast();

  List<LogEntry>    get logs   => List.unmodifiable(_logs);
  Stream<LogEntry>  get stream => _streamController.stream;

  void _add(AppLogLevel level, LogCategory cat, String msg, {List<int>? rawBytes}) {
    String? hex;
    if (rawBytes != null && rawBytes.isNotEmpty) {
      hex = rawBytes
          .take(64)
          .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
          .join(' ');
      if (rawBytes.length > 64) hex += ' … (+${rawBytes.length - 64} bytes)';
    }
    final entry = LogEntry(
      timestamp: DateTime.now(),
      level:     level,
      category:  cat,
      message:   msg,
      hexData:   hex,
    );
    _logs.add(entry);
    if (_logs.length > _maxEntries) _logs.removeAt(0);
    _streamController.add(entry);
    notifyListeners();
  }

  void debug  (LogCategory c, String m, {List<int>? raw}) => _add(AppLogLevel.debug,   c, m, rawBytes: raw);
  void info   (LogCategory c, String m, {List<int>? raw}) => _add(AppLogLevel.info,    c, m, rawBytes: raw);
  void success(LogCategory c, String m, {List<int>? raw}) => _add(AppLogLevel.success, c, m, rawBytes: raw);
  void warning(LogCategory c, String m, {List<int>? raw}) => _add(AppLogLevel.warning, c, m, rawBytes: raw);
  void error  (LogCategory c, String m, {List<int>? raw}) => _add(AppLogLevel.error,   c, m, rawBytes: raw);

  void clear() { _logs.clear(); notifyListeners(); }

  @override
  void dispose() { _streamController.close(); super.dispose(); }
}