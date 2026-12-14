import 'dart:async';
import 'dart:developer';

import 'package:apni_factory/api_services/creator_api_services.dart';
import 'package:apni_factory/api_services/notification_services.dart';
import 'package:apni_factory/model/get_otp_model.dart';
import 'package:apni_factory/model/login_model.dart';
import 'package:apni_factory/screens/all_screen.dart';

import 'package:apni_factory/shared_pref.dart';
import 'package:apni_factory/utils.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:flutter/material.dart';

class LoginProvider extends ChangeNotifier {
  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  TextEditingController mobileOtpController = TextEditingController();
  TextEditingController otpController = TextEditingController();
  bool loadingLogin = false;
  bool loadingOtp = false;
  bool isPasswordVisible = true;
  bool isOtpLoginMode = false;
  bool otpSent = false;
  int otpResendSeconds = 0;
  Timer? _otpTimer;
  StreamSubscription<User?>? _authSubscription;

  FirebaseAuth? get auth =>
      Firebase.apps.isEmpty ? null : FirebaseAuth.instance;
  User? user;
  void passwordVisibility() {
    isPasswordVisible = !isPasswordVisible;
    notifyListeners();
  }

  void toggleLoginMode(bool useOtp) {
    isOtpLoginMode = useOtp;
    notifyListeners();
  }

  void onMobileNumberChanged(String _) {
    if (otpSent) {
      otpSent = false;
      otpController.clear();
      notifyListeners();
    }
  }

  String _normalizeIndianMobile(String raw) {
    String digits = raw.replaceAll(RegExp(r'\D'), '').trim();
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return digits;
  }

  void _startOtpCountdown() {
    _otpTimer?.cancel();
    otpResendSeconds = 30;
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!hasListeners) {
        t.cancel();
        return;
      }
      if (otpResendSeconds <= 1) {
        otpResendSeconds = 0;
        t.cancel();
      } else {
        otpResendSeconds--;
      }
      notifyListeners();
    });
  }

  void authChange() {
    final firebaseAuth = auth;
    if (firebaseAuth == null) return;
    _authSubscription?.cancel();
    _authSubscription = firebaseAuth.authStateChanges().listen((event) {
      user = event;
    });
    notifyListeners();
  }

  Future<void> handleGoogleSignIn({
    required double height,
    required BuildContext context,
  }) async {
    try {
      final firebaseAuth = auth;
      if (firebaseAuth == null) {
        Utils.commonSnackBar(context,
            height: height, message: "Authentication service unavailable");
        return;
      }
      GoogleAuthProvider _googleAuthProvider = GoogleAuthProvider();
      await firebaseAuth.signInWithProvider(_googleAuthProvider);
      if (user != null) {
        user!.getIdToken().then((value) {
          log(value.toString());
        });
        loadingLogin = true;
        LoginModel? loginModel = await CreatorApiServices.loginDetails(context,
            email: user?.email ?? "", password: null);
        notifyListeners();
        if (loginModel != null && loginModel.code == 100) {
          emailController.clear();

          loadingLogin = false;
          bool userName =
              await SharedPref.setUserName(loginModel.data!.name.toString());
          bool userEmailId = await SharedPref.setUserEmailId(
              loginModel.data!.email.toString());

          bool userLoginId =
              await SharedPref.setUserLoginId(loginModel.data!.id.toString());
          if (userLoginId && userName && userEmailId) {
            Navigator.push(context, MaterialPageRoute(
              builder: (context) {
                return AllScreen();
              },
            ));
          }

          notifyListeners();
        } else if (loginModel != null && loginModel.code == 500) {
          loadingLogin = false;
          emailController.clear();

          Utils.commonSnackBar(context,
              height: height, message: loginModel.msg.toString());
          notifyListeners();
        } else {
          loadingLogin = false;
          if (context.mounted) {
            Utils.commonSnackBar(context,
                height: height,
                message: "Unable to sign in with Google right now. Please try again.");
          }
          notifyListeners();
        }
      }
    } catch (e) {
      log("google sign in error: ${e.toString()}");
    }
    notifyListeners();
  }

  FirebaseMessaging? get messaging =>
      Firebase.apps.isEmpty ? null : FirebaseMessaging.instance;
  Future<String> getDeviceToken() async {
    final fcm = messaging;
    if (fcm == null) return '';
    String? token = await fcm.getToken();
    return token ?? '';
  }

  Future<void> _completeLoginSession(
      BuildContext context, LoginModel loginModel) async {
    final bool userName =
        await SharedPref.setUserName(loginModel.data!.name.toString());
    final bool userEmailId =
        await SharedPref.setUserEmailId(loginModel.data!.email.toString());
    final bool userLoginId =
        await SharedPref.setUserLoginId(loginModel.data!.id.toString());
    final String mob = loginModel.data!.mobile?.toString() ?? '';
    if (mob.isNotEmpty) {
      await SharedPref.setUserMobile(mob);
    }
    await SharedPref.setIsLoggedIn(true);
    emailController.clear();
    passwordController.clear();
    mobileOtpController.clear();
    otpController.clear();
    otpSent = false;
    loadingLogin = false;

    if (userLoginId && userName && userEmailId && context.mounted) {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
        builder: (context) {
          return AllScreen();
        },
      ), (route) => false);
    }
  }

  Future<void> sendLoginOtp(
    double height, {
    required BuildContext context,
  }) async {
    final String mobile = _normalizeIndianMobile(mobileOtpController.text);
    if (mobile.length != 10) {
      Utils.commonSnackBar(context,
          height: height,
          message: 'Please enter a valid 10-digit WhatsApp mobile number.');
      return;
    }

    loadingOtp = true;
    notifyListeners();
    try {
      final GetOtpModel? res = await CreatorApiServices.getOtpDetails(
        context,
        email: mobile,
        sendon: 'mobile',
        purpose: 'login',
      );
      if (res != null && res.code == 100 && res.status == true) {
        otpSent = true;
        otpController.clear();
        _startOtpCountdown();
        if (context.mounted) {
          Utils.commonSnackBar(context,
              height: height,
              message: res.msg?.isNotEmpty == true
                  ? res.msg!
                  : 'OTP sent to your WhatsApp (+91 $mobile).');
        }
      } else if (context.mounted) {
        Utils.commonSnackBar(context,
            height: height,
            message: res?.msg?.isNotEmpty == true
                ? res!.msg!
                : 'Unable to send WhatsApp OTP right now. Please try again.');
      }
    } catch (e) {
      log('sendLoginOtp error: $e');
      if (context.mounted) {
        Utils.commonSnackBar(context,
            height: height,
            message: 'Unable to send WhatsApp OTP. Please check your connection and try again.');
      }
    } finally {
      loadingOtp = false;
      notifyListeners();
    }
  }

  Future<void> loginWithOtp(
    double height, {
    required BuildContext context,
  }) async {
    final String mobile = _normalizeIndianMobile(mobileOtpController.text);
    final String otp = otpController.text.replaceAll(RegExp(r'\D'), '').trim();
    if (mobile.length != 10 || otp.length != 4) {
      Utils.commonSnackBar(context,
          height: height,
          message: 'Please enter your 10-digit WhatsApp number and the 4-digit OTP.');
      return;
    }

    loadingLogin = true;
    notifyListeners();
    try {
      final String? token = await NotificationServices().getDeviceToken();
      final LoginModel? loginModel =
          await CreatorApiServices.loginWithOtpDetails(
        context,
        emailMobile: mobile,
        otp: otp,
        deviceId: token ?? '',
      );
      if (loginModel != null && loginModel.code == 100 && loginModel.data != null) {
        await _completeLoginSession(context, loginModel);
      } else {
        loadingLogin = false;
        if (context.mounted) {
          Utils.commonSnackBar(context,
              height: height,
              message: loginModel?.msg?.isNotEmpty == true
                  ? loginModel!.msg!
                  : 'Invalid or expired OTP. Please check the code and try again.');
        }
      }
    } catch (e) {
      loadingLogin = false;
      log('loginWithOtp error: $e');
      if (context.mounted) {
        Utils.commonSnackBar(context,
            height: height,
            message: 'Unable to verify OTP right now. Please try again.');
      }
    }
    notifyListeners();
  }

  Future<void> login(
    double height, {
    required BuildContext context,
    String? email,
    String? password,
  }) async {
    try {
      if (email != null &&
          email.isNotEmpty &&
          password != null &&
          password.isNotEmpty) {
        loadingLogin = true;
        String? token = await NotificationServices().getDeviceToken();
        log(token.toString());
        LoginModel? loginModel = await CreatorApiServices.loginDetails(context,
            email: email, password: password, deviceid: token);
        notifyListeners();
        if (loginModel != null && loginModel.code == 100 && loginModel.data != null) {
          await _completeLoginSession(context, loginModel);

          notifyListeners();
        } else if (loginModel != null && loginModel.code != 100) {
          loadingLogin = false;
          if (context.mounted) {
            Utils.commonSnackBar(context,
                height: height,
                message: loginModel.msg?.isNotEmpty == true
                    ? loginModel.msg!
                    : 'Incorrect email/mobile or password.');
          }
          notifyListeners();
        } else {
          loadingLogin = false;
          if (context.mounted) {
            Utils.commonSnackBar(context,
                height: height,
                message: "Unable to sign in right now. Please try again.");
          }
          notifyListeners();
        }
      } else {
        Utils.commonSnackBar(context,
            height: height,
            message: "Please enter your email or mobile number and password.");
        notifyListeners();
      }
    } catch (e) {
      loadingLogin = false;
      log("login error: ${e.toString()}");
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _otpTimer?.cancel();
    _authSubscription?.cancel();
    emailController.dispose();
    passwordController.dispose();
    mobileOtpController.dispose();
    otpController.dispose();
    super.dispose();
  }
}
