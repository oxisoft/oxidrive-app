import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'lock/core_vault.dart';
import 'lock/key_protection_probe.dart';
import 'lock/lock_screen.dart';
import 'lock/vault.dart';
import 'src/rust/api/drive.dart';
import 'src/rust/frb_generated.dart';
import 'theme.dart';

Future<void> main() async {
  // Load the core (oxidrive_bridge, built by cargokit) before the first frame; a missing or
  // broken native library fails here instead of behind an unlocked screen.
  await RustLib.init();
  // The lock screen asks the core where this device stands. Secrets stay in memory until the
  // platform key stores land, so every restart is a fresh, signed-out device.
  final device = DriveDevice.inMemory(deviceName: 'OxiDrive');
  runApp(
    OxiDriveApp(
      vault: CoreVault.device(device, probeProtection: probeKeyProtection),
    ),
  );
}

class OxiDriveApp extends StatefulWidget {
  const OxiDriveApp({super.key, required this.vault});

  final Vault vault;

  @override
  State<OxiDriveApp> createState() => _OxiDriveAppState();
}

class _OxiDriveAppState extends State<OxiDriveApp> with WidgetsBindingObserver {
  // Every start is locked; the lock cannot be turned off.
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Leaving the foreground locks again.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _lock();
    }
  }

  Future<void> _lock() async {
    await widget.vault.lock();
    if (mounted && _unlocked) setState(() => _unlocked = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
      debugShowCheckedModeBanner: false,
      theme: oxiTheme(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: _unlocked
          ? _UnlockedHome(onLock: _lock)
          : LockScreen(
              vault: widget.vault,
              onUnlocked: () => setState(() => _unlocked = true),
            ),
    );
  }
}

/// Placeholder until the Files and Photos screens (App 3, App 4).
class _UnlockedHome extends StatelessWidget {
  const _UnlockedHome({required this.onLock});

  final VoidCallback onLock;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l.homeUnlocked,
              key: const Key('home.unlocked'),
              style: const TextStyle(color: OxiColors.green),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              key: const Key('home.lock'),
              onPressed: onLock,
              child: Text(l.homeLock),
            ),
          ],
        ),
      ),
    );
  }
}
