import 'dart:typed_data';

import 'package:tiko/platform/device.dart';

class FakeDevice implements Device {
  final shared = <String>[];
  final saved = <String, Uint8List>{};
  Uint8List? picked;
  List<Notice> scheduled = [];
  List<String> widgetLines = [];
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
  bool ambientOn = false;
  @override
  Future<void> ambient(bool on) async => ambientOn = on;
  final opened = <String>[];
  @override
  Future<void> openLink(String url) async => opened.add(url);
  @override
  Future<void> shareText(String text) async => shared.add(text);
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
  @override
  Future<void> schedule(List<Notice> all) async => scheduled = all;
  @override
  Future<void> updateWidget(List<String> lines) async => widgetLines = lines;
  @override
  Future<String?> takeLaunchAction() async {
    final a = launch;
    launch = null;
    return a;
  }
}
