// Asks the platform which hardware key store this device offers (DR-126 stage 5). It reports
// capability only: no key is created or used here. Anything unexpected (no backend on this
// platform yet, an unknown answer, a platform error) reads as KeyProtection.none, so the
// app never claims hardware it cannot prove.

import 'package:flutter/services.dart';

import 'vault.dart';

const vaultChannel = MethodChannel('io.oxisoft.oxidrive/vault');

KeyProtection parseKeyProtection(Object? value) => switch (value) {
  'secureEnclave' => KeyProtection.secureEnclave,
  'strongBox' => KeyProtection.strongBox,
  'tee' => KeyProtection.tee,
  'tpm' => KeyProtection.tpm,
  'osKeychain' => KeyProtection.osKeychain,
  _ => KeyProtection.none,
};

Future<KeyProtection> probeKeyProtection({
  MethodChannel channel = vaultChannel,
}) async {
  try {
    return parseKeyProtection(await channel.invokeMethod<String>('protection'));
  } on PlatformException {
    return KeyProtection.none;
  } on MissingPluginException {
    return KeyProtection.none;
  }
}
