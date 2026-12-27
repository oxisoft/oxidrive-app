# OxiDrive app architecture (v1)

Status: approved 2026-12-27. Every decision below was made or approved by the project owner
on 2026-12-27.

The app is the user-facing part of [OxiDrive](https://github.com/oxisoft/oxidrive): self-hosted,
end-to-end encrypted file and photo sync. All cryptography, the sync engine and the server
protocol live in the Rust workspace of that repository. This repository holds the Flutter app
and nothing that decides security on its own.

## 1. Principles

1. **Paranoid by default.** The design assumes a hacked, seized or malicious server, a stolen or
   seized device, a network attacker, a future quantum attacker and a compromised dependency.
   The threat model is `docs/threat-model.md` in the core repository.
2. **One crypto implementation.** Dart never touches keys or primitives. Every secret
   operation happens in the Rust core, called through a narrow, typed bridge.
3. **Native signed apps only. There is no web app.** A browser app is code the server sends on
   every visit, so a malicious server could send a modified build to one user and take their
   keys before anything is encrypted. Browsers also cannot keep keys in hardware. This rule is
   permanent; a possible later web client would be view and download only, off by default, and
   never used to add a device or show the recovery phrase.
4. **Nothing leaves the device unencrypted and nothing phones home.** No telemetry, no crash
   reporting, no analytics, not even opt-in.

## 2. Scope of v1

**Platforms, all at once:** Android 10+, iOS 17+, macOS 13+, Windows 10+, Linux (current
Ubuntu and Fedora). One Flutter codebase.

**Mobile (Android, iOS):**
- Automatic photo and video backup, and restore of backed-up photos to the device.
- Manual upload and manual download of any file.
- **Keep offline** on a file: a local copy is kept and updated automatically when the file
  changes on another device.
- **Keep offline** on a folder: every subfolder and file inside it, including new ones, is
  synced automatically.
- Offline choices are stored **per device**, so two phones of the same account can keep
  different sets.

**Desktop (macOS, Windows, Linux) and CLI:** fully functional, sync everything automatically by
default (a full local mirror). On-demand placeholder files are a later version.

**Accounts:** one server and one account per app.

**App ID:** `io.oxisoft.oxidrive` on every platform and store (Android, iOS, macOS, Flathub, winget).

**Storage warning (all clients):** the main screen shows a yellow banner, closable by X or swipe, when 80% or more of the storage is used, and a red banner that cannot be closed at 90% or more. The percentage is the higher of the account quota and the server disk, and the text says which. A closed yellow banner returns when usage grows by 5 more points or after 7 days. At 100% uploads pause and stay queued. Desktop also shows one OS notification per threshold; the CLI shows it in `oxidrive status`. Core ticket DR-134, app ticket DR-135.

**Not in v1:** sharing of any kind, public links (they would need a web viewer), multiple
accounts, on-demand placeholders, in-app purchases.

## 3. Components

```text
┌──────────────────────── oxidrive-app (this repo, Flutter) ────────────────────────┐
│  UI (Dart): screens, lock screen, settings, photo grid, file browser             │
│  platform glue (Kotlin / Swift / C++): photo library, background tasks,           │
│    hardware key wrapping, screenshot blocking                                      │
└───────────────┬───────────────────────────────────────┬───────────────────────────┘
                │ mobile: in-process FFI                │ desktop: local IPC
                ▼                                       ▼
   ┌─────────────────────────────┐        ┌──────────────────────────────────────┐
   │ oxidrive core (Rust)        │        │ oxidrived daemon (Rust)              │
   │ crypto, sync engine, client │        │ same core, runs without the window   │
   │ via flutter_rust_bridge     │        │ `oxidrive` CLI talks to it too       │
   └──────────────┬──────────────┘        └──────────────────┬───────────────────┘
                  └──────────── HTTPS (TLS 1.3, PQ key exchange) ──┘
                                         ▼
                               oxidrive-server (self-hosted)
```

- **Mobile** embeds the Rust core in the app process through `flutter_rust_bridge`.
- **Desktop** is a window over the `oxidrived` daemon. Sync keeps running when the window is
  closed or locked. The `oxidrive` CLI talks to the same daemon.
- **Bridge crate :** a new crate `oxisoft-drive-ffi` in the core repository exposes
  one high-level API (sign in, pair, unlock, list, pin offline, upload, download, backup
  status, devices, wipe) used by both the mobile bridge and the daemon's IPC. The app pins the
  core by release tag, never by branch.
- **Desktop IPC :** a local socket (Unix domain socket, named pipe on Windows)
  reachable only by the same OS user, plus a per-session token the daemon writes to a file
  readable only by that user.

## 4. Keys, lock and device trust

**App lock is always on and cannot be turned off.** PIN or biometric. The keys a device uses to
read data are wrapped by a hardware-backed key:

- iOS: Secure Enclave, keychain item usable only while the device is unlocked.
- Android: StrongBox where present, otherwise the TEE (Android Keystore), with user
  authentication required.
- macOS: Secure Enclave or login keychain; Windows: TPM-backed key (CNG) or Credential Manager;
  Linux: Secret Service.

On desktop the lock locks the window. The daemon unlocks its keys from the OS keychain when the
user logs in to the computer, so sync continues while the window is locked; the computer's own
login protects them. Headless servers using only the CLI unlock with a generated 256-bit
keystore key (core ticket DR-116).

**Adding a device:** scan a QR code shown on a device that is already signed in (the core's
pairing secret authenticates the exchange). The 24-word recovery phrase is the fallback when no
other device is available.

**Extreme cases, all in v1:**
- **Wrong PINs:** after a set number of wrong attempts the local keys are wiped.
- **Duress PIN:** opens an app that looks empty and silently wipes the local keys.
- **Remote wipe:** from any other device of the account (for example, pick the lost phone in
  the desktop app). The wipe command is signed by the sending device with the account's hybrid
  post-quantum signature (Ed25519 + ML-DSA-65), so the server cannot forge it, only deliver it.
- **Wipe always comes with revoke.** A thief can keep the phone offline so it never receives
  the wipe. The same action therefore revokes the device: the server refuses it from then on,
  and the keys of every folder it could read are rotated, so it can never read anything new.
  Files it already kept offline remain behind the always-on lock and the hardware keys.

## 5. Photo backup

- **Compressed copies by default,** made on the device; originals byte for byte (HEIC, RAW,
  Live Photos, video) as a setting. The app says clearly, where backup is turned on, that
  compressed mode is not a full-quality backup. Photo metadata (date, location) is kept inside
  the encryption.
- **Networks :** compressed copies over Wi-Fi and mobile data; originals over Wi-Fi
  only. Both are settings.
- **Write-only background upload .** Backup has to run while the app is locked, but a
  locked phone must not hold keys that can read anything. The background job therefore only
  encrypts new photos to the account's post-quantum public key and uploads them into an
  inbox. It cannot read or download anything, not even its own earlier uploads. The next time
  any device of the account is unlocked, it moves inbox items into the photo library and
  wraps their keys under the library's folder key. This needs a small core format addition
  (an inbox object type), core ticket DR-123.
- **Thumbnails** are made on the uploading device, encrypted with the file's own key, and padded
  to a few fixed sizes so their size does not hint at the content. The server never sees an
  image.
- **iOS** allows background work only in short windows the system grants (usually overnight
  while charging). Backup runs while the app is open and in those windows, and the app shows
  how many photos are still waiting. **Android** uses WorkManager, with a visible notification
  while a large backup runs.

## 6. Sync on mobile

The same Rust sync engine runs on mobile, limited to the paths kept offline on that device. A
pinned folder behaves like desktop sync for that branch. Everything else is listed from
encrypted metadata and downloaded on demand into a cache that is cleared under storage pressure.

**Wake-ups without Google services:** the app keeps the server's event connection open while it
runs. On Android, UnifiedPush can wake it in the background. Firebase is not used anywhere, as
the official F-Droid repository requires. **iOS push :** none in v1, because Apple
push needs a relay holding our Apple key, which a self-hosted server cannot have. Revisit later.

## 7. Encryption model the app relies on

Provided by the core, listed here so the app's assumptions are explicit:

- Every folder has its own key, wrapped by its parent folder's key; every file has its own
  content key (core ticket DR-121). A later sharing feature can share any branch without
  re-encrypting data, and nothing above the branch becomes readable.
- Hybrid post-quantum key wrapping (X25519 + ML-KEM-768) and hybrid signatures
  (Ed25519 + ML-DSA-65, core ticket DR-120). Symmetric encryption XChaCha20-Poly1305, hashing
  BLAKE3, all at 256 bits.
- The server sees no file contents, names or folder structure.

## 8. Hardening in the app

- Screenshots and screen recording blocked by default where the OS allows it (Android
  FLAG_SECURE, content hidden in the iOS app switcher, Windows display affinity, macOS window
  sharing off; Linux cannot block it). A setting allows them.
- The recovery phrase is shown once, never copied to the clipboard by the app, and the screen
  showing it is always protected.
- Logs are local only and never contain file names, paths or keys. A bug report is a manual
  action that shows the user the exact log before anything is sent.
- No third-party SDKs with network access. Every dependency is reviewed (cargo-vet on the Rust
  side, a pinned and reviewed `pubspec.lock` on the Dart side).

## 9. Distribution

- Mobile: Google Play, App Store, the OxiSoft F-Droid repository (fdroid.oxisoft.io) and the
  official F-Droid repository, which needs fully reproducible builds and no Google services.
- Desktop: signed GitHub releases with an SBOM and build provenance, plus Flathub, Homebrew and
  winget.
- Price: free and open source (AGPL-3.0-or-later), no in-app purchases.

## 10. Look and language

- The OxiSoft cyberpunk palette (the house style): no cyan, no animations, lists shown as tables.
- English in v1. All strings in ARB files from the first screen, so languages can be added
  without code changes.

## 11. Screens in v1 

1. First run: connect to a server, accept an invite or sign in, set the PIN, show the recovery
   phrase once.
2. Add device: show or scan the pairing QR code; recovery phrase fallback.
3. Lock screen (PIN, biometric, duress PIN).
4. Files: browse, upload, download, keep offline (file or folder).
5. Photos: grid from encrypted thumbnails, backup status and the number of photos waiting.
6. Devices: list, last seen, revoke and wipe.
7. Settings: backup quality and networks, screenshot setting, wrong-PIN limit, log viewer.
8. Desktop only: sync status of the daemon, paused or running, conflicts.

## 12. Build order 

Depends on the core finishing its format work first (threat model DR-117, hybrid signatures
DR-120, per-folder keys DR-121) and the daemon (DR-113).

1. **App foundation:** Flutter project for all five platforms, bridge crate, lock screen with
   hardware-wrapped keys, CI building every platform, reproducible Android build.
2. **Account and devices:** first run, QR pairing, recovery phrase, device list, revoke.
3. **Files:** browse, manual upload and download, keep offline for files and folders.
4. **Photos:** compressed and original backup, thumbnails, write-only background upload,
   restore.
5. **Extreme cases:** wrong-PIN wipe, duress PIN, remote wipe with revoke.
6. **Desktop:** window over the daemon, daemon status, tray icon.
7. **Release:** store listings, F-Droid metadata, signed desktop packages.

## 13. Core work this depends on

- The inbox format for write-only uploads (DR-123).
- Remote wipe and revoke protocol on the server (DR-124).
- Whether the bridge crate lives in the core repository  or here.
- iOS push, after v1.
