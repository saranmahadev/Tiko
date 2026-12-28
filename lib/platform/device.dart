import 'package:flutter/services.dart';

/// A notification to show at a time.
class Notice {
  const Notice(this.id, this.at, this.title, this.body);

  final int id;
  final DateTime at;
  final String title;
  final String body;
}

/// Something the phone could not do, in words for the person.
class DeviceError implements Exception {
  const DeviceError(this.message);

  final String message;
}

/// What Tiko asks of the phone. Faked in tests.
abstract class Device {
  Future<void> shareText(String text);

  /// Opens a web or mail link in another app.
  Future<void> openLink(String url);

  /// A quiet looping background sound for focus.
  Future<void> ambient(bool on);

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
  Future<void> updateWidget(List<String> lines);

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
  Future<void> ambient(bool on) => _channel.invokeMethod('ambient', {'on': on});
  @override
  Future<void> shareText(String text) =>
      _channel.invokeMethod('shareText', {'text': text});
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
  Future<void> updateWidget(List<String> lines) =>
      _channel.invokeMethod('updateWidget', {'lines': lines.join('\n')});
  @override
  Future<String?> takeLaunchAction() =>
      _channel.invokeMethod<String>('takeLaunchAction');
}
