// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'OxiDrive';

  @override
  String get lockTitle => 'LOCKED';

  @override
  String get lockPrompt => 'Enter your PIN';

  @override
  String get lockPinLabel => 'PIN';

  @override
  String get lockUnlock => 'UNLOCK';

  @override
  String get lockWrongPin => 'Wrong PIN';

  @override
  String get lockNotSetUp =>
      'This device is not set up yet. Connect it to your server first.';

  @override
  String get lockHardwareUnavailable =>
      'No hardware key store found. OxiDrive cannot protect its keys on this device.';

  @override
  String lockHardwareLevel(String level) {
    return 'Key protection: $level';
  }

  @override
  String get hwSecureEnclave => 'Secure Enclave';

  @override
  String get hwStrongBox => 'StrongBox';

  @override
  String get hwTee => 'Trusted Execution Environment';

  @override
  String get hwTpm => 'TPM';

  @override
  String get hwOsKeychain => 'OS keychain';

  @override
  String get hwNone => 'none';

  @override
  String get homeUnlocked => 'Unlocked';

  @override
  String get homeLock => 'LOCK';
}
