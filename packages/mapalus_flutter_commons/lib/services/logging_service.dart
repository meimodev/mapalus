import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';

enum LogLevel {
  debug,
  info,
  warning,
  error;

  String get emoji {
    switch (this) {
      case LogLevel.debug:
        return '🔍';
      case LogLevel.info:
        return 'ℹ️';
      case LogLevel.warning:
        return '⚠️';
      case LogLevel.error:
        return '❌';
    }
  }
}

enum LogCategory {
  firestore,
  auth,
  storage,
  messaging,
  functions,
  localStorage,
  network,
  general,
}

class LoggingService {
  final LogLevel _minimumLevel;

  LoggingService({LogLevel? minimumLevel})
    : _minimumLevel =
          minimumLevel ?? (kDebugMode ? LogLevel.debug : LogLevel.warning);

  void log({
    required LogLevel level,
    required LogCategory category,
    required String operation,
    String? detail,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (level.index < _minimumLevel.index) return;

    final now = DateTime.now();
    final timestamp =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}.'
        '${now.millisecond.toString().padLeft(3, '0')}';

    final buffer = StringBuffer('${level.emoji} [$timestamp] $operation');

    if (detail != null) {
      buffer.write(' | $detail');
    }

    if (error != null) {
      buffer.write(' | error: $error');
    }

    dev.log(
      buffer.toString(),
      name: category.name.toUpperCase(),
      level: _devLogLevel(level),
      error: level == LogLevel.error ? error : null,
      stackTrace: level == LogLevel.error ? stackTrace : null,
    );
  }

  int _devLogLevel(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return 500;
      case LogLevel.info:
        return 800;
      case LogLevel.warning:
        return 900;
      case LogLevel.error:
        return 1000;
    }
  }

  ScopedLogger logger(LogCategory category) => ScopedLogger._(this, category);
}

class ScopedLogger {
  final LoggingService _service;
  final LogCategory _category;

  ScopedLogger._(this._service, this._category);

  void debug(String operation, [String? detail]) => _service.log(
    level: LogLevel.debug,
    category: _category,
    operation: operation,
    detail: detail,
  );

  void info(String operation, [String? detail]) => _service.log(
    level: LogLevel.info,
    category: _category,
    operation: operation,
    detail: detail,
  );

  void warning(String operation, [String? detail]) => _service.log(
    level: LogLevel.warning,
    category: _category,
    operation: operation,
    detail: detail,
  );

  void error(
    String operation, {
    String? detail,
    Object? error,
    StackTrace? stackTrace,
  }) => _service.log(
    level: LogLevel.error,
    category: _category,
    operation: operation,
    detail: detail,
    error: error,
    stackTrace: stackTrace,
  );

  /// Executes [operation] and logs its duration automatically.
  /// Returns `null` and logs an error if the operation throws.
  Future<T?> timed<T>(String label, Future<T> Function() operation) async {
    final sw = Stopwatch()..start();
    try {
      final result = await operation();
      sw.stop();
      info(label, '${sw.elapsedMilliseconds}ms');
      return result;
    } catch (e, st) {
      sw.stop();
      error(
        label,
        detail: '${sw.elapsedMilliseconds}ms',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }
}
