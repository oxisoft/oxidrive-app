import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oxidrive/lock/key_protection_probe.dart';
import 'package:oxidrive/lock/vault.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answer(Object? Function(MethodCall) handler) =>
      messenger.setMockMethodCallHandler(vaultChannel, (c) async => handler(c));

  tearDown(() => messenger.setMockMethodCallHandler(vaultChannel, null));

  test('known platform answers map to their protection', () async {
    for (final (wire, want) in [
      ('secureEnclave', KeyProtection.secureEnclave),
      ('strongBox', KeyProtection.strongBox),
      ('tee', KeyProtection.tee),
      ('tpm', KeyProtection.tpm),
      ('osKeychain', KeyProtection.osKeychain),
      ('none', KeyProtection.none),
    ]) {
      answer((c) => c.method == 'protection' ? wire : null);
      expect(await probeKeyProtection(), want, reason: wire);
    }
  });

  test('unknown answer, platform error or no backend reads as none', () async {
    answer((_) => 'quantumVault');
    expect(await probeKeyProtection(), KeyProtection.none);
    answer((_) => throw PlatformException(code: 'boom'));
    expect(await probeKeyProtection(), KeyProtection.none);
    messenger.setMockMethodCallHandler(vaultChannel, null);
    expect(await probeKeyProtection(), KeyProtection.none);
  });
}
