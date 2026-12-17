// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'package:apni_factory/config/api_config.dart';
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
  }) {
    final hp = orderModel.hashparameter;
    final String hash = (orderModel.hash ?? '').trim();
    if (hp == null || hash.isEmpty) {
      callbacks.onError({'errorMsg': 'Unable to initialize PayU checkout hash.'});
      return;
    }

    final String currentPath = html.window.location.pathname ?? '/';
    final String returnTarget = currentPath.startsWith('/app')
        ? '${html.window.location.origin}/app'
        : (currentPath.startsWith('/ios-app')
            ? '${html.window.location.origin}/ios-app/'
            : html.window.location.origin);
    final String encodedReturn = Uri.encodeComponent(returnTarget);
    final String webBase = ApiConfig.webBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final String webSurl = '$webBase/app/payu/success?return_to=$encodedReturn';
    final String webFurl = '$webBase/app/payu/failure?return_to=$encodedReturn';

    final String checkoutUrl = (orderModel.checkoutUrl ?? '').trim().isNotEmpty
        ? orderModel.checkoutUrl!.trim()
        : (environment == '1'
            ? 'https://test.payu.in/_payment'
            : 'https://secure.payu.in/_payment');

    final Map<String, String> fields = {
      'key': (hp.key ?? '').trim(),
      'txnid': (hp.txnid ?? '').trim(),
      'amount': (hp.amount ?? '0.00').trim(),
      'productinfo': (hp.productinfo ?? '').trim().isNotEmpty
          ? hp.productinfo!.trim()
          : 'Order_${hp.txnid ?? ''}',
      'firstname': (hp.firstname ?? '').trim().isNotEmpty
          ? hp.firstname!.trim()
          : 'Buyer',
      'email': (hp.email ?? '').trim().isNotEmpty
          ? hp.email!.trim()
          : 'buyer@apnifactory.com',
      'phone': phone,
      'udf1': (hp.udf1 ?? '').toString(),
      'udf2': (hp.udf2 ?? '').toString(),
      'udf3': (hp.udf3 ?? '').toString(),
      'udf4': '',
      'udf5': '',
      'surl': webSurl,
      'furl': webFurl,
      'hash': hash,
    };

    final form = html.FormElement()
      ..method = 'POST'
      ..action = checkoutUrl
      ..style.display = 'none';

    fields.forEach((k, v) {
      form.append(
        html.InputElement()
          ..type = 'hidden'
          ..name = k
          ..value = v,
      );
    });

    html.document.body?.append(form);
    form.submit();
  }

  static Map<String, String>? consumeWebReturnParams() {
    final uri = Uri.tryParse(html.window.location.href);
    if (uri == null) return null;
    final status = uri.queryParameters['pay_status'];
    if (status == null || status.isEmpty) return null;

    final res = <String, String>{
      'pay_status': status,
      'orderno': uri.queryParameters['orderno'] ?? '',
      'msg': uri.queryParameters['msg'] ?? '',
    };

    final cleanUri = uri.replace(queryParameters: const {});
    final nextHref = cleanUri.toString().replaceAll(RegExp(r'\?$'), '');
    html.window.history.replaceState(html.window.history.state, '', nextHref);
    return res;
  }
}
