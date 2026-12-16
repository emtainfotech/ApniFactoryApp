import 'package:apni_factory/model/order_model.dart';

abstract class PayuCallbacks {
  void generateHash(Map response);
  void onPaymentSuccess(dynamic response);
  void onPaymentFailure(dynamic response);
  void onPaymentCancel(Map? response);
  void onError(Map? response);
}

class PayuBridge {
  final PayuCallbacks callbacks;
  PayuBridge(this.callbacks);

  void hashGenerated({required Map hash}) {}

  void openCheckout({
    required OrderModel orderModel,
    required String phone,
    required String surl,
    required String furl,
    required String environment,
  }) {}

  static Map<String, String>? consumeWebReturnParams() => null;
}
