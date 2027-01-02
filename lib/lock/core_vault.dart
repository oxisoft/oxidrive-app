// The Vault backed by the Rust core (DR-126 stage 4). The lock screen now asks the core where
// this device stands instead of assuming: a device with no account says "not set up", a
// signed-in device still refuses to unlock until a platform hardware backend can unwrap its
// keys (architecture section 4). Dart only ever sees the account state, never a key.

import '../src/rust/api/drive.dart';
import 'vault.dart';

class CoreVault implements Vault {
  CoreVault({
    required this.accountState,
    required this.lockCore,
    this.probeProtection = _noProtection,
  });

  /// A vault over a real core device.
  factory CoreVault.device(
    DriveDevice device, {
    Future<KeyProtection> Function() probeProtection = _noProtection,
  }) => CoreVault(
    accountState: device.accountState,
    lockCore: device.lock,
    probeProtection: probeProtection,
  );

  static Future<KeyProtection> _noProtection() async => KeyProtection.none;

  /// Reads the core's account state; throws if the secret store fails.
  final AccountState Function() accountState;

  /// Drops every unwrapped key inside the core.
  final void Function() lockCore;

  /// Asks the platform which hardware key store exists (capability only).
  final Future<KeyProtection> Function() probeProtection;

  @override
  Future<KeyProtection> protection() => probeProtection();

  @override
  Future<UnlockOutcome> unlock(String pin) async {
    final AccountState state;
    try {
      state = accountState();
    } on Object {
      // A failing secret store is a hardware problem; never an open door.
      return UnlockOutcome.hardwareUnavailable;
    }
    return switch (state) {
      AccountState.signedOut || AccountState.pairing => UnlockOutcome.notSetUp,
      // No platform backend yet: nothing can unwrap the keys, so stay locked.
      AccountState.locked ||
      AccountState.unlocked => UnlockOutcome.hardwareUnavailable,
    };
  }

  @override
  Future<void> lock() async => lockCore();
}
