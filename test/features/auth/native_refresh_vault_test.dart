import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/network/api_origin.dart';
import 'package:gr8_app/features/auth/data/native_refresh_vault.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  test('refresh record is isolated by HTTPS origin', () async {
    final first = NativeRefreshVault(ApiOrigin.parse('https://one.invalid'));
    final second = NativeRefreshVault(ApiOrigin.parse('https://two.invalid'));
    final token = List.filled(43, 'a').join();
    await first.write(token);
    expect(await first.read(), token);
    expect(await second.read(), isNull);
    expect(await first.read(), isNull);
  });

  test('cleanup removes only the refresh record', () async {
    const storage = FlutterSecureStorage();
    final vault = NativeRefreshVault(
      ApiOrigin.parse('https://one.invalid'),
      storage: storage,
    );
    await storage.write(key: 'unrelated', value: 'test');
    await vault.write(List.filled(43, 'a').join());
    await vault.clear();
    expect(await vault.read(), isNull);
    expect(await storage.read(key: 'unrelated'), 'test');
  });
}
