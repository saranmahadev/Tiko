import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/platform/device.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('DTA-8 a failing file picker becomes a plain message', () async {
    const channel = MethodChannel('tiko/device');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'file', message: 'No picker'),
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final device = AndroidDevice();
    final says = throwsA(
      isA<DeviceError>().having((e) => e.message, 'message', 'No picker'),
    );
    await expectLater(device.openFile(), says);
    await expectLater(device.pickFile(), says);
    await expectLater(device.saveFile('a', Uint8List(0)), says);
  });

  test('REL-8 what Dart asks, Android answers', () async {
    const channel = MethodChannel('tiko/device');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final asked = <String>{};
    messenger.setMockMethodCallHandler(channel, (call) async {
      asked.add(call.method);
      return switch (call.method) {
        'pickFile' => {'name': 'a.txt', 'bytes': Uint8List(1)},
        'openFile' => Uint8List(1),
        'takeLaunchAction' => 'add',
        'takeWidgetActions' => ['done:a'],
        _ => true,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final d = AndroidDevice();
    await d.openLink('https://example.org');
    await d.feedback('add', 'tick');
    await d.setSecure(true);
    expect(await d.biometricsAvailable(), isTrue);
    expect(await d.authenticate('why'), isTrue);
    expect(await d.saveFile('a', Uint8List(1)), isTrue);
    expect(await d.openFile(), hasLength(1));
    expect((await d.pickFile())!.$1, 'a.txt');
    expect(await d.requestNotifications(), isTrue);
    await d.schedule([Notice(1, DateTime(2027), 't', 'b')]);
    await d.updateWidgets('{}');
    expect(await d.takeWidgetActions(), ['done:a']);
    await d.widgetDone();
    expect(await d.takeLaunchAction(), 'add');

    final kotlin = Directory('android/app/src/main/kotlin/dev/tiko/tiko')
        .listSync()
        .map((f) => File(f.path).readAsStringSync())
        .join();
    expect(asked, hasLength(14));
    for (final method in asked) {
      expect(kotlin, contains('"$method" ->'), reason: method);
    }
  });

  testWidgets('WGT-5 Android can report a tap to the running app', (t) async {
    var applied = 0;
    var reloaded = 0;
    AndroidDevice().onWidgets(() async => applied++, () => reloaded++);
    for (final method in ['widgetActions', 'reload']) {
      await t.binding.defaultBinaryMessenger.handlePlatformMessage(
        'tiko/device',
        const StandardMethodCodec().encodeMethodCall(MethodCall(method)),
        (_) {},
      );
    }
    expect((applied, reloaded), (1, 1));
  });
}
