import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/textstyle.dart';
import 'package:apni_factory/screens/all_screen.dart';
import 'package:apni_factory/screens/sign_in.dart';
import 'package:apni_factory/shared_pref.dart';
import 'package:flutter/material.dart';

class NetworkErrorScreen extends StatefulWidget {
  const NetworkErrorScreen({super.key});

  @override
  State<NetworkErrorScreen> createState() => _NetworkErrorScreenState();
}

class _NetworkErrorScreenState extends State<NetworkErrorScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
        body: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(
        Icons.cloud_off_outlined,
        color: AppColors.primaryColor,
        size: 70,
      ),
      const SizedBox(
        height: 18,
      ),
      Center(
        child: Text(
          "No Internet Connection",
          style: AppTextStyle.poppinsRegular14(
              context: context, color: AppColors.secondaryColor),
        ),
      ),
      const SizedBox(height: 8),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 32),
        child: Text(
          "Please check your mobile data or Wi-Fi connection and tap Retry.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
        ),
      ),
      const SizedBox(
        height: 28,
      ),
      InkWell(
          onTap: () {
            SharedPref.getUserLoginId().then((value) {
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => value.isNotEmpty ? AllScreen() : SignInScreen(),
                ),
                (route) => false,
              );
            });
          },
          child: Container(
              height: 50,
              width: 50,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryColor,
              ),
              child: const Icon(
                Icons.refresh_outlined,
                color: AppColors.whiteColor,
                size: 30,
              )))
    ]));
  }
}
