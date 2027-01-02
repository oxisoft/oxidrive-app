//! The app's view of the core (DR-126 stage 2): a thin layer over `oxisoft-drive-ffi` that
//! `flutter_rust_bridge` turns into Dart.
//!
//! Secret boundary (architecture section 3): nothing here returns key material. Errors leave as
//! the core's `DriveError` text, which by design holds no file name, path or key.

use std::sync::Arc;

use flutter_rust_bridge::frb;
use oxisoft_drive_ffi::Device;
use oxisoft_drive_ffi::device::decode_pairing_code;
use oxisoft_drive_ffi::secrets::MemoryStore;
use rand_core::UnwrapErr;

/// The OS CSPRNG, as the daemon uses it.
type OsRng = UnwrapErr<getrandom::SysRng>;

const fn os_rng() -> OsRng {
    UnwrapErr(getrandom::SysRng)
}

/// Where this device stands with its account (mirror of the core's `AccountState`).
pub enum AccountState {
    /// No account on this device yet.
    SignedOut,
    /// A pairing code was shown and waits for approval.
    Pairing,
    /// Signed in, keys closed.
    Locked,
    /// Signed in and unlocked.
    Unlocked,
}

impl From<oxisoft_drive_ffi::AccountState> for AccountState {
    fn from(state: oxisoft_drive_ffi::AccountState) -> Self {
        use oxisoft_drive_ffi::AccountState as Core;
        match state {
            Core::SignedOut => Self::SignedOut,
            Core::Pairing => Self::Pairing,
            Core::Locked => Self::Locked,
            Core::Unlocked => Self::Unlocked,
        }
    }
}

/// This device inside the core. Opaque to Dart: it only ever holds a handle.
#[frb(opaque)]
pub struct DriveDevice {
    inner: Device<fn() -> OsRng>,
}

impl DriveDevice {
    /// A device whose secrets live in memory only (gone when the app stops). The platform
    /// secret stores (Keystore/StrongBox, Secure Enclave, TPM/keychain) replace it stage by
    /// stage; until then nothing survives a restart, which is the safe default.
    #[frb(sync)]
    #[must_use]
    pub fn in_memory(device_name: String) -> Self {
        let rng: fn() -> OsRng = os_rng;
        Self {
            inner: Device::new(Arc::new(MemoryStore::default()), None, device_name, rng),
        }
    }

    /// Where this device stands with its account.
    ///
    /// # Errors
    ///
    /// The core's error text if the secret store fails.
    #[frb(sync)]
    pub fn account_state(&self) -> Result<AccountState, String> {
        self.inner
            .account_state()
            .map(AccountState::from)
            .map_err(|failure| failure.to_string())
    }

    /// Drops every key from memory.
    #[frb(sync)]
    pub fn lock(&self) {
        self.inner.lock();
    }
}

/// Whether `text` (typed or scanned) is a pairing code another device can approve.
#[frb(sync)]
#[must_use]
pub fn is_pairing_code(text: String) -> bool {
    decode_pairing_code(&text).is_some()
}

#[frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn fresh_device_is_signed_out() {
        let device = DriveDevice::in_memory("test".into());
        assert!(matches!(
            device.account_state(),
            Ok(AccountState::SignedOut)
        ));
    }

    #[test]
    fn rejects_garbage_pairing_code() {
        assert!(!is_pairing_code(String::new()));
        assert!(!is_pairing_code("zz".into()));
        assert!(!is_pairing_code("abc".into()));
    }
}
