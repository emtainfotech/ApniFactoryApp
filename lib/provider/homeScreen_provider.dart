import 'dart:developer';
import 'package:apni_factory/api_services/creator_api_services.dart';
import 'package:apni_factory/model/add_address_model.dart';
import 'package:apni_factory/model/admin_app_pages_model.dart';
import 'package:apni_factory/model/city_list_model.dart';
import 'package:apni_factory/model/delete_address_model.dart';
import 'package:apni_factory/model/get_address_detail_model.dart';
import 'package:apni_factory/model/get_address_list_model.dart';
import 'package:apni_factory/model/get_pages_model.dart';
import 'package:apni_factory/model/home_screen_model.dart';
import 'package:apni_factory/model/notification_model.dart';
import 'package:apni_factory/model/pincode_list_model.dart';
import 'package:apni_factory/model/search_model.dart';
import 'package:apni_factory/model/state_model.dart';
import 'package:apni_factory/model/update_address_model.dart';
import 'package:apni_factory/res/widgets/edit_address_widget.dart';
import 'package:apni_factory/res/widgets/edit_personal_address_widget.dart';
import 'package:apni_factory/screens/search_screen.dart';
import 'package:apni_factory/shared_pref.dart';
import 'package:apni_factory/utils.dart';
import 'package:carousel_slider/carousel_controller.dart';
import 'package:flutter/material.dart';

class HomeScreenProvider extends ChangeNotifier {
  bool loadingHomeScreen = true;

  HomescreenModel? homeScreenModel;
  List? slider;
  List? advertisement;
  List<HomeBanner> topBanners = [];
  List<HomeBanner> midBanners = [];
  List<HomeProduct> randomProducts = [];
  List<HomeBrand> brands = [];
  List<HomeCompany> companies = [];
  List<HomeSubcategory> subcategories = [];
  List<CategoryCarousel> categoryCarousels = [];
  List<HomeProduct> moreProducts = [];
  bool loadingMoreProducts = false;
  bool hasMoreProducts = true;
  int moreProductsPage = 1;
  int selectedMainCategoryId = 0; // 0 for "All"

  void selectCategory(int id, {BuildContext? context}) {
    if (selectedMainCategoryId == id && id != 0) {
      selectedMainCategoryId = 0;
    } else {
      selectedMainCategoryId = id;
    }
    notifyListeners();
    if (context != null && context.mounted) {
      homeScreen(context: context, maincategoryId: selectedMainCategoryId, isSilent: true);
    }
  }

  int current = 0;
  int slidercurrent = 0;
  final GlobalKey<ScaffoldState> key = GlobalKey();
  final CarouselSliderController carousalController =
      CarouselSliderController();

  String? username;
  String? userEmail;
  Future<void> homeScreen({
    required BuildContext context,
    int? maincategoryId,
    bool isSilent = false,
  }) async {
    final int targetCatId = maincategoryId ?? selectedMainCategoryId;
    try {
      if (!isSilent) {
        loadingHomeScreen = true;
        notifyListeners();
      }
      homeScreenModel = await CreatorApiServices.homeScreenDetails(context, maincategoryId: targetCatId);

      if (homeScreenModel != null && homeScreenModel!.code == 100) {
        slider = homeScreenModel?.data?.slider;
        advertisement = homeScreenModel?.data?.advertisement;
        final List<HomeBanner> apiTop = homeScreenModel?.data?.topBanners ?? [];
        if (apiTop.isNotEmpty) {
          topBanners = List<HomeBanner>.from(apiTop);
        } else {
          topBanners = (slider ?? [])
              .map((img) => HomeBanner(
                    image: img.toString(),
                    placement: 'top_hero',
                    recommendedSize: '1200 × 500 px',
                  ))
              .toList();
        }

        final List<HomeBanner> apiMid = homeScreenModel?.data?.midBanners ?? [];
        if (apiMid.isNotEmpty) {
          midBanners = List<HomeBanner>.from(apiMid);
        } else {
          midBanners = (advertisement ?? [])
              .map((img) => HomeBanner(
                    image: img.toString(),
                    placement: 'below_top_products',
                    recommendedSize: '1200 × 360 px',
                  ))
              .toList();
        }
        randomProducts = List<HomeProduct>.from(homeScreenModel?.data?.randomProducts ?? []);
        brands = List<HomeBrand>.from(homeScreenModel?.data?.brands ?? []);
        companies = List<HomeCompany>.from(homeScreenModel?.data?.companies ?? []);
        subcategories = List<HomeSubcategory>.from(homeScreenModel?.data?.subcategories ?? []);
        categoryCarousels = List<CategoryCarousel>.from(homeScreenModel?.data?.categoryCarousels ?? []);
        moreProducts = List<HomeProduct>.from(homeScreenModel?.data?.moreProducts ?? []);
        moreProductsPage = 1;
        hasMoreProducts = true;
        username = await SharedPref.getUserName();
        userEmail = await SharedPref.getUserEmailId();
      }
    } catch (e) {
      log("homescreen error: ${e.toString()}");
    } finally {
      loadingHomeScreen = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreProducts(BuildContext context) async {
    if (loadingMoreProducts || !hasMoreProducts) return;
    try {
      loadingMoreProducts = true;
      notifyListeners();

      List<int> existingIds = [
        ...randomProducts.map((p) => p.id ?? 0),
        ...moreProducts.map((p) => p.id ?? 0),
        for (var c in categoryCarousels)
          ...(c.products ?? []).map((p) => p.id ?? 0),
      ];

      int nextPage = moreProductsPage + 1;
      Map<String, dynamic>? result =
          await CreatorApiServices.getRandomProductsPaginated(
        context,
        page: nextPage,
        limit: 8,
        excludeIds: existingIds,
      );

      if (result != null) {
        List<HomeProduct> newProducts = result['products'] ?? [];
        bool more = result['has_more'] ?? false;
        if (newProducts.isNotEmpty) {
          moreProducts.addAll(newProducts);
          moreProductsPage = nextPage;
        }
        hasMoreProducts = more && newProducts.isNotEmpty;
      } else {
        hasMoreProducts = false;
      }
    } catch (e) {
      log("loadMoreProducts error: ${e.toString()}");
    } finally {
      loadingMoreProducts = false;
      notifyListeners();
    }
  }

  Future<void> refreshHomeScreen(BuildContext context) async {
    loadingHomeScreen = true;
    notifyListeners();

    await homeScreen(context: context);

    loadingHomeScreen = false;
    notifyListeners();
  }

  bool loadingNotification = true;

  NotificationModel? notificationModel;

  Future<void> notification({
    required BuildContext context,
  }) async {
    try {
      loadingNotification = true;
      notifyListeners();
      notificationModel = await CreatorApiServices.notificationDetails(context);
    } catch (e) {
      log("notification error: ${e.toString()}");
    } finally {
      loadingNotification = false;
      notifyListeners();
    }
  }

  bool loadingAdminAppPages = true;

  AdminAppPagesModel? adminAppPagesModel;

  Future<void> adminAppPages({
    required BuildContext context,
  }) async {
    try {
      loadingAdminAppPages = true;
      notifyListeners();
      adminAppPagesModel =
          await CreatorApiServices.adminAppPagesDetails(context);

      if (adminAppPagesModel != null && adminAppPagesModel!.code == 100) {
        loadingAdminAppPages = false;

        notifyListeners();
      } else {
        loadingAdminAppPages = false;
        notifyListeners();
      }
    } catch (e) {
      loadingAdminAppPages = false;
      log("admin app pages error: ${e.toString()}");
    }
    notifyListeners();
  }

  bool loadingGetPages = true;
  GetPagesModel? getPagesModel;
  Future<void> getPage(
      {required BuildContext context, required String slug}) async {
    try {
      loadingGetPages = true;
      getPagesModel =
          await CreatorApiServices.getPagesDetails(context, slug: slug);
      notifyListeners();
      if (getPagesModel != null && getPagesModel!.code == 100) {
        loadingGetPages = false;

        notifyListeners();
      } else {
        loadingGetPages = false;
        notifyListeners();
      }
    } catch (e) {
      loadingGetPages = false;
      log("get pages error: ${e.toString()}");
    }
    notifyListeners();
  }

  SearchModel? searchModel;
  bool loadingSearch = false;

  Future<void> search(
    double height, {
    required BuildContext context,
    String? word,
  }) async {
    try {
      if (word != null && word.trim().isNotEmpty) {
        loadingSearch = true;
        notifyListeners();

        searchModel = await CreatorApiServices.searchDetails(
          context,
          word: word.trim(),
        );

        if (searchModel != null && searchModel!.code == 100) {
          loadingSearch = false;

          notifyListeners();
        } else {
          loadingSearch = false;
          Utils.commonSnackBar(context,
              height: height, message: "Unable to load search results right now. Please try again.");
          notifyListeners();
        }
      } else {
        searchModel = null;
        // Empty input: clear search and show home content
        loadingSearch = false;

        notifyListeners();
      }
    } catch (e) {
      log("search error: ${e.toString()}");
    }
    notifyListeners();
  }

  void onSearchChanged(
    String value,
    double height,
    BuildContext context,
  ) {
    if (value.trim().isEmpty) {
      searchModel = null;
      loadingSearch = false;
      notifyListeners();
    } else {
      search(height, context: context, word: value);
    }
  }

  final TextEditingController searchController = TextEditingController();
  void clearSearch() {
    searchController.clear();
    searchModel = null;
    loadingSearch = false;
    notifyListeners();
  }

  //   void clearSearch() {
  //   controller.clear();
  //   searchModel = null;
  //   notifyListeners();
  // }

  void resetAndReload(BuildContext context) async {
    homeScreenModel = null; // Reset the data
    loadingHomeScreen = true; // Set loading to true
    Navigator.pop(context);
    notifyListeners();
    await homeScreen(context: context); // data
  }

  bool loadingAddAddress = false;
  TextEditingController nameController = TextEditingController();
  TextEditingController addressController = TextEditingController();
  TextEditingController landmark1Controller = TextEditingController();
  TextEditingController countryController = TextEditingController();
  TextEditingController phonenoController = TextEditingController();
  TextEditingController locationController = TextEditingController();
  TextEditingController identitynameController = TextEditingController();
  TextEditingController editNameController = TextEditingController();
  TextEditingController editLandmarkController = TextEditingController();
  TextEditingController editAddressController = TextEditingController();
  TextEditingController editCountryController = TextEditingController();
  TextEditingController editStateController = TextEditingController();
  TextEditingController editCityController = TextEditingController();
  TextEditingController editPincodeController = TextEditingController();
  TextEditingController editPhonenoController = TextEditingController();
  TextEditingController editLocationController = TextEditingController();
  TextEditingController editIdentitynameController = TextEditingController();

  Future<void> addAddress({
    required BuildContext context,
    required double height,
    String? name,
    String? landmark1,
    String? landmark2,
    String? country,
    String? state,
    String? city,
    String? pincode,
    String? phoneno,
    String? identityname,
  }) async {
    try {
      final finalCountry = (country != null && country.trim().isNotEmpty) ? country.trim() : "India";
      final finalName = name?.trim() ?? "";
      final finalLandmark1 = landmark1?.trim() ?? "";
      final finalLandmark2 = (landmark2 != null && landmark2.trim().isNotEmpty)
          ? landmark2.trim()
          : (finalLandmark1.isNotEmpty ? finalLandmark1 : "Near");
      final finalState = (state != null && state != "State*" && state.trim().isNotEmpty) ? state.trim() : "";
      final finalCity = (city != null && city != "City*" && city.trim().isNotEmpty) ? city.trim() : "";
      final finalPincode = (pincode != null && pincode != "Pincode*" && pincode.trim().isNotEmpty) ? pincode.trim() : "";
      final finalPhone = phoneno?.trim() ?? "";
      final finalIdentity = (identityname != null && identityname.trim().isNotEmpty)
          ? identityname.trim()
          : (finalName.isNotEmpty ? finalName : "Personal / Communication");

      if (finalLandmark1.isEmpty || finalCity.isEmpty || finalPincode.isEmpty) {
        Utils.commonSnackBar(context,
            height: height, message: "Please enter address, city, and pincode");
        return;
      }

      loadingAddAddress = true;
      notifyListeners();

      AddAddressModel? addAddressModel =
          await CreatorApiServices.addAddressDetails(context,
              name: finalName.isNotEmpty ? finalName : "Customer",
              landmark1: finalLandmark1,
              landmark2: finalLandmark2,
              country: finalCountry,
              state: finalState.isNotEmpty ? finalState : "India",
              city: finalCity,
              pincode: finalPincode,
              phoneno: finalPhone,
              identityname: finalIdentity,
              type: "personal");

      if (addAddressModel != null && addAddressModel.code == 100) {
        await getAddressList(context: context);
        selectedAddressId = addAddressModel.data?.id?.toString();
        selectedAddressText = "${addAddressModel.data?.landmark1 ?? ""}, "
            "${addAddressModel.data?.landmark2 ?? ""}, "
            "${addAddressModel.data?.city ?? ""}, "
            "${addAddressModel.data?.state ?? ""}, "
            "${addAddressModel.data?.pincode ?? ""}";

        nameController.clear();
        addressController.clear();
        landmark1Controller.clear();
        countryController.clear();
        stateDropDownValue = "State*";
        cityDropDownValue = "City*";
        pincodeDropDownValue = "Pincode*";
        phonenoController.clear();
        identitynameController.clear();
        loadingAddAddress = false;
        notifyListeners();

        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }

        Utils.commonSnackBar(context,
            height: height, message: addAddressModel.msg.toString());
      } else {
        loadingAddAddress = false;
        notifyListeners();
        Utils.commonSnackBar(context,
            height: height, message: addAddressModel?.msg ?? "Failed to save address");
      }
    } catch (e) {
      log("add address error: ${e.toString()}");
      loadingAddAddress = false;
      notifyListeners();
      Utils.commonSnackBar(context,
          height: height, message: "Error adding address. Please try again.");
    }
  }

  bool loadingGetAddressList = true;
  GetAddressListModel? getAddressListModel;
  List? addressList = [];
  Future<void> getAddressList({
    required BuildContext context,
  }) async {
    try {
      loadingGetAddressList = true;
      notifyListeners();

      getAddressListModel =
          await CreatorApiServices.getAddressListDetails(context);

      if (getAddressListModel != null && getAddressListModel!.code == 100) {
        loadingGetAddressList = false;
        notifyListeners();
        // Clear existing address list
        // addressList?.clear();

        // if (getAddressListModel!.data != null) {
        //   for (var address in getAddressListModel!.data!) {
        //     String addressString =
        //         "${(address.landmark1 ?? "")}, ${(address.landmark2 ?? "")}, ${(address.city ?? "")}, ${(address.state ?? "")}, ${(address.pincode ?? "")}, ${(address.id ?? "")}";
        //     addressList?.add(addressString);
        //   }
        // }

        notifyListeners();
      } else {
        loadingGetAddressList = false;
        notifyListeners();
      }
    } catch (e) {
      log("get address list error: ${e.toString()}");
      loadingGetAddressList = false;
      notifyListeners();
    }
  }

  String? selectedAddressId;
  String? selectedAddressText;
  void selectAddress(
    value, {
    required BuildContext context,
    required double height,
    required String addressId,
    required String addressText,
  }) {
    selectedAddressId = addressId;
    selectedAddressText = addressText;
    // selectedAddress = value;
    // var addressParts = value.split(" ");
    // selectedId = addressParts.last;
    notifyListeners();
    Navigator.pop(context);
  }

  bool loadingGetAddressDetail = false;
  GetAddressDetailModel? getAddressDetailModel;
  Future<void> getIdAddress(
      {required BuildContext context, required String addressId}) async {
    try {
      loadingGetAddressDetail = true;
      getAddressDetailModel = await CreatorApiServices.getIdAddressDetails(
          context,
          addressId: addressId);
      notifyListeners();
      if (getAddressDetailModel != null && getAddressDetailModel!.code == 100) {
        loadingGetAddressDetail = false;
        editNameController.text = getAddressDetailModel?.data?.name ?? "";
        editLandmarkController.text =
            getAddressDetailModel?.data?.landmark2 ?? "";
        editAddressController.text =
            getAddressDetailModel?.data?.landmark1 ?? "";
        editCountryController.text = getAddressDetailModel?.data?.country ?? "";
        editStateController.text = getAddressDetailModel?.data?.state ?? "";
        editCityController.text = getAddressDetailModel?.data?.city ?? "";
        editPincodeController.text = getAddressDetailModel?.data?.pincode ?? "";
        editPhonenoController.text = getAddressDetailModel?.data?.phoneno ?? "";
        editLocationController.text =
            getAddressDetailModel?.data?.location ?? "";
        editIdentitynameController.text =
            getAddressDetailModel?.data?.identityname ?? "";
        showModalBottomSheet(
          context: context,
          builder: (context) {
            return EditPersonalAddressWidget(addressId: addressId);
          },
        );

        notifyListeners();
      } else {
        loadingGetAddressDetail = false;
        notifyListeners();
      }
    } catch (e) {
      loadingGetAddressDetail = false;
      log("get id address error: ${e.toString()}");
    }
    notifyListeners();
  }

  bool loadingUpdateAddress = false;
  Future<void> updateAddress(
      {required BuildContext context,
      required double height,
      String? name,
      String? landmark,
      String? address,
      String? country,
      String? state,
      String? city,
      String? pincode,
      String? phoneno,
      String? identityname,
      required String addressId}) async {
    try {
      final finalCountry = (country != null && country.trim().isNotEmpty) ? country.trim() : "India";
      final finalName = (name != null && name.trim().isNotEmpty)
          ? name.trim()
          : (editNameController.text.trim().isNotEmpty ? editNameController.text.trim() : "Customer");
      final finalAddress = (address != null && address.trim().isNotEmpty)
          ? address.trim()
          : editAddressController.text.trim();
      final finalLandmark = (landmark != null && landmark.trim().isNotEmpty)
          ? landmark.trim()
          : (editLandmarkController.text.trim().isNotEmpty ? editLandmarkController.text.trim() : finalAddress);
      final finalState = (state != null && state != "State*" && state.trim().isNotEmpty)
          ? state.trim()
          : editStateController.text.trim();
      final finalCity = (city != null && city != "City*" && city.trim().isNotEmpty)
          ? city.trim()
          : editCityController.text.trim();
      final finalPincode = (pincode != null && pincode != "Pincode*" && pincode.trim().isNotEmpty)
          ? pincode.trim()
          : editPincodeController.text.trim();
      final finalPhone = (phoneno != null && phoneno.trim().isNotEmpty)
          ? phoneno.trim()
          : editPhonenoController.text.trim();
      final finalIdentity = (identityname != null && identityname.trim().isNotEmpty)
          ? identityname.trim()
          : (editIdentitynameController.text.trim().isNotEmpty ? editIdentitynameController.text.trim() : finalName);

      if (finalAddress.isEmpty || finalCity.isEmpty || finalPincode.isEmpty) {
        Utils.commonSnackBar(context,
            height: height, message: "Please enter address, city, and pincode");
        return;
      }

      loadingUpdateAddress = true;
      notifyListeners();

      UpdateAddressModel? updateAddressModel =
          await CreatorApiServices.updateAddressDetails(context,
              name: finalName,
              landmark: finalLandmark,
              address: finalAddress,
              country: finalCountry,
              state: finalState.isNotEmpty ? finalState : "India",
              city: finalCity,
              pincode: finalPincode,
              phoneno: finalPhone,
              identityname: finalIdentity,
              addressId: addressId,
              type: "personal");

      if (updateAddressModel != null && updateAddressModel.code == 100) {
        await getAddressList(context: context);
        if (selectedAddressId == addressId) {
          selectedAddressText = "$finalAddress, $finalLandmark, $finalCity, $finalState $finalPincode";
        }

        loadingUpdateAddress = false;
        notifyListeners();

        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }

        Utils.commonSnackBar(context,
            height: height, message: updateAddressModel.msg.toString());

        editNameController.clear();
        editLandmarkController.clear();
        editAddressController.clear();
        editCountryController.clear();
        editStateController.clear();
        editCityController.clear();
        editPincodeController.clear();
        editPhonenoController.clear();
        editIdentitynameController.clear();
      } else {
        loadingUpdateAddress = false;
        notifyListeners();
        Utils.commonSnackBar(context,
            height: height, message: updateAddressModel?.msg ?? "Failed to update address");
      }
    } catch (e) {
      loadingUpdateAddress = false;
      log("update address error: ${e.toString()}");
      notifyListeners();
      Utils.commonSnackBar(context,
          height: height, message: "Error updating address. Please try again.");
    }
  }

  bool loadingDeleteAddress = false;
  Future<void> deleteAddress(
      {required BuildContext context,
      required BuildContext dialogContext,
      required double height,
      required String addressid}) async {
    try {
      loadingDeleteAddress = true;
      notifyListeners();

      DeleteAddressModel? deleteAddressModel =
          await CreatorApiServices.deleteAddressDetails(context,
              addressid: addressid);

      if (deleteAddressModel != null && deleteAddressModel.code == 100) {
        if (selectedAddressId == addressid) {
          selectedAddressId = null;
          selectedAddressText = null;
        }
        if (Navigator.canPop(dialogContext)) {
          Navigator.pop(dialogContext);
        }
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }

        await getAddressList(context: context);
        loadingDeleteAddress = false;
        Utils.commonSnackBar(context,
            height: height, message: deleteAddressModel.msg.toString());
        notifyListeners();
      } else {
        loadingDeleteAddress = false;
        notifyListeners();
        Utils.commonSnackBar(context,
            height: height, message: deleteAddressModel?.msg ?? "Failed to delete address");
      }
    } catch (e) {
      loadingDeleteAddress = false;
      log("delete address error: ${e.toString()}");
      notifyListeners();
    }
  }

  bool loadingStateDropDown = true;
  StateModel? stateModel;
  List<String> stateList = [];
  String stateDropDownValue = "State*";
  Future<void> stateDropDown({required BuildContext context}) async {
    try {
      stateList = [];
      loadingStateDropDown = true;
      notifyListeners();
      stateModel = await CreatorApiServices.stateModelDetails(context);

      if (stateModel != null && stateModel!.code == 100) {
        List? dataList = stateModel!.data;
        if (dataList != null) {
          for (var item in dataList) {
            stateList.add(item ?? "");

            loadingStateDropDown = false;
            notifyListeners();
          }
        }
        stateList.insert(0, "State*");
        notifyListeners();
      }
    } catch (e) {
      log("state drop down error: ${e.toString()}");
    }
    notifyListeners();
  }

  bool loadingCityDropDown = false;
  CityListModel? cityListModel;
  List<String> cityList = ["City*"];
  String cityDropDownValue = "City*";

  Future<void> cityDropDown(
      {required BuildContext context, required String state}) async {
    try {
      cityList = [];

      cityDropDownValue = "City*";
      loadingCityDropDown = true;
      notifyListeners();
      cityListModel =
          await CreatorApiServices.cityModelDetails(context, state: state);

      if (cityListModel != null && cityListModel!.code == 100) {
        List? dataList = cityListModel!.data;
        if (dataList != null) {
          // cityList.removeRange(0, cityList.length-1);
          for (var item in dataList) {
            cityList.add(item ?? "");

            loadingCityDropDown = false;
            notifyListeners();
          }
        }
        cityList.insert(0, "City*");

        notifyListeners();
      }
    } catch (e) {
      log("city drop down error: ${e.toString()}");
    }
    notifyListeners();
  }

  bool loadingPincodeDropDown = false;
  PincodeListModel? pincodeListModel;
  List<String> pincodeList = ["Pincode*"];
  String pincodeDropDownValue = "Pincode*";

  Future<void> pincodeDropDown(
      {required BuildContext context, required String city}) async {
    try {
      pincodeList = [];

      pincodeDropDownValue = "Pincode*";
      loadingPincodeDropDown = true;
      notifyListeners();
      pincodeListModel =
          await CreatorApiServices.pincodeModelDetails(context, city: city);

      if (pincodeListModel != null && pincodeListModel!.code == 100) {
        List? dataList = pincodeListModel!.data;
        if (dataList != null) {
          // cityList.removeRange(0, cityList.length-1);
          for (var item in dataList) {
            pincodeList.add(item ?? "");

            loadingPincodeDropDown = false;
            notifyListeners();
          }
        }
        pincodeList.insert(0, "Pincode*");

        notifyListeners();
      }
    } catch (e) {
      log("pincode drop down error: ${e.toString()}");
    }
    notifyListeners();
  }

  @override
  void dispose() {
    searchController.dispose();
    nameController.dispose();
    addressController.dispose();
    landmark1Controller.dispose();
    countryController.dispose();
    phonenoController.dispose();
    locationController.dispose();
    identitynameController.dispose();
    editNameController.dispose();
    editLandmarkController.dispose();
    editAddressController.dispose();
    editCountryController.dispose();
    editStateController.dispose();
    editCityController.dispose();
    editPincodeController.dispose();
    editPhonenoController.dispose();
    editLocationController.dispose();
    editIdentitynameController.dispose();
    super.dispose();
  }
}
