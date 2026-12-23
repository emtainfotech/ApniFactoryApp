import 'package:apni_factory/api_services/notification_services.dart';
import 'package:apni_factory/provider/cart_screen_provider.dart';
import 'package:apni_factory/res/asset_image.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/screens/all_screen.dart';
import 'package:apni_factory/screens/payment_failure_screen.dart';
import 'package:apni_factory/screens/payment_successful_screen.dart';
import 'package:apni_factory/screens/sign_in.dart';
import 'package:apni_factory/shared_pref.dart';
import 'package:apni_factory/utils/payu_bridge.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SpalshScreen extends StatefulWidget {
  final Duration splashDelay;

  const SpalshScreen({
    super.key,
    this.splashDelay = const Duration(milliseconds: 800),
  });

  @override
  State<SpalshScreen> createState() => _SpalshScreenState();
}

class _SpalshScreenState extends State<SpalshScreen> {
  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    NotificationServices().init(context).catchError((_) {});

    final payuReturn = PayuBridge.consumeWebReturnParams();
    final bool isLoggedIn = await SharedPref.getIsLoggedIn();
    if (payuReturn == null && widget.splashDelay > Duration.zero) {
      await Future.delayed(widget.splashDelay);
    }

    if (!mounted) return;

    if (payuReturn != null) {
      final status = (payuReturn['pay_status'] ?? '').toLowerCase();
      final orderNo = payuReturn['orderno'] ?? '';
      final msg = payuReturn['msg'] ?? '';
      if (status == 'success') {
        if (isLoggedIn) {
          try {
            await Provider.of<CartScreenProvider>(context, listen: false)
                .userCart(context: context, isSilent: true);
          } catch (_) {}
        }
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentSuccessfulScreen(
              orderNo: orderNo.isNotEmpty ? orderNo : null,
            ),
          ),
          (route) => false,
        );
        return;
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentFailureScreen(
              error: msg.isNotEmpty
                  ? msg
                  : 'Payment was cancelled or failed. Your cart items are still saved.',
            ),
          ),
          (route) => false,
        );
        return;
      }
    }

    if (isLoggedIn) {
      final qp = Uri.base.queryParameters;
      final deepScreen = qp['screen']?.trim();
      final deepScreenId = qp['screenid']?.trim();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => AllScreen()),
      );
      if (deepScreen != null && deepScreen.isNotEmpty && deepScreen != 'none') {
        Future.delayed(const Duration(milliseconds: 350), () {
          NotificationServices().handleNotificationNavigation({
            'screen': deepScreen,
            'screenid': deepScreenId ?? '',
          });
        });
      }
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => SignInScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      body: Center(
        child: Image.asset(
          AppAssetImage.logo,
          height: height / 15,
        ),
      ),
    );
  }
}
