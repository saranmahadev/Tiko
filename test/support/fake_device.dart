import 'dart:typed_data';

import 'package:tiko/platform/device.dart';

class FakeDevice implements Device {
  final saved = <String, Uint8List>{};
  Uint8List? picked;
  List<Notice> scheduled = [];
  String widgets = '';
  final actions = <String>[];
  Future<void> Function()? widgetTapped;
  String? launch;
  bool secure = false;
  bool biometrics = false;
  bool accept = true;

  (String, Uint8List)? attachment;

  /// Set to make every file action fail with this message.
  String? fileError;
  void _files() {
    if (fileError case final message?) throw DeviceError(message);
  }

  @override
  Future<(String, Uint8List)?> pickFile() async {
    _files();
    return attachment;
  }

  final cues = <(String?, String?)>[];
  @override
  Future<void> feedback(String? sound, String? touch) async =>
      cues.add((sound, touch));
  final opened = <String>[];
  @override
  Future<void> openLink(String url) async => opened.add(url);
  @override
  Future<void> setSecure(bool on) async => secure = on;
  @override
  Future<bool> biometricsAvailable() async => biometrics;
  @override
  Future<bool> authenticate(String reason) async => accept;
  @override
  Future<bool> saveFile(String name, Uint8List bytes) async {
    _files();
    saved[name] = bytes;
    return true;
  }

  @override
  Future<Uint8List?> openFile() async {
    _files();
    return picked;
  }

  @override
  Future<bool> requestNotifications() async => accept;

  /// Set to make the phone refuse reminders.
  bool refuse = false;
  @override
  Future<void> schedule(List<Notice> all) async {
    if (refuse) throw const DeviceError('refused');
    scheduled = all;
  }

  @override
  Future<void> updateWidgets(String data) async => widgets = data;
  @override
  Future<List<String>> takeWidgetActions() async {
    final taken = [...actions];
    actions.clear();
    return taken;
  }

  @override
  void onWidgets(Future<void> Function() handler, void Function() reload) =>
      widgetTapped = handler;
  @override
  Future<void> widgetDone() async {}
  @override
  Future<String?> takeLaunchAction() async {
    final a = launch;
    launch = null;
    return a;
  }
}
