import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme.dart';
import 'vault.dart';

String protectionName(AppLocalizations l, KeyProtection p) => switch (p) {
  KeyProtection.secureEnclave => l.hwSecureEnclave,
  KeyProtection.strongBox => l.hwStrongBox,
  KeyProtection.tee => l.hwTee,
  KeyProtection.tpm => l.hwTpm,
  KeyProtection.osKeychain => l.hwOsKeychain,
  KeyProtection.none => l.hwNone,
};

/// Always-on lock screen. There is no setting that skips it.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.vault, required this.onUnlocked});

  final Vault vault;
  final VoidCallback onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _pin = TextEditingController();
  KeyProtection? _protection;
  UnlockOutcome? _last;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.vault.protection().then((p) {
      if (mounted) setState(() => _protection = p);
    });
  }

  @override
  void dispose() {
    _pin.clear();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _pin.text.isEmpty) return;
    setState(() => _busy = true);
    final pin = _pin.text;
    _pin.clear();
    final outcome = await widget.vault.unlock(pin);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _last = outcome;
    });
    if (outcome == UnlockOutcome.unlocked) widget.onUnlocked();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final message = switch (_last) {
      UnlockOutcome.wrongPin => (l.lockWrongPin, OxiColors.red),
      UnlockOutcome.notSetUp => (l.lockNotSetUp, OxiColors.orange),
      UnlockOutcome.hardwareUnavailable => (
        l.lockHardwareUnavailable,
        OxiColors.red,
      ),
      _ => null,
    };
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.lockTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: OxiColors.blueHi,
                    fontSize: 22,
                    letterSpacing: 6,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l.lockPrompt,
                  style: const TextStyle(color: OxiColors.muted),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('lock.pin'),
                  controller: _pin,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: false,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(labelText: l.lockPinLabel),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('lock.unlock'),
                  onPressed: _busy ? null : _submit,
                  child: Text(l.lockUnlock),
                ),
                if (message != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    message.$1,
                    key: const Key('lock.message'),
                    style: TextStyle(color: message.$2),
                  ),
                ],
                const SizedBox(height: 24),
                if (_protection != null)
                  Text(
                    l.lockHardwareLevel(protectionName(l, _protection!)),
                    key: const Key('lock.protection'),
                    style: TextStyle(
                      color: _protection == KeyProtection.none
                          ? OxiColors.red
                          : OxiColors.green,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
