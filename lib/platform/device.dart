import 'package:flutter/services.dart';

import '../domain/notice.dart';

export '../domain/notice.dart';

/// Something the phone could not do, in words for the person.
class DeviceError implements Exception {
  const DeviceError(this.message);

  final String message;
}

/// What Tiko asks of the phone. Faked in tests.
abstract class Device {
  /// Opens a web or mail link in another app.
  Future<void> openLink(String url);

  /// A short sound and a touch pattern; either may be left out.
  Future<void> feedback(String? sound, String? touch);

  /// Blocks screenshots and the app-switcher preview.
  Future<void> setSecure(bool on);
  Future<bool> biometricsAvailable();
  Future<bool> authenticate(String reason);

  /// Lets the person choose where to save; false if they cancel.
  Future<bool> saveFile(String name, Uint8List bytes);

  /// The chosen file's content, or null if they cancel.
  Future<Uint8List?> openFile();

  /// The chosen file's name and content, or null if they cancel.
  Future<(String, Uint8List)?> pickFile();
  Future<bool> requestNotifications();

  /// Replaces whatever was scheduled before.
  Future<void> schedule(List<Notice> all);
  Future<void> updateWidgets(String data);

  /// What was tapped on the widgets and is still to be done, once.
  Future<List<String>> takeWidgetActions();

  /// Calls [handler] when a widget is tapped while the app is running, and
  /// [reload] when the data was changed behind its back.
  void onWidgets(Future<void> Function() handler, void Function() reload);

  /// Tells Android the background work is finished.
  Future<void> widgetDone();

  /// What a shortcut, widget, tile or share asked for, once.
  Future<String?> takeLaunchAction();
}

/// Talks to `MainActivity.kt`.
class AndroidDevice implements Device {
  static const _channel = MethodChannel('tiko/device');

  Future<bool> _yes(String method, [Object? args]) async =>
      await _channel.invokeMethod<bool>(method, args) ?? false;

  @override
  Future<void> openLink(String url) =>
      _channel.invokeMethod('openLink', {'url': url});
  @override
  Future<void> feedback(String? sound, String? touch) =>
      _channel.invokeMethod('feedback', {'sound': sound, 'touch': touch});
  @override
  Future<void> setSecure(bool on) =>
      _channel.invokeMethod('setSecure', {'on': on});
  @override
  Future<bool> biometricsAvailable() => _yes('biometricsAvailable');
  @override
  Future<bool> authenticate(String reason) =>
      _yes('authenticate', {'reason': reason});

  /// File actions fail for ordinary reasons; keep the reason readable.
  Future<T> _file<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException catch (e) {
      throw DeviceError(e.message ?? 'The file could not be used');
    }
  }

  @override
  Future<bool> saveFile(String name, Uint8List bytes) =>
      _file(() => _yes('saveFile', {'name': name, 'bytes': bytes}));
  @override
  Future<(String, Uint8List)?> pickFile() async {
    final m = await _file(
      () => _channel.invokeMapMethod<String, Object?>('pickFile'),
    );
    return m == null ? null : (m['name'] as String, m['bytes'] as Uint8List);
  }

  @override
  Future<Uint8List?> openFile() =>
      _file(() => _channel.invokeMethod<Uint8List>('openFile'));
  @override
  Future<bool> requestNotifications() => _yes('requestNotifications');
  @override
  Future<void> schedule(List<Notice> all) => _channel.invokeMethod('schedule', {
    'notices': [
      for (final n in all)
        {
          'id': n.id,
          'at': n.at.millisecondsSinceEpoch,
          'title': n.title,
          'body': n.body,
        },
    ],
  });
  @override
  Future<void> updateWidgets(String data) =>
      _channel.invokeMethod('updateWidgets', {'data': data});
  @override
  Future<List<String>> takeWidgetActions() async =>
      await _channel.invokeListMethod<String>('takeWidgetActions') ?? const [];
  @override
  void onWidgets(Future<void> Function() handler, void Function() reload) =>
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'widgetActions') await handler();
        if (call.method == 'reload') reload();
      });
  @override
  Future<void> widgetDone() => _channel.invokeMethod('widgetDone');
  @override
  Future<String?> takeLaunchAction() =>
      _channel.invokeMethod<String>('takeLaunchAction');
}
