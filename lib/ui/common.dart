import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../platform/device.dart';

Future<void> push(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

/// Says what happened and offers to take it back.
void undoBar(BuildContext context, Deps deps, String message) {
  final token = deps.store.undoToken;
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        persist: false,
        action: token == null
            ? null
            : SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  if (identical(deps.store.undoToken, token)) {
                    deps.store.undo();
                    return;
                  }
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Not undone: other things changed since.'),
                    ),
                  );
                },
              ),
      ),
    );
}

void say(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..removeCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

const silentReminders =
    'Notifications are off for Tiko, so reminders will not ring. '
    'Turn them on in Android settings.';

/// Asks to show notifications, and says so if that is refused.
Future<void> askToRing(BuildContext context, Deps deps) async {
  if (!await deps.device.requestNotifications() && context.mounted) {
    say(context, silentReminders);
  }
}

/// Shows that something slow is being done, and keeps taps away meanwhile.
Future<T> busy<T>(BuildContext context, String label, Future<T> work) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Expanded(child: Text(label)),
          ],
        ),
      ),
    ),
  );
  unawaited(navigator.push(route));
  try {
    return await work;
  } finally {
    // It may have gone already, with the screens under it.
    if (route.isActive) navigator.removeRoute(route);
  }
}

/// Asks before something that cannot be taken back.
Future<bool> confirm(
  BuildContext context,
  String title, {
  String? body,
  required String yes,
  String no = 'Cancel',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: body == null ? null : Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(no),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;

/// Asks for one line of text.
Future<String?> askText(
  BuildContext context,
  String title, {
  String initial = '',
  bool obscure = false,
}) async {
  var text = initial;
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        key: const Key('ask'),
        initialValue: initial,
        autofocus: true,
        obscureText: obscure,
        onChanged: (v) => text = v,
        onFieldSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, text.trim()),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

/// Runs a file action; if the phone cannot, says why and returns null.
Future<T?> fileAction<T>(BuildContext context, Future<T> Function() run) async {
  try {
    return await run();
  } on DeviceError catch (e) {
    if (context.mounted) say(context, e.message);
    return null;
  }
}

/// Going back asks first when there is something to lose.
class Guard extends StatelessWidget {
  const Guard({super.key, required this.dirty, required this.child});

  final bool Function() dirty;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) async {
      if (popped) return;
      final navigator = Navigator.of(context);
      if (!dirty() ||
          await confirm(
            context,
            'Discard what you typed?',
            yes: 'Discard',
            no: 'Keep editing',
          )) {
        navigator.pop();
      }
    },
    child: child,
  );
}

/// Rebuilds whenever the data changes.
class Watch extends StatelessWidget {
  const Watch(this.deps, this.builder, {super.key});

  final Deps deps;
  final Widget Function(BuildContext) builder;

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: deps.store, builder: (c, _) => builder(c));
}

Future<DateTime?> pickDay(
  BuildContext context,
  DateTime initial, {
  DateTime? first,
}) => showDatePicker(
  context: context,
  // The picker cannot open on a day it does not offer.
  initialDate: first != null && initial.isBefore(first) ? first : initial,
  firstDate: first ?? DateTime(initial.year - 2),
  lastDate: DateTime(initial.year + 10),
);
