import 'dart:async';
import 'dart:developer';
import 'package:apni_factory/api_services/creator_api_services.dart';
import 'package:apni_factory/model/get_otp_model.dart';
import 'package:apni_factory/model/gst_error_verification_model.dart';
import 'package:apni_factory/model/gst_verification_model.dart';
import 'package:apni_factory/model/sign_up_model.dart';
import 'package:apni_factory/model/verify_otp_model.dart';
import 'package:apni_factory/screens/sign_in.dart';
import 'package:apni_factory/utils.dart';
import 'package:flutter/material.dart';

class SignUpProvider extends ChangeNotifier {
  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  TextEditingController mobileNumberController = TextEditingController();
  TextEditingController confirmPasswordController = TextEditingController();
  TextEditingController nameController = TextEditingController();

  bool loadingSignUp = false;
  bool isPasswordVisible = true;
  bool isConfirmPasswordVisible = true;
  // final FirebaseAuth auth = FirebaseAuth.instance;
  // User? user;
  // GoogleSignIn googleSignIn = GoogleSignIn(
  //
  //
  // );

  // void authChange() {
  //   auth.authStateChanges().listen((event) {
  //     user = event;
  //   });
  //   notifyListeners();
  // }

  // Future<void> handleGoogleSignUp({
  //   required double height,
  //   required BuildContext context,
  // }) async {
  //   try {
  //     GoogleAuthProvider _googleAuthProvider = GoogleAuthProvider();
  //     await auth.signInWithProvider(_googleAuthProvider);
  //     if (user != null) {
  //       user!.getIdToken().then((value) {
  //         log(value.toString());
  //       });
  //       loadingSignUp = true;
  //       SignUpModel? signUpModel = await CreatorApiServices.signUpDetails(
  //           context,
  //           name: user?.displayName ?? "",
  //           email: user?.email ?? "",
  //           mobileNo: user?.phoneNumber ?? "",
  //           password: null,
  //           regby: "google",
  //           gstPan: null,
  //           whatsappNumber: null);
  //       log("message");
  //       notifyListeners();
  //       log(signUpModel.toString());
  //       if (signUpModel != null && signUpModel.code == 100) {
  //         log(signUpModel.toString());
  //         loadingSignUp = false;
  //         bool userName =
  //             await SharedPref.setUserName(signUpModel.data!.name.toString());
  //         bool userEmailId = await SharedPref.setUserEmailId(
  //             signUpModel.data!.email.toString());
  //         bool userLoginId =
  //             await SharedPref.setUserLoginId(signUpModel.data!.id.toString());
  //         if (userLoginId && userName && userEmailId) {
  //           Navigator.push(context, MaterialPageRoute(
  //             builder: (context) {
  //               return AllScreen();
  //             },
  //           ));
  //         }

  //         notifyListeners();
  //       } else if (signUpModel != null && signUpModel.code == 500) {
  //         loadingSignUp = false;
  //         Utils.commonSnackBar(context,
  //             height: height, message: signUpModel.msg.toString());
  //         notifyListeners();
  //       } else {
  //         loadingSignUp = false;
  //         Utils.commonSnackBar(context,
  //             height: height, message: "Something Went Wrong");
  //         notifyListeners();
  //       }

  //       log(user!.email.toString());
  //       log(user?.displayName ?? "");
  //       log(user?.phoneNumber ?? "");
  //       notifyListeners();
  //     }
  //     notifyListeners();
  //   } catch (e) {
  //     log("google sign up error: ${e.toString()}");
  //   }
  //   notifyListeners();
  // }


  String _lastMobileText = '';

  void onMobileChanged() {
    final current = mobileNumberController.text.trim();
    if (current == _lastMobileText) {
      return;
    }
    _lastMobileText = current;
    isMobileOtpVerified = false;
    isMobileOtpReceived = false;
    mobileOtpController.clear();
    notifyListeners();
  }

  void passwordVisibility() {
    isPasswordVisible = !isPasswordVisible;
    notifyListeners();
  }

  void confirmPasswordVisibility() {
    isConfirmPasswordVisible = !isConfirmPasswordVisible;
    notifyListeners();
  }

  Future<void> signUp(double height,
      {required BuildContext context,
      String? name,
      String? email,
      String? password,
      String? mobileNumber,
      String? confirmPassword,
      required String regby}) async {
    try {
      if (name != null &&
          name.isNotEmpty &&
          email != null &&
          email.isNotEmpty &&
          password != null &&
          password.isNotEmpty &&
          mobileNumber != null &&
          mobileNumber.isNotEmpty &&
          confirmPassword != null &&
          confirmPassword.isNotEmpty) {
        if (password.length >= 6) {
          if (email.isValidEmail()) {
            if (password == confirmPassword) {
              if (isEmailOtpvVerified == true) {
                if (isMobileOtpVerified == true) {
                  loadingSignUp = true;
                  notifyListeners();
                  SignUpModel? signUpModel =
                      await CreatorApiServices.signUpDetails(
                    context,
                    name: name,
                    email: email,
                    mobileNo: mobileNumber,
                    password: password,
                    regby: regby,
                    // gstPan: gstPan,
                  );
                  notifyListeners();
                  if (signUpModel != null && signUpModel.code == 100) {
                    loadingSignUp = false;
                    notifyListeners();
                    nameController.clear();
                    emailController.clear();
                    mobileNumberController.clear();
                    passwordController.clear();
                    confirmPasswordController.clear();

                    Navigator.push(context, MaterialPageRoute(
                      builder: (context) {
                        return SignInScreen();
                      },
                    ));

                    notifyListeners();
                  } else if (signUpModel != null && signUpModel.code == 500) {
                    loadingSignUp = false;
                    Utils.commonSnackBar(context,
                        height: height, message: signUpModel.msg.toString());
                    notifyListeners();
                  } else {
                    loadingSignUp = false;

                    notifyListeners();
                  }
                } else {
                  loadingSignUp = false;
                  Utils.commonSnackBar(context,
                      height: height, message: "Please verify your mobile number via OTP.");
                  notifyListeners();
                }
              } else {
                loadingSignUp = false;
                Utils.commonSnackBar(context,
                    height: height, message: "Please verify your email address via OTP.");
                notifyListeners();
              }
            } else {
              loadingSignUp = false;
              Utils.commonSnackBar(context,
                  height: height,
                  message: "Passwords do not match. Please re-enter carefully.");
              notifyListeners();
            }
          } else {
            loadingSignUp = false;
            Utils.commonSnackBar(context,
                height: height, message: "Please enter a valid email address.");
            notifyListeners();
          }
        } else {
          loadingSignUp = false;
          Utils.commonSnackBar(context,
              height: height, message: "Password must be at least 6 characters long.");
          notifyListeners();
        }
      } else {
        Utils.commonSnackBar(context,
            height: height, message: "Please fill in all required registration details.");
        notifyListeners();
      }
    } catch (e) {
      log("signup error: ${e.toString()}");
    }
    notifyListeners();
  }

  TextEditingController emailOtpController = TextEditingController();
  bool isEmailOtpReceived = false;
  GetOtpModel? getOtpModel;
  bool loadingGetEmailOtp = false;
  Future<void> getEmailOtp(
    double height, {
    required BuildContext context,
    String? email,
  }) async {
    final cleanEmail = (email ?? '').trim();
    if (cleanEmail.isEmpty) {
      Utils.commonSnackBar(context,
          height: height, message: "Please enter a valid email address.");
      notifyListeners();
      return;
    }

    loadingGetEmailOtp = true;
    notifyListeners();
    try {
      final GetOtpModel? resp = await CreatorApiServices.getOtpDetails(
        context,
        email: cleanEmail,
        sendon: "email",
      );
      if (resp != null && (resp.code == 100 || resp.status == true)) {
        isEmailOtpReceived = true;
        Utils.commonSnackBar(context,
            height: height,
            message: resp.msg ?? "Verification OTP sent to your email.");
      } else if (resp != null) {
        Utils.commonSnackBar(context,
            height: height,
            message: resp.msg ?? "Unable to send email OTP.");
      } else {
        Utils.commonSnackBar(context,
            height: height,
            message: "Unable to send email OTP right now. Please try again.");
      }
    } catch (e) {
      log("get otp error: ${e.toString()}");
      Utils.commonSnackBar(context,
          height: height,
          message: "Unable to send email OTP right now. Please try again.");
    } finally {
      loadingGetEmailOtp = false;
      notifyListeners();
    }
  }

  VerifyOtpModel? verifyOtpModel;
  bool loadingVerifyEmailOtp = false;
  bool isEmailOtpvVerified = false;
  Future<void> verifyEmailOtp(double height,
      {required BuildContext context, String? email, String? otp}) async {
    final cleanEmail = (email ?? '').trim();
    final cleanOtp = (otp ?? '').trim();
    if (cleanEmail.isEmpty || cleanOtp.isEmpty) {
      Utils.commonSnackBar(context,
          height: height,
          message: "Please enter your email address and verification OTP.");
      notifyListeners();
      return;
    }

    loadingVerifyEmailOtp = true;
    notifyListeners();
    try {
      verifyOtpModel = await CreatorApiServices.verifyOtpDetails(context,
          email: cleanEmail, otp: cleanOtp);

      if (verifyOtpModel != null &&
          (verifyOtpModel?.code == 100 || verifyOtpModel?.status == true)) {
        emailOtpController.clear();
        isEmailOtpReceived = false;
        isEmailOtpvVerified = true;
        Utils.commonSnackBar(context,
            height: height,
            message: verifyOtpModel!.msg ?? "OTP verified successfully.");
      } else if (verifyOtpModel != null) {
        Utils.commonSnackBar(context,
            height: height,
            message: verifyOtpModel?.msg ??
                "Invalid email OTP. Please check and try again.");
      } else {
        Utils.commonSnackBar(context,
            height: height,
            message: "Unable to verify email OTP right now. Please try again.");
      }
    } catch (e) {
      log("verify otp error: ${e.toString()}");
      Utils.commonSnackBar(context,
          height: height,
          message: "Unable to verify email OTP right now. Please try again.");
    } finally {
      loadingVerifyEmailOtp = false;
      notifyListeners();
    }
  }

  TextEditingController mobileOtpController = TextEditingController();
  bool isMobileOtpReceived = false;

  bool loadingGetMobileOtp = false;
  Future<void> getMobileOtp(double height,
      {required BuildContext context, String? mobile}) async {
    final cleanMobile = (mobile ?? '').trim();
    if (cleanMobile.isEmpty) {
      Utils.commonSnackBar(context,
          height: height,
          message: "Please enter a valid 10-digit WhatsApp mobile number.");
      notifyListeners();
      return;
    }

    loadingGetMobileOtp = true;
    notifyListeners();
    try {
      final GetOtpModel? resp = await CreatorApiServices.getOtpDetails(
        context,
        email: cleanMobile,
        sendon: "mobile",
      );
      if (resp != null && (resp.code == 100 || resp.status == true)) {
        isMobileOtpReceived = true;
        Utils.commonSnackBar(context,
            height: height,
            message: resp.msg ?? "OTP sent to your WhatsApp.");
      } else if (resp != null) {
        Utils.commonSnackBar(context,
            height: height,
            message: resp.msg ?? "Unable to send WhatsApp OTP.");
      } else {
        Utils.commonSnackBar(context,
            height: height,
            message: "Unable to send WhatsApp OTP right now. Please try again.");
      }
    } catch (e) {
      log("get otp error: ${e.toString()}");
      Utils.commonSnackBar(context,
          height: height,
          message: "Unable to send WhatsApp OTP right now. Please try again.");
    } finally {
      loadingGetMobileOtp = false;
      notifyListeners();
    }
  }

  bool loadingVerifyMobileOtp = false;
  bool isMobileOtpVerified = false;
  Future<void> verifyMobileOtp(double height,
      {required BuildContext context, String? mobile, String? otp}) async {
    final cleanMobile = (mobile ?? '').trim();
    final cleanOtp = (otp ?? '').trim();
    if (cleanMobile.isEmpty || cleanOtp.isEmpty) {
      Utils.commonSnackBar(context,
          height: height,
          message: "Please enter your mobile number and the 4-digit OTP.");
      notifyListeners();
      return;
    }

    loadingVerifyMobileOtp = true;
    notifyListeners();
    try {
      verifyOtpModel = await CreatorApiServices.verifyOtpDetails(context,
          email: cleanMobile, otp: cleanOtp);

      if (verifyOtpModel != null &&
          (verifyOtpModel?.code == 100 || verifyOtpModel?.status == true)) {
        mobileOtpController.clear();
        isMobileOtpReceived = false;
        isMobileOtpVerified = true;
        Utils.commonSnackBar(context,
            height: height,
            message: verifyOtpModel!.msg ?? "OTP verified successfully.");
      } else if (verifyOtpModel != null) {
        Utils.commonSnackBar(context,
            height: height,
            message: verifyOtpModel?.msg ??
                "Invalid mobile OTP. Please check and try again.");
      } else {
        Utils.commonSnackBar(context,
            height: height,
            message: "Unable to verify mobile OTP right now. Please try again.");
      }
    } catch (e) {
      log("verify otp error: ${e.toString()}");
      Utils.commonSnackBar(context,
          height: height,
          message: "Unable to verify mobile OTP right now. Please try again.");
    } finally {
      loadingVerifyMobileOtp = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    mobileNumberController.dispose();
    confirmPasswordController.dispose();
    nameController.dispose();
    emailOtpController.dispose();
    mobileOtpController.dispose();
    super.dispose();
  }
}

extension EmailValidator on String {
  bool isValidEmail() {
    return RegExp(
            r'^(([^<>()[\]\\.,;:\s@\"]+(\.[^<>()[\]\\.,;:\s@\"]+)*)|(\".+\"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$')
        .hasMatch(this);
  }
}
