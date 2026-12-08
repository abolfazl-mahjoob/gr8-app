import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/settings/data/theme_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  test('device appearance is persisted and isolated from identity', () async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'gr8.identity.refresh.v1', value: 'unchanged');
    final store = NativeThemePreferences(storage: storage);
    expect(await store.load(), isNull);
    final writes = await Future.wait([
      store.save(ThemeMode.dark),
      store.save(ThemeMode.light),
      store.save(ThemeMode.system),
    ]);
    expect(writes, everyElement(isTrue));
    expect(
      await NativeThemePreferences(storage: storage).load(),
      ThemeMode.system,
    );
    expect(await storage.read(key: 'gr8.identity.refresh.v1'), 'unchanged');
  });
}
