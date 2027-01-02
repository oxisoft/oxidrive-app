// End-to-end bridge test (DR-126): Dart -> flutter_rust_bridge -> oxidrive_bridge ->
// oxisoft-drive-ffi, on the host, against the real native library.
//
// Build it first, then point the test at it:
//   (cd rust && cargo build)
//   OXIDRIVE_BRIDGE_LIB=<cargo target dir>/debug/liboxidrive_bridge.so flutter test test_native
// It is kept out of test/ so the plain widget tests need no Rust toolchain.
import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oxidrive/src/rust/api/drive.dart';
import 'package:oxidrive/src/rust/frb_generated.dart';

void main() {
  setUpAll(() async {
    final path = Platform.environment['OXIDRIVE_BRIDGE_LIB'];
    if (path == null || path.isEmpty) {
      fail(
        'OXIDRIVE_BRIDGE_LIB is not set (path to the built oxidrive_bridge library)',
      );
    }
    await RustLib.init(externalLibrary: ExternalLibrary.open(path));
  });

  test('a fresh device is signed out, and lock keeps it so', () {
    final device = DriveDevice.inMemory(deviceName: 'bridge test');
    expect(device.accountState(), AccountState.signedOut);
    device.lock();
    expect(device.accountState(), AccountState.signedOut);
  });

  test('pairing codes are checked by the core', () {
    expect(isPairingCode(text: ''), isFalse);
    expect(isPairingCode(text: 'not a code'), isFalse);
    expect(isPairingCode(text: 'abc'), isFalse);
  });
}
