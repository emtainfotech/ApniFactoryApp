import 'package:apni_factory/api_services/creator_api_services.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/textstyle.dart';
import 'package:apni_factory/res/widgets/round_button.dart';
import 'package:apni_factory/screens/all_screen.dart';
import 'package:apni_factory/screens/order_history_screen.dart';
import 'package:apni_factory/shared_pref.dart';
import 'package:apni_factory/utils.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class PaymentSuccessfulScreen extends StatefulWidget {
  final String? orderNo;
  const PaymentSuccessfulScreen({super.key, this.orderNo});

  @override
  State<PaymentSuccessfulScreen> createState() =>
      _PaymentSuccessfulScreenState();
}

class _PaymentSuccessfulScreenState extends State<PaymentSuccessfulScreen> {
  bool _sendingWhatsapp = false;

  Future<void> _sendOrderConfirmationTemplate(double height) async {
    setState(() => _sendingWhatsapp = true);
    try {
      final String customerId = await SharedPref.getUserLoginId();
      final String mobile = await SharedPref.getUserMobile();
      final String orderNo = widget.orderNo?.trim().isNotEmpty == true
          ? widget.orderNo!.trim()
          : 'RECENT-ORDER';
      final res = await CreatorApiServices.sendWhatsappTemplate(
        actionon: 'order_placed',
        customerId: customerId,
        mobile: mobile,
        orderNo: orderNo,
        status: 'Order Placed',
        note: 'Thank you for shopping with Apni Factory.',
      );
      if (!mounted) return;
      Utils.commonSnackBar(
        context,
        height: height,
        message: res['ok'] == true
            ? 'WhatsApp confirmation template sent!'
            : (res['message']?.toString() ??
                'Could not send WhatsApp confirmation'),
      );
    } finally {
      if (mounted) {
        setState(() => _sendingWhatsapp = false);
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
        body: Padding(
      padding: EdgeInsets.symmetric(horizontal: width / 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image(
            image: AssetImage(
              "assets/images/check-mark.png",
            ),
            height: height / 10,
          ),
          SizedBox(
            height: height / 26.6,
          ),
          Text(
            "Order Placed",
            style: AppTextStyle.poppinsMedium20(
                context: context, fontWeight: FontWeight.w600),
          ),
          SizedBox(
            height: height / 70,
          ),
          Center(
            child: Text.rich(
              textAlign: TextAlign.center,
              TextSpan(
                text: 'Your order has been placed successfully. ',
                style: AppTextStyle.poppinsRegular14(
                    fontWeight: FontWeight.w400,
                    context: context,
                    color: AppColors.secondaryColor),
                children: [
                  TextSpan(
                    text: 'Order History',
                    style: AppTextStyle.poppinsRegular14(
                        fontWeight: FontWeight.w400,
                        context: context,
                        color: AppColors.primaryColor),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (context) {
                            return OrderHistoryScreen();
                          },
                        ));
                      },
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: height / 70,
          ),
          Center(
            child: Text.rich(
              textAlign: TextAlign.center,
              TextSpan(
                text: 'Get delivery by ',
                style: AppTextStyle.poppinsRegular14(
                    fontWeight: FontWeight.w200,
                    context: context,
                    color: AppColors.secondaryColor),
                children: [
                  TextSpan(
                    text: 'Mon, 06 Feb - Thu, 09 Feb',
                    style: AppTextStyle.poppinsRegular14(
                        fontWeight: FontWeight.w400,
                        context: context,
                        color: AppColors.secondaryColor),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () {
                        print('Sign up tapped');
                      },
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: height / 90,
          ),
          // Center(
          //   child: TextButton(
          //       onPressed: () {
          //         Navigator.push(context, MaterialPageRoute(builder: (context) {
          //           return TrackOrderScreen(orderid: orderid);
          //         },));
          //       },
          //       child: Text(
          //         "Track My Order",
          //         style: AppTextStyle.poppinsRegular14(
          //             fontWeight: FontWeight.w400,
          //             context: context,
          //             color: AppColors.primaryColor),
          //       )),
          // ),
          SizedBox(
            height: height / 28,
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: width / 10),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _sendingWhatsapp
                    ? null
                    : () => _sendOrderConfirmationTemplate(height),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF15803D),
                  side: const BorderSide(color: Color(0xFF16A34A)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _sendingWhatsapp
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.chat_rounded, size: 18),
                label: Text(
                  _sendingWhatsapp
                      ? "Sending WhatsApp..."
                      : "Send Order Copy on WhatsApp",
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
          SizedBox(
            height: height / 60,
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: width / 10),
            child: RoundButton(
              title: "Continue Shopping",
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) {
                  return AllScreen();
                },));
              },
            ),
          ),
        ],
      ),
    ));
  }
}
