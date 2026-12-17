import 'package:apni_factory/model/order_window_models.dart';
import 'package:apni_factory/screens/widgets/cancel_order_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'userLoginIdKey': '30'});
  });

  group('OrderCancelWindow logic', () {
    test('allows cancellation within 24h when pending and not dispatched', () {
      final createdAt =
          DateTime.now().subtract(const Duration(hours: 2)).toIso8601String();
      final win = OrderCancelWindow.fromApiOrFallback(
        createdAt: createdAt,
        statuses: const ['Pending'],
      );
      expect(win.eligible, isTrue);
      expect(win.withinWindow, isTrue);
      expect(win.secondsRemaining, greaterThan(70000));
      expect(win.formattedRemainingTime, contains('h'));
    });

    test('blocks cancellation after 24h or once dispatched/cancelled', () {
      final oldCreatedAt =
          DateTime.now().subtract(const Duration(hours: 26)).toIso8601String();
      final expiredWin = OrderCancelWindow.fromApiOrFallback(
        createdAt: oldCreatedAt,
        statuses: const ['Pending'],
      );
      expect(expiredWin.eligible, isFalse);
      expect(expiredWin.withinWindow, isFalse);

      final freshCreatedAt =
          DateTime.now().subtract(const Duration(hours: 1)).toIso8601String();
      final dispatchedWin = OrderCancelWindow.fromApiOrFallback(
        createdAt: freshCreatedAt,
        statuses: const ['In Transit'],
      );
      expect(dispatchedWin.eligible, isFalse);
      expect(dispatchedWin.isDispatched, isTrue);
    });
  });

  group('OrderReturnExchangeWindow logic', () {
    test('activates 21-day window only after successful delivery', () {
      final beforeDelivery = OrderReturnExchangeWindow.fromApiOrFallback(
        statuses: [
          {
            'status': 'Pending',
            'created_at': DateTime.now()
                .subtract(const Duration(days: 2))
                .toIso8601String(),
          },
        ],
      );
      expect(beforeDelivery.delivered, isFalse);
      expect(beforeDelivery.eligible, isFalse);

      final deliveredFresh = OrderReturnExchangeWindow.fromApiOrFallback(
        statuses: [
          {
            'status': 'Delivered',
            'created_at': DateTime.now()
                .subtract(const Duration(days: 4))
                .toIso8601String(),
          },
        ],
      );
      expect(deliveredFresh.delivered, isTrue);
      expect(deliveredFresh.eligible, isTrue);
      expect(deliveredFresh.daysRemaining, greaterThanOrEqualTo(16));

      final deliveredExpired = OrderReturnExchangeWindow.fromApiOrFallback(
        statuses: [
          {
            'status': 'Delivered',
            'created_at': DateTime.now()
                .subtract(const Duration(days: 28))
                .toIso8601String(),
          },
        ],
      );
      expect(deliveredExpired.delivered, isTrue);
      expect(deliveredExpired.eligible, isFalse);
      expect(deliveredExpired.daysRemaining, equals(0));
    });
  });

  testWidgets(
      'CancelOrderBottomSheet lists common reasons and requires explanation for Other',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    String? submittedCode;
    String? submittedWhy;
    int? submittedCustomerId;

    final win = OrderCancelWindow.fromApiOrFallback(
      createdAt:
          DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
      statuses: const ['Pending'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  showCancelOrderBottomSheet(
                    context,
                    orderno: 'AF2026-TEST',
                    orderId: 56,
                    cancelWindow: win,
                    onSubmitOverride: ({
                      required String orderno,
                      int? orderId,
                      required int customerId,
                      required String reasonCode,
                      String? otherReason,
                    }) async {
                      submittedCode = reasonCode;
                      submittedWhy = otherReason;
                      submittedCustomerId = customerId;
                      return {
                        'ok': true,
                        'message': 'Order #$orderno cancelled successfully.',
                      };
                    },
                  );
                },
                child: const Text('Open Cancel'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Cancel Order'), findsOneWidget);
    expect(find.text('Ordered by mistake / duplicate order'), findsOneWidget);
    expect(
      find.text('Wrong product, shade, or pack size selected'),
      findsOneWidget,
    );
    expect(find.text('Other reason'), findsOneWidget);

    // Select Other reason -> should require "Why are you cancelling? *"
    await tester.ensureVisible(find.text('Other reason'));
    await tester.tap(find.text('Other reason'));
    await tester.pumpAndSettle();

    expect(find.text('Why are you cancelling? *'), findsOneWidget);

    // Tap Confirm Cancel with empty explanation -> validation error shown
    await tester.ensureVisible(find.text('Confirm Cancel'));
    await tester.tap(find.text('Confirm Cancel'));
    await tester.pumpAndSettle();

    expect(
      find.text('Please explain why you want to cancel this order.'),
      findsOneWidget,
    );
    expect(submittedCode, isNull);

    // Enter explanation and confirm -> submits cleanly
    await tester.enterText(
      find.byType(TextField),
      'Contractor changed project requirement',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Cancel'));
    await tester.pumpAndSettle();

    expect(submittedCode, equals('other'));
    expect(submittedWhy, equals('Contractor changed project requirement'));
    expect(submittedCustomerId, equals(30));
  });
}
