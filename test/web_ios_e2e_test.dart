import 'package:apni_factory/main.dart';
import 'package:apni_factory/screens/payment_failure_screen.dart';
import 'package:apni_factory/screens/payment_successful_screen.dart';
import 'package:apni_factory/screens/sign_in.dart';
import 'package:apni_factory/screens/sign_up.dart';
import 'package:apni_factory/screens/splash_screen.dart';
import 'package:apni_factory/utils/payu_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('PayU bridge stub returns null safely on non-web targets',
      (WidgetTester tester) async {
    expect(PayuBridge.consumeWebReturnParams(), isNull);
  });

  testWidgets(
      'SignInScreen renders B2B UI, switches to WhatsApp OTP, and opens SignUpScreen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const MyApp(home: SignInScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('B2B ONLY'), findsOneWidget);
    expect(find.text('Email Address / Mobile'), findsOneWidget);
    expect(find.text('Sign In to Account'), findsOneWidget);

    // Switch to WhatsApp OTP mode
    await tester.tap(find.text('WhatsApp OTP'));
    await tester.pumpAndSettle();
    expect(find.text('Registered Mobile / WhatsApp Number'), findsOneWidget);
    expect(find.text('Send WhatsApp OTP'), findsOneWidget);

    // Navigate to Create Account (SignUpScreen)
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.text('Create Wholesale Account'), findsOneWidget);
    expect(find.text('10-Digit Mobile Number'), findsOneWidget);
  });

  testWidgets('PaymentSuccessfulScreen shows WhatsApp order button & Continue',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MyApp(home: PaymentSuccessfulScreen(orderNo: 'AF-E2E-101')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Order Placed'), findsOneWidget);
    expect(find.text('Send Order Copy on WhatsApp'), findsOneWidget);
    expect(find.text('Continue Shopping'), findsOneWidget);
  });

  testWidgets('PaymentFailureScreen displays cancellation reason & Try Again',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MyApp(
        home: PaymentFailureScreen(error: 'Payment cancelled by user'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Payment Failed'), findsOneWidget);
    expect(find.text('Payment cancelled by user'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);
  });

  testWidgets('SpalshScreen routes unauthenticated users to SignInScreen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MyApp(home: SpalshScreen(splashDelay: Duration.zero)),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.byType(SignInScreen), findsOneWidget);
  });
}
