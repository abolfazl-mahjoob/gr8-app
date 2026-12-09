import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/security/windows_capture_lease.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('gr8/content_protection');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <String>[];
  var fail = false;

  setUp(() {
    calls.clear();
    fail = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (fail) throw PlatformException(code: 'capture_unavailable');
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('preflight denies missing protection and can retry', () async {
    fail = true;
    expect(
      await WindowsCaptureLease.preflight(windows: true, channel: channel),
      isFalse,
    );
    fail = false;
    expect(
      await WindowsCaptureLease.preflight(windows: true, channel: channel),
      isTrue,
    );
    expect(calls, ['preflight', 'preflight']);
  });

  test('acquisition is idempotent and release is paired', () async {
    final lease = WindowsCaptureLease(windows: true, channel: channel);
    expect(await Future.wait([lease.acquire(), lease.acquire()]), [true, true]);
    await lease.release();
    await lease.release();
    expect(calls, ['acquire', 'release']);
  });

  test(
    'failed acquisition can retry without releasing an unowned lease',
    () async {
      final lease = WindowsCaptureLease(windows: true, channel: channel);
      fail = true;
      expect(await lease.acquire(), isFalse);
      await lease.release();
      fail = false;
      expect(await lease.acquire(), isTrue);
      await lease.release();
      expect(calls, ['acquire', 'acquire', 'release']);
    },
  );

  test('non-Windows and audio routes do not change affinity', () async {
    final other = WindowsCaptureLease(windows: false, channel: channel);
    final audio = WindowsCaptureLease(
      enabled: false,
      windows: true,
      channel: channel,
    );
    expect(await other.acquire(), isTrue);
    expect(await audio.acquire(), isTrue);
    await other.release();
    await audio.release();
    expect(calls, isEmpty);
  });
}
