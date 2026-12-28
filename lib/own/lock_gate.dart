import 'package:material_ui/material_ui.dart';

import '../domain/cue.dart';
import '../app/deps.dart';
import '../data/lock.dart';

/// Covers the app until the PIN is entered.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.deps, required this.child});

  final Deps deps;
  final Widget child;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> {
  late final _lock = Lock(widget.deps);
  late bool _locked = _lock.enabled;
  late final AppLifecycleListener _lifecycle;
  DateTime? _left;
  final _pin = TextEditingController();
  String _error = '';
  int _misses = 0;
  DateTime? _blockedUntil;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onPause: () => _left = widget.deps.store.clock(),
      onHide: () => _left ??= widget.deps.store.clock(),
      onResume: () {
        final away = _left;
        _left = null;
        if (away == null || !_lock.enabled) return;
        if (widget.deps.store.clock().difference(away).inSeconds >=
            _lock.after) {
          setState(() => _locked = true);
          _fingerprint();
        }
      },
    );
    if (_lock.secure) widget.deps.device.setSecure(true);
    if (_locked) _fingerprint();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _pin.dispose();
    super.dispose();
  }

  void _open() => setState(() {
    _locked = false;
    _error = '';
    _misses = 0;
    _pin.clear();
  });

  Future<void> _fingerprint() async {
    if (!_lock.biometrics) return;
    if (await widget.deps.device.authenticate('Unlock Tiko') && mounted) {
      _open();
    }
  }

  Future<void> _submit() async {
    final now = widget.deps.store.clock();
    if (_blockedUntil?.isAfter(now) ?? false) {
      setState(() => _error = 'Too many tries. Wait a moment.');
      return;
    }
    final ok = await _lock.check(_pin.text);
    if (!mounted) return;
    if (ok) {
      _open();
      return;
    }
    _pin.clear();
    // Slows down guessing.
    if (++_misses >= 5) {
      _blockedUntil = now.add(const Duration(seconds: 30));
      _misses = 0;
    }
    widget.deps.cues.play(Cue.error);
    setState(() => _error = 'That PIN is not right.');
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Offstage(offstage: _locked, child: widget.child),
      if (_locked)
        Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 40),
                  const SizedBox(height: 16),
                  const Text('Enter your PIN'),
                  const SizedBox(height: 16),
                  // No Navigator above this overlay, so no text toolbar.
                  Overlay.wrap(
                    child: SizedBox(
                      height: 80,
                      child: TextField(
                        key: const Key('pin'),
                        controller: _pin,
                        obscureText: true,
                        autofocus: true,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        enableInteractiveSelection: false,
                        onSubmitted: (_) => _submit(),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty) Text(_error),
                  FilledButton(
                    key: const Key('unlock'),
                    onPressed: _submit,
                    child: const Text('Unlock'),
                  ),
                  if (_lock.biometrics)
                    TextButton(
                      onPressed: _fingerprint,
                      child: const Text('Use fingerprint'),
                    ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}
