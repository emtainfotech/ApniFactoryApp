import 'dart:developer';
import 'package:apni_factory/api_services/creator_api_services.dart';
import 'package:apni_factory/model/get_otp_model.dart';
import 'package:apni_factory/model/get_profile_model.dart';
import 'package:apni_factory/model/gst_verification_model.dart';
import 'package:apni_factory/model/update_profile_model.dart';
import 'package:apni_factory/shared_pref.dart';
import 'package:apni_factory/utils.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class YourProfileScreenProvider extends ChangeNotifier {
  bool loadingGetProfile = true;
  GetProfileModel? getProfileModel;
  TextEditingController emailController = TextEditingController();
  TextEditingController nameController = TextEditingController();
  TextEditingController mobileController = TextEditingController();
  TextEditingController locationController = TextEditingController();
  TextEditingController whatsappnoController = TextEditingController();
  TextEditingController gstorpanController = TextEditingController();
  TextEditingController mobileOtpController = TextEditingController();
  TextEditingController whatsappOtpController = TextEditingController();

  bool isYourProfileEnable = true;
  XFile? image;
  bool isPasswordVisible = true;
  String verifiedMobile = '';
  String verifiedWhatsapp = '';
  bool mobileOtpSent = false;
  bool whatsappOtpSent = false;
  bool loadingMobileOtpSend = false;
  bool loadingMobileOtpVerify = false;
  bool loadingWhatsappOtpSend = false;
  bool loadingWhatsappOtpVerify = false;

  String _digits10(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
  }

  bool get isMobileVerified =>
      isValidMobile(_digits10(mobileController.text)) &&
      _digits10(mobileController.text) == _digits10(verifiedMobile);

  bool get isWhatsappVerified =>
      isValidMobile(_digits10(whatsappnoController.text)) &&
      _digits10(whatsappnoController.text) == _digits10(verifiedWhatsapp);

  void onNumberEdited() {
    notifyListeners();
  }

  void pickCameraImage() async {
    final XFile? selectedImages =
        await ImagePicker().pickImage(source: ImageSource.camera);
    if (selectedImages != null) {
      image = selectedImages;
    }
    notifyListeners();
  }

  void pickGalleryImage() async {
    final XFile? selectedImages =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (selectedImages != null) {
      image = selectedImages;
    }
    notifyListeners();
  }

  void enableTextField() {
    isYourProfileEnable = !isYourProfileEnable;
    notifyListeners();
  }

  void passwordVisibility() {
    isPasswordVisible = !isPasswordVisible;
    notifyListeners();
  }

  Future<void> getProfile({
    required BuildContext context,
  }) async {
    try {
      loadingGetProfile = true;
      getProfileModel = await CreatorApiServices.getProfileDetails(context);
      notifyListeners();
      if (getProfileModel != null && getProfileModel!.code == 100) {
        emailController.text = getProfileModel?.data?.email ?? "";
        nameController.text = getProfileModel?.data?.name ?? "";
        mobileController.text = getProfileModel?.data?.mobile ?? "";
        final rawLoc = (getProfileModel?.data?.location ?? "").trim();
        locationController.text = (rawLoc.toUpperCase() == 'NA') ? "" : rawLoc;
        whatsappnoController.text = getProfileModel?.data?.whatsappno ?? "";
        gstorpanController.text = getProfileModel?.data?.gstorpan ?? "";
        gstverified = getProfileModel?.data?.isGstVerified ?? false;
        verifiedMobile = _digits10(mobileController.text);
        verifiedWhatsapp = _digits10(whatsappnoController.text);
        mobileOtpSent = false;
        whatsappOtpSent = false;
        await SharedPref.setUserName(nameController.text.trim());
        await SharedPref.setUserEmailId(emailController.text.trim());
        await SharedPref.setUserImage((getProfileModel?.data?.image ?? '').trim());
        if (verifiedWhatsapp.isNotEmpty) {
          await SharedPref.setUserMobile(verifiedWhatsapp);
        } else if (verifiedMobile.isNotEmpty) {
          await SharedPref.setUserMobile(verifiedMobile);
        }
        loadingGetProfile = false;

        notifyListeners();
      } else {
        loadingGetProfile = false;
        notifyListeners();
      }
    } catch (e) {
      loadingGetProfile = false;
      log("get profile error: ${e.toString()}");
    }
    notifyListeners();
  }

  bool isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
    );
    return emailRegex.hasMatch(email);
  }

  bool isValidMobile(String mobile) {
    final mobileRegex = RegExp(r'^[6-9]\d{9}$'); // Indian mobile
    return mobileRegex.hasMatch(mobile);
  }

  bool isValidPAN(String pan) {
    final panRegex = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]{1}$');
    return panRegex.hasMatch(pan);
  }

  bool gstverified = false;
  bool isValidGST(String gst) {
    final gstRegex =
        RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$');
    return gstRegex.hasMatch(gst);
  }

  bool loadingGstVerification = false;

  Future<void> gstVerification(double height,
      {required BuildContext context, String? gstorpan}) async {
    try {
      if (gstorpan == null || gstorpan.isEmpty) {
        Utils.commonSnackBar(context,
            height: height, message: "Please enter your 15-character GSTIN number.");
        return;
      }

      if (!isValidGST(gstorpan.trim().toUpperCase())) {
        Utils.commonSnackBar(
          context,
          height: height,
          message: "Please enter a valid 15-digit GSTIN number (mandatory for orders).",
        );
        return;
      }

      loadingGstVerification = true;
      notifyListeners();

      GstVerificationModel? gstVerificationModel =
          await CreatorApiServices.gstVerificationDetails(
        context,
        gstNumber: gstorpan.trim().toUpperCase(),
        saveForCustomer: true,
        requireGstin: true,
      );

      if (gstVerificationModel != null && gstVerificationModel.code == 100) {
        gstverified = true;
        Utils.commonSnackBar(context,
            height: height, message: gstVerificationModel.msg.toString());
      } else if (gstVerificationModel != null &&
          gstVerificationModel.code == 500) {
        Utils.commonSnackBar(context,
            height: height, message: gstVerificationModel.msg.toString());
      } else {
        Utils.commonSnackBar(context,
            height: height, message: "Unable to verify GSTIN/PAN right now. Please try again.");
      }

      loadingGstVerification = false;
      notifyListeners();
    } catch (e) {
      log("gst verificatiopn error: ${e.toString()}");
    }
  }

  bool loadingUpdateProfile = false;

  Future<void> sendPhoneOtp(
    double height, {
    required BuildContext context,
    required String field,
  }) async {
    final bool isWa = field == 'whatsappno';
    final String number =
        (isWa ? whatsappnoController.text : mobileController.text).trim();
    if (!isValidMobile(number)) {
      Utils.commonSnackBar(context,
          height: height, message: 'Enter valid 10-digit mobile number');
      return;
    }

    if (isWa) {
      loadingWhatsappOtpSend = true;
    } else {
      loadingMobileOtpSend = true;
    }
    notifyListeners();

    try {
      final GetOtpModel? res = await CreatorApiServices.getOtpDetails(
        context,
        email: number,
        sendon: 'mobile',
      );
      if (res != null && (res.code == 100 || res.status == true)) {
        if (isWa) {
          whatsappOtpSent = true;
          whatsappOtpController.clear();
        } else {
          mobileOtpSent = true;
          mobileOtpController.clear();
        }
        Utils.commonSnackBar(context,
            height: height,
            message: res.msg?.toString() ?? 'OTP sent on WhatsApp');
      } else {
        Utils.commonSnackBar(context,
            height: height,
            message: res?.msg?.toString() ?? 'Could not send OTP');
      }
    } finally {
      if (isWa) {
        loadingWhatsappOtpSend = false;
      } else {
        loadingMobileOtpSend = false;
      }
      notifyListeners();
    }
  }

  Future<void> verifyPhoneOtp(
    double height, {
    required BuildContext context,
    required String field,
  }) async {
    final bool isWa = field == 'whatsappno';
    final String number =
        (isWa ? whatsappnoController.text : mobileController.text).trim();
    final String otp =
        (isWa ? whatsappOtpController.text : mobileOtpController.text).trim();
    if (!isValidMobile(number) || otp.length < 4) {
      Utils.commonSnackBar(context,
          height: height, message: 'Enter valid 10-digit number and 4-digit OTP');
      return;
    }

    if (isWa) {
      loadingWhatsappOtpVerify = true;
    } else {
      loadingMobileOtpVerify = true;
    }
    notifyListeners();

    try {
      final String customerId = await SharedPref.getUserLoginId();
      final res = await CreatorApiServices.verifyMobileDetails(
        customerId: customerId,
        mobile: number,
        otp: otp,
        field: field,
      );
      if (res['ok'] == true) {
        if (isWa) {
          verifiedWhatsapp = number;
          whatsappOtpSent = false;
          whatsappOtpController.clear();
          await SharedPref.setUserMobile(number);
        } else {
          verifiedMobile = number;
          mobileOtpSent = false;
          mobileOtpController.clear();
          if (whatsappnoController.text.trim().isEmpty) {
            whatsappnoController.text = number;
            verifiedWhatsapp = number;
          }
          await SharedPref.setUserMobile(number);
        }
        Utils.commonSnackBar(context,
            height: height,
            message: res['message']?.toString() ?? 'Mobile verified');
      } else {
        Utils.commonSnackBar(context,
            height: height,
            message: res['message']?.toString() ?? 'OTP verification failed');
      }
    } finally {
      if (isWa) {
        loadingWhatsappOtpVerify = false;
      } else {
        loadingMobileOtpVerify = false;
      }
      notifyListeners();
    }
  }

  Future<void> updateProfile(double height,
      {required BuildContext context,
      String? email,
      String? name,
      String? mobile,
      String? location,
      String? whatsappNo,
      String? gstorpan}) async {
    try {
      final cleanEmail = (email ?? '').trim();
      final cleanName = (name ?? '').trim();
      final cleanMobile = _digits10(mobile ?? '');
      final cleanWa = _digits10((whatsappNo ?? '').trim().isNotEmpty ? whatsappNo! : cleanMobile);
      final cleanLoc = (location ?? '').trim();
      final cleanGst = (gstorpan ?? '').trim().toUpperCase();

      if (cleanEmail.isEmpty || cleanName.isEmpty || cleanMobile.isEmpty) {
        Utils.commonSnackBar(context,
            height: height, message: "Please enter your name, email address, and mobile number.");
        return;
      }

      if (!isValidEmail(cleanEmail)) {
        Utils.commonSnackBar(context,
            height: height, message: "Please enter a valid email address.");
        return;
      }

      if (!isValidMobile(cleanMobile)) {
        Utils.commonSnackBar(context,
            height: height, message: "Please enter a valid 10-digit mobile number.");
        return;
      }

      if (verifiedMobile.isNotEmpty && cleanMobile != _digits10(verifiedMobile)) {
        Utils.commonSnackBar(context,
            height: height,
            message: "Please verify your new mobile number via OTP before saving.");
        return;
      }

      if (cleanWa.isNotEmpty && !isValidMobile(cleanWa)) {
        Utils.commonSnackBar(context,
            height: height, message: "Please enter a valid 10-digit WhatsApp number.");
        return;
      }

      if (cleanGst.isNotEmpty && !(isValidGST(cleanGst) || isValidPAN(cleanGst))) {
        Utils.commonSnackBar(
          context,
          height: height,
          message: "Please enter a valid GSTIN or PAN number.",
        );
        return;
      }

      loadingUpdateProfile = true;
      notifyListeners();

      UpdateProfileModel? updateProfileModel =
          await CreatorApiServices.updateProfileDetails(
        context,
        name: cleanName,
        email: cleanEmail,
        mobile: cleanMobile,
        location: cleanLoc,
        image: image,
        gstorpan: cleanGst,
        whatsappNo: cleanWa.isNotEmpty ? cleanWa : cleanMobile,
      );

      if (updateProfileModel != null && updateProfileModel.code == 100) {
        image = null;
        await SharedPref.setUserName(cleanName);
        await SharedPref.setUserEmailId(cleanEmail);
        await SharedPref.setUserMobile(cleanWa.isNotEmpty ? cleanWa : cleanMobile);
        await getProfile(context: context);
        if (context.mounted) {
          Utils.commonSnackBar(
            context,
            height: height,
            message: "Profile & logo updated successfully!",
          );
        }
      } else if (updateProfileModel != null && updateProfileModel.code == 500) {
        if (context.mounted) {
          Utils.commonSnackBar(context,
              height: height, message: updateProfileModel.msg.toString());
        }
      } else {
        if (context.mounted) {
          Utils.commonSnackBar(context,
              height: height, message: "Unable to save your profile right now. Please try again.");
        }
      }
    } catch (e) {
      log("update profile error: ${e.toString()}");
    } finally {
      loadingUpdateProfile = false;
      notifyListeners();
    }
  }

  // Future<void> updateProfile(double height,
  //     {required BuildContext context,
  //     String? email,
  //     String? name,
  //     String? mobile,

  //     String? whatsappNo,
  //     String? gstorpan}) async {
  //   try {
  //     if (email != null &&
  //         email.isNotEmpty &&
  //         name != null &&
  //         name.isNotEmpty &&
  //         mobile != null &&
  //         mobile.isNotEmpty &&
  //         whatsappNo != null &&
  //         whatsappNo.isNotEmpty &&
  //         gstorpan != null &&
  //         gstorpan.isNotEmpty) {
  //       loadingUpdateProfile = true;

  //       UpdateProfileModel? updateProfileModel = image != null
  //           ? await CreatorApiServices.updateProfileDetails(context,
  //               name: name,
  //               email: email,
  //               mobile: mobile,

  //               image: File(image!.path),
  //               gstorpan: gstorpan,
  //               whatsappNo: whatsappNo)
  //           : await CreatorApiServices.updateProfileDetails(context,
  //               name: name,
  //               email: email,
  //               mobile: mobile,

  //               image: null,
  //               gstorpan: gstorpan,
  //               whatsappNo: whatsappNo);
  //       notifyListeners();

  //       if (updateProfileModel != null && updateProfileModel.code == 100) {
  //         isYourProfileEnable = false;
  //         getProfile(context: context);
  //         loadingUpdateProfile = false;

  //         notifyListeners();
  //       } else if (updateProfileModel != null &&
  //           updateProfileModel.code == 500) {
  //         loadingUpdateProfile = false;
  //         Utils.commonSnackBar(context,
  //             height: height, message: updateProfileModel.msg.toString());
  //         notifyListeners();
  //       } else {
  //         loadingUpdateProfile = false;
  //         Utils.commonSnackBar(context,
  //             height: height, message: "Something Went Wrong");
  //         notifyListeners();
  //       }
  //     } else {
  //       Utils.commonSnackBar(context,
  //           height: height, message: "Enter all details");
  //       notifyListeners();
  //     }
  //   } catch (e) {
  //     log("update profile error: ${e.toString()}");
  //   }
  //   notifyListeners();
  // }

  @override
  void dispose() {
    emailController.dispose();
    nameController.dispose();
    mobileController.dispose();
    locationController.dispose();
    whatsappnoController.dispose();
    gstorpanController.dispose();
    mobileOtpController.dispose();
    whatsappOtpController.dispose();
    super.dispose();
  }
}
