import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiko/platform/device.dart';

import '../support/harness.dart';

Finder key(String k) => find.byKey(Key(k));
Finder text(String s) => find.text(s);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('STB-10 a failing file picker becomes a plain message', () async {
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

  testWidgets('STB-10 every file action says why it failed', (t) async {
    final h = Harness();
    h.device.fileError = 'No app here can choose files';
    h.deps.planner.add('Keep');
    await h.start(t);
    await tapAndSettle(t, find.byTooltip('Settings'));
    await tapAndSettle(t, text('Backup and restore'));
    for (final action in ['Restore a backup', 'Import tasks', 'JSON']) {
      if (action == 'JSON') await tapAndSettle(t, text('Export as a file'));
      await tapAndSettle(t, text(action));
      expect(text('No app here can choose files'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
    }
  });
}
