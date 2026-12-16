import 'package:apni_factory/model/order_model.dart';
import 'package:payu_checkoutpro_flutter/PayUConstantKeys.dart';
import 'package:payu_checkoutpro_flutter/payu_checkoutpro_flutter.dart';

abstract class PayuCallbacks {
  void generateHash(Map response);
  void onPaymentSuccess(dynamic response);
  void onPaymentFailure(dynamic response);
  void onPaymentCancel(Map? response);
  void onError(Map? response);
}

class _PayuProtocolProxy implements PayUCheckoutProProtocol {
  final PayuCallbacks callbacks;
  _PayuProtocolProxy(this.callbacks);

  @override
  generateHash(Map response) => callbacks.generateHash(response);

  @override
  onError(Map? response) => callbacks.onError(response);

  @override
  onPaymentCancel(Map? response) => callbacks.onPaymentCancel(response);

  @override
  onPaymentFailure(response) => callbacks.onPaymentFailure(response);

  @override
  onPaymentSuccess(response) => callbacks.onPaymentSuccess(response);
}

class PayuBridge {
  final PayuCallbacks callbacks;
  late final PayUCheckoutProFlutter _checkoutPro;

  PayuBridge(this.callbacks) {
    _checkoutPro = PayUCheckoutProFlutter(_PayuProtocolProxy(callbacks));
  }

  void hashGenerated({required Map hash}) {
    _checkoutPro.hashGenerated(hash: hash);
  }

  void openCheckout({
    required OrderModel orderModel,
    required String phone,
    required String surl,
    required String furl,
    required String environment,
  }) {
    final hp = orderModel.hashparameter!;
    final String merchantKey = (hp.key ?? '').trim();
    final String txnId = (hp.txnid ?? '').trim();
    final String amount = (hp.amount ?? '0.00').trim();
    final String productInfo = (hp.productinfo ?? '').trim().isNotEmpty
        ? hp.productinfo!.trim()
        : 'Order_$txnId';
    final String firstName =
        (hp.firstname ?? '').trim().isNotEmpty ? hp.firstname!.trim() : 'Buyer';
    final String email = (hp.email ?? '').trim().isNotEmpty
        ? hp.email!.trim()
        : 'buyer@apnifactory.com';
    final String userCred = '$merchantKey:$email';

    _checkoutPro.openCheckoutScreen(
      payUPaymentParams: {
        PayUPaymentParamKey.key: merchantKey,
        PayUPaymentParamKey.userCredential: userCred,
        PayUPaymentParamKey.transactionId: txnId,
        PayUPaymentParamKey.amount: amount,
        PayUPaymentParamKey.productInfo: productInfo,
        PayUPaymentParamKey.firstName: firstName,
        PayUPaymentParamKey.email: email,
        PayUPaymentParamKey.phone: phone,
        PayUPaymentParamKey.ios_surl: surl,
        PayUPaymentParamKey.ios_furl: furl,
        PayUPaymentParamKey.android_surl: surl,
        PayUPaymentParamKey.android_furl: furl,
        PayUPaymentParamKey.environment: environment,
        PayUPaymentParamKey.additionalParam: {
          PayUAdditionalParamKeys.udf1: (hp.udf1 ?? '').toString(),
          PayUAdditionalParamKeys.udf2: (hp.udf2 ?? '').toString(),
          PayUAdditionalParamKeys.udf3: (hp.udf3 ?? '').toString(),
          PayUAdditionalParamKeys.udf4: '',
          PayUAdditionalParamKeys.udf5: '',
        },
      },
      payUCheckoutProConfig: {
        PayUCheckoutProConfigKeys.merchantName: 'Apni Factory',
        'showExitConfirmationOnPaymentScreen': true,
      },
    );
  }

  static Map<String, String>? consumeWebReturnParams() => null;
}
