import 'package:apni_factory/model/verify_otp_model.dart';
import 'package:apni_factory/provider/sign_up_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('VerifyOtpModel safely parses tbl_otp payload where otp is a String', () {
    final json = <String, dynamic>{
      'status': true,
      'code': 100,
      'msg': 'OTP verified successfully.',
      'data': {
        'id': 12,
        'otpon': 'buyer@example.com',
        'otp': '4821',
        'created_at': '2026-12-17 12:40:00',
        'updated_at': '2026-12-17 12:40:00',
      },
    };

    final model = VerifyOtpModel.fromJson(json);
    expect(model.status, isTrue);
    expect(model.code, equals(100));
    expect(model.msg, equals('OTP verified successfully.'));
    expect(model.data, isNotNull);
    expect(model.data!.id, equals(12));
    expect(model.data!.otp, equals(4821));
    expect(model.data!.otpon, equals('buyer@example.com'));
  });

  test('VerifyOtpModel handles non-Map data and String code cleanly', () {
    final model = VerifyOtpModel.fromJson({
      'status': 'false',
      'code': '404',
      'msg': 'No active OTP found.',
      'data': [],
    });

    expect(model.status, isFalse);
    expect(model.code, equals(404));
    expect(model.data, isNull);
  });

  testWidgets(
      'SignUpProvider verifyEmailOtp resets loadingVerifyEmailOtp cleanly',
      (WidgetTester tester) async {
    final provider = SignUpProvider();
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                provider.verifyEmailOtp(800, context: context, email: '', otp: '');
              },
              child: const Text('Verify Empty'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Verify Empty'));
    await tester.pumpAndSettle();

    expect(provider.loadingVerifyEmailOtp, isFalse);
    expect(provider.isEmailOtpvVerified, isFalse);
  });
}
