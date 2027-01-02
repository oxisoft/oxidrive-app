// The lock seam. Dart never sees a key: it passes the PIN to the Vault, which hands it to
// the platform key store + Rust core (hardware unwrap happens there), and gets back only
// an outcome. Real backends (Secure Enclave, StrongBox/TEE, TPM/CNG, Secret Service)
// implement Vault stage by stage; see docs/architecture.md section 4.

/// Which hardware protects this device's wrapped keys.
enum KeyProtection { secureEnclave, strongBox, tee, tpm, osKeychain, none }

enum UnlockOutcome {
  /// Keys unwrapped inside the core; the app may show data.
  unlocked,

  /// The PIN did not unwrap the keys.
  wrongPin,

  /// No account keys on this device yet (first run comes in App 2).
  notSetUp,

  /// No usable hardware key store: refuse rather than fall back to software keys.
  hardwareUnavailable,
}

abstract interface class Vault {
  /// The strongest protection this device offers for the wrapped keys.
  Future<KeyProtection> protection();

  /// Try to unlock with [pin]. Must not throw for a wrong PIN.
  Future<UnlockOutcome> unlock(String pin);

  /// Drop the unwrapped keys from memory (core side).
  Future<void> lock();
}

/// Default until a platform backend exists: nothing can be unlocked. The app stays on
/// the lock screen, which is the safe failure.
class UnavailableVault implements Vault {
  const UnavailableVault();

  @override
  Future<KeyProtection> protection() async => KeyProtection.none;

  @override
  Future<UnlockOutcome> unlock(String pin) async =>
      UnlockOutcome.hardwareUnavailable;

  @override
  Future<void> lock() async {}
}
