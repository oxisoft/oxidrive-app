import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oxidrive/lock/core_vault.dart';
import 'package:oxidrive/lock/vault.dart';
import 'package:oxidrive/main.dart';
import 'package:oxidrive/src/rust/api/drive.dart';

CoreVault vaultIn(AccountState state, {void Function()? onLock}) =>
    CoreVault(accountState: () => state, lockCore: onLock ?? () {});

void main() {
  test('no account on the device: not set up', () async {
    expect(
      await vaultIn(AccountState.signedOut).unlock('1'),
      UnlockOutcome.notSetUp,
    );
    expect(
      await vaultIn(AccountState.pairing).unlock('1'),
      UnlockOutcome.notSetUp,
    );
  });

  test('signed in but no hardware backend: never unlocks', () async {
    expect(
      await vaultIn(AccountState.locked).unlock('1'),
      UnlockOutcome.hardwareUnavailable,
    );
    expect(
      await vaultIn(AccountState.unlocked).unlock('1'),
      UnlockOutcome.hardwareUnavailable,
    );
    expect(await vaultIn(AccountState.locked).protection(), KeyProtection.none);
  });

  test('a failing secret store stays locked', () async {
    final vault = CoreVault(
      accountState: () => throw StateError('store failed'),
      lockCore: () {},
    );
    expect(await vault.unlock('1'), UnlockOutcome.hardwareUnavailable);
  });

  test('lock reaches the core', () async {
    var locks = 0;
    await vaultIn(AccountState.locked, onLock: () => locks++).lock();
    expect(locks, 1);
  });

  testWidgets('lock screen shows the core state: fresh device is not set up', (
    tester,
  ) async {
    await tester.pumpWidget(
      OxiDriveApp(vault: vaultIn(AccountState.signedOut)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('lock.pin')), '123456');
    await tester.tap(find.byKey(const Key('lock.unlock')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home.unlocked')), findsNothing);
    expect(find.byKey(const Key('lock.message')), findsOneWidget);
    expect(find.text('LOCKED'), findsOneWidget);
  });

  test(
    'protection comes from the platform probe; default claims none',
    () async {
      expect(
        await vaultIn(AccountState.locked).protection(),
        KeyProtection.none,
      );
      final probed = CoreVault(
        accountState: () => AccountState.locked,
        lockCore: () {},
        probeProtection: () async => KeyProtection.strongBox,
      );
      expect(await probed.protection(), KeyProtection.strongBox);
      // Hardware present is not an unlock: no backend can unwrap keys yet.
      expect(await probed.unlock('123456'), UnlockOutcome.hardwareUnavailable);
    },
  );
}
