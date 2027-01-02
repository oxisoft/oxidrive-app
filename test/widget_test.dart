import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oxidrive/lock/vault.dart';
import 'package:oxidrive/main.dart';

class FakeVault implements Vault {
  FakeVault(this.pin, {this.level = KeyProtection.strongBox});

  final String pin;
  final KeyProtection level;
  int locks = 0;

  @override
  Future<KeyProtection> protection() async => level;

  @override
  Future<UnlockOutcome> unlock(String p) async =>
      p == pin ? UnlockOutcome.unlocked : UnlockOutcome.wrongPin;

  @override
  Future<void> lock() async => locks++;
}

Future<void> enterPin(WidgetTester tester, String pin) async {
  await tester.enterText(find.byKey(const Key('lock.pin')), pin);
  await tester.tap(find.byKey(const Key('lock.unlock')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('default build stays locked: no hardware backend, no way in', (
    tester,
  ) async {
    await tester.pumpWidget(const OxiDriveApp(vault: UnavailableVault()));
    await tester.pumpAndSettle();
    expect(find.text('LOCKED'), findsOneWidget);
    expect(find.text('Key protection: none'), findsOneWidget);
    await enterPin(tester, '123456');
    expect(find.byKey(const Key('home.unlocked')), findsNothing);
    expect(find.textContaining('No hardware key store'), findsOneWidget);
  });

  testWidgets('wrong PIN stays locked, right PIN unlocks, lock locks again', (
    tester,
  ) async {
    final vault = FakeVault('2468');
    await tester.pumpWidget(OxiDriveApp(vault: vault));
    await tester.pumpAndSettle();
    expect(find.text('Key protection: StrongBox'), findsOneWidget);

    await enterPin(tester, '1111');
    expect(find.text('Wrong PIN'), findsOneWidget);
    expect(find.byKey(const Key('home.unlocked')), findsNothing);

    await enterPin(tester, '2468');
    expect(find.byKey(const Key('home.unlocked')), findsOneWidget);

    await tester.tap(find.byKey(const Key('home.lock')));
    await tester.pumpAndSettle();
    expect(find.text('LOCKED'), findsOneWidget);
    expect(vault.locks, 1);
  });

  testWidgets('going to the background locks', (tester) async {
    final vault = FakeVault('2468');
    await tester.pumpWidget(OxiDriveApp(vault: vault));
    await tester.pumpAndSettle();
    await enterPin(tester, '2468');
    expect(find.byKey(const Key('home.unlocked')), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(vault.locks, 1);
    // Frames stop while hidden; coming back shows the lock screen.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('LOCKED'), findsOneWidget);
    expect(find.byKey(const Key('home.unlocked')), findsNothing);
  });

  testWidgets('PIN field accepts digits only and is cleared after a try', (
    tester,
  ) async {
    await tester.pumpWidget(OxiDriveApp(vault: FakeVault('1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('lock.pin')), '12ab34');
    final field = tester.widget<TextField>(find.byKey(const Key('lock.pin')));
    expect(field.controller!.text, '1234');
    await tester.tap(find.byKey(const Key('lock.unlock')));
    await tester.pumpAndSettle();
    expect(field.controller!.text, '');
  });
}
