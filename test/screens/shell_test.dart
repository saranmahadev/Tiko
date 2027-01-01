import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  testWidgets('LST-1 the bar holds four places and add', (t) async {
    await Harness().start(t);
    for (final tab in ['Plan', 'Lists', 'Search', 'Today']) {
      await tapAndSettle(t, key('tab-$tab'));
      expect(key('screen-$tab'), findsOneWidget);
    }
    await tapAndSettle(t, key('add'));
    expect(text('New task'), findsOneWidget);
  });
}
