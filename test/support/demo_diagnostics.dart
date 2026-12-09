// Offline demo only. Never imported by the production entrypoint.
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

final class DemoDiagnostics with WidgetsBindingObserver {
  DemoDiagnostics._(this._log);

  final File _log;
  static const _maxBytes = 128 * 1024;

  static void install() {
    final log = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'gr8-offline-demo-diagnostics.log',
    );
    final diagnostics = DemoDiagnostics._(log);
    diagnostics._record('demo.start');
    WidgetsBinding.instance.addObserver(diagnostics);

    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      diagnostics._failure('flutter.error', details.exception, details.stack);
      previous?.call(details);
    };

    final previousAsync = PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (error, stack) {
      diagnostics._failure('platform.error', error, stack);
      return previousAsync?.call(error, stack) ?? false;
    };

    ErrorWidget.builder = (details) {
      diagnostics._failure('widget.build', details.exception, details.stack);
      return DemoErrorSurface(
        exceptionType: details.exception.runtimeType.toString(),
        logPath: log.path,
      );
    };
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _record('lifecycle.${state.name}');
  }

  void _failure(String category, Object error, StackTrace? stack) {
    try {
      final message = error.toString().split('\n').take(6).join('\n');
      final frames = stack?.toString().split('\n').take(24).join('\n');
      _record('$category ${error.runtimeType}\n$message\n${frames ?? ''}');
    } catch (_) {
      _record(category);
    }
  }

  void _record(String event) {
    try {
      final mode = _log.existsSync() && _log.lengthSync() < _maxBytes
          ? FileMode.append
          : FileMode.write;
      _log.writeAsStringSync(
        '${DateTime.now().toIso8601String()} $event\n',
        mode: mode,
        flush: true,
      );
    } catch (_) {
      // A diagnostic file must never break the learner app or security gate.
    }
  }
}

/// Minimal replacement for Flutter's default release-mode gray ErrorWidget.
/// No inherited Theme, Navigator, localization or application state needed.
class DemoErrorSurface extends StatelessWidget {
  const DemoErrorSurface({
    required this.exceptionType,
    required this.logPath,
    super.key,
  });

  final String exceptionType;
  final String logPath;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: const Color(0xFF18233E),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            'GR8 DEMO — UI ERROR\n$exceptionType\nLog: $logPath',
            maxLines: 8,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      ),
    ),
  );
}
