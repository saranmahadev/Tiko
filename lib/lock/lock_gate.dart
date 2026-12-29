import 'package:material_ui/material_ui.dart';

import '../app/cues.dart';
import '../app/deps.dart';
import '../data/lock.dart';
import '../design/theme.dart';
import '../domain/edit.dart';

/// Covers the app until the PIN is entered.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.deps, required this.child});

  final Deps deps;
  final Widget child;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> {
  late final _lock = widget.deps.lock;
  late bool _locked = _lock.enabled;
  late final AppLifecycleListener _lifecycle;
  DateTime? _left;
  final _pin = TextEditingController();
  String _error = '';
  bool _checking = false;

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
          // Messages and the keyboard would show over the lock.
          ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
          ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar();
          FocusManager.instance.primaryFocus?.unfocus();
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
    _pin.clear();
  });

  Future<void> _fingerprint() async {
    if (!_lock.biometrics) return;
    if (await widget.deps.device.authenticate('Unlock Tiko') && mounted) {
      _open();
    }
  }

  Future<void> _submit() async {
    if (_checking || _pin.text.isEmpty) return;
    _checking = true;
    final result = await _lock.attempt(_pin.text);
    _checking = false;
    if (!mounted) return;
    if (result == PinResult.right) {
      _open();
      return;
    }
    // Kept while waiting, so it need not be typed again.
    if (result == PinResult.wrong) _pin.clear();
    widget.deps.cues.play(Cue.error);
    setState(
      () => _error = result == PinResult.wait
          ? 'Too many tries. Wait a moment.'
          : 'That PIN is not right.',
    );
  }

  void _type(String digit) {
    if (_pin.text.length >= 12) return;
    Cues.tick(context);
    setState(() {
      _pin.text += digit;
      _error = '';
    });
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Offstage(offstage: _locked, child: widget.child),
      if (_locked) _pad(context),
    ],
  );

  Widget _pad(BuildContext context) {
    final tone = Tone.of(context);
    final text = Theme.of(context).textTheme;
    Widget key(Widget child, String name, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.all(6),
      child: Semantics(
        button: true,
        label: name,
        excludeSemantics: true,
        child: InkResponse(
          key: Key('pad-$name'),
          onTap: onTap,
          radius: 40,
          child: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tone.onHero.withValues(alpha: 0.08),
            ),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      ),
    );
    Widget digit(String d) => key(
      Text(d, style: text.headlineMedium!.copyWith(color: tone.onHero)),
      d,
      () => _type(d),
    );
    return Scaffold(
      backgroundColor: tone.hero,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 40, color: tone.onHero),
                const SizedBox(height: 16),
                Text(
                  'Enter your PIN',
                  style: text.titleLarge!.copyWith(color: tone.onHero),
                ),
                const SizedBox(height: 20),
                Semantics(
                  label: '${_pin.text.length} digits entered',
                  child: SizedBox(
                    height: 16,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < _pin.text.length.clamp(4, 12); i++)
                          Container(
                            width: 14,
                            height: 14,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i < _pin.text.length ? tone.onHero : null,
                              border: Border.all(
                                color: tone.onHero,
                                width: 1.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  height: 36,
                  child: Center(
                    child: Text(
                      _error,
                      style: text.bodyMedium!.copyWith(color: tone.onHero),
                    ),
                  ),
                ),
                for (final row in const ['123', '456', '789'])
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [for (final d in row.split('')) digit(d)],
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    key(
                      Icon(Icons.backspace_outlined, color: tone.onHero),
                      'delete',
                      () {
                        if (_pin.text.isEmpty) return;
                        setState(
                          () => _pin.text = _pin.text.substring(
                            0,
                            _pin.text.length - 1,
                          ),
                        );
                      },
                    ),
                    digit('0'),
                    key(
                      Icon(Icons.check, color: tone.onHero),
                      'unlock',
                      _submit,
                    ),
                  ],
                ),
                if (_lock.biometrics)
                  TextButton(
                    onPressed: _fingerprint,
                    child: Text(
                      'Use fingerprint',
                      style: TextStyle(color: tone.onHero),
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
