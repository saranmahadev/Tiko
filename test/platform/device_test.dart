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
}
