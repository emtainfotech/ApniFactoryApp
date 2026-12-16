import 'package:apni_factory/model/home_screen_model.dart';
import 'package:apni_factory/res/widgets/app_update_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const channel = MethodChannel('com.app.apnifactory/bg_notif');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('isRemoteVersionNewer semantic version comparison works cleanly', () {
    expect(AppUpdateChecker.isRemoteVersionNewer('14.0.0', '15.0.0'), isTrue);
    expect(AppUpdateChecker.isRemoteVersionNewer('14.0.0', '14.1.0'), isTrue);
    expect(AppUpdateChecker.isRemoteVersionNewer('15.0.0', '15.0.0'), isFalse);
    expect(AppUpdateChecker.isRemoteVersionNewer('16.0.0', '15.0.0'), isFalse);
  });

  testWidgets('Shows popup for older version and hides after user updates',
      (tester) async {
    int mockVersionCode = 20;
    String mockVersionName = '14.0.0';

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getAppVersion') {
        return {
          'versionCode': mockVersionCode,
          'versionName': mockVersionName,
        };
      }
      return null;
    });

    const config = AppUpdateConfig(
      updateEnabled: true,
      forceUpdate: false,
      latestVersionCode: 21,
      latestVersionName: '15.0.0',
      title: 'New Update Available!',
      message: 'Faster performance and new features.',
    );

    late BuildContext capturedCtx;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) {
            capturedCtx = ctx;
            return const Scaffold(body: Text('Home'));
          },
        ),
      ),
    );

    // 1. Old version (20 < 21) -> shows Play Store Update dialog
    await AppUpdateChecker.checkAndPrompt(capturedCtx, homeConfig: config);
    await tester.pumpAndSettle();

    expect(find.text('New Update Available!'), findsOneWidget);
    expect(find.text('Update Now'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('New Update Available!'), findsNothing);

    // 2. Updated version (21 >= 21) -> never shows even with forceUpdate=true
    mockVersionCode = 21;
    mockVersionName = '15.0.0';
    const forceCfg = AppUpdateConfig(
      updateEnabled: true,
      forceUpdate: true,
      latestVersionCode: 21,
      latestVersionName: '15.0.0',
      title: 'New Update Available!',
    );
    await AppUpdateChecker.checkAndPrompt(capturedCtx, homeConfig: forceCfg);
    await tester.pumpAndSettle();
    expect(find.text('New Update Available!'), findsNothing);

    // 3. Disabled by Admin Panel -> never shows even on older version (20 < 21)
    mockVersionCode = 20;
    mockVersionName = '14.0.0';
    const disabledCfg = AppUpdateConfig(
      updateEnabled: false,
      forceUpdate: true,
      latestVersionCode: 21,
      latestVersionName: '15.0.0',
    );
    await AppUpdateChecker.checkAndPrompt(capturedCtx, homeConfig: disabledCfg);
    await tester.pumpAndSettle();
    expect(find.text('Update Now'), findsNothing);
  });
}
