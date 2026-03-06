import 'package:flutter_test/flutter_test.dart';

import 'package:screenshot_sync_mobile/main.dart';

void main() {
  testWidgets('App loads connect screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ScreenshotSyncApp());

    // Verify the connect screen is shown
    expect(find.text('Screenshot Sync'), findsOneWidget);
    expect(find.text('Connect to your desktop to view screenshots'), findsOneWidget);
    expect(find.text('Connect'), findsOneWidget);
    expect(find.text('Auto-Discover'), findsOneWidget);
  });
}
