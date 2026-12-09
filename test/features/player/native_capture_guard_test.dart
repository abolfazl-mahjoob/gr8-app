import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/player/data/native_capture_guard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('academy.gr8/test_capture_guard');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    channel.setMethodCallHandler(null);
  });

  test('window remains protected until final lease closes', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return true;
    });
    final guard = NativeCaptureGuard(
      platform: TargetPlatform.windows,
      channel: channel,
    );
    final first = await guard.acquire(() {});
    final second = await guard.acquire(() {});
    await first.close();
    expect(calls, ['acquire', 'acquire']);
    await second.close();
    await second.close();
    expect(calls, ['acquire', 'acquire', 'release']);
  });

  test('native denial prevents admission and attempts cleanup', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return call.method == 'release';
    });
    final guard = NativeCaptureGuard(
      platform: TargetPlatform.android,
      channel: channel,
    );
    await expectLater(guard.acquire(() {}), throwsStateError);
    expect(calls, ['acquire', 'release']);
  });

  test('unsupported desktop control is not advertised as supported', () async {
    final guard = NativeCaptureGuard(
      platform: TargetPlatform.macOS,
      channel: channel,
    );
    expect(guard.supportsNativeControl, isFalse);
    final lease = await guard.acquire(() {});
    await lease.close();
  });
}
