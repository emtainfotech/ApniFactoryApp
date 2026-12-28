import 'dart:convert';
import 'dart:developer';
import 'package:apni_factory/model/add_to_cart_model.dart';
import 'package:apni_factory/model/add_to_wishlist_model.dart';
import 'package:apni_factory/model/product_detail_model.dart';
import 'package:apni_factory/model/product_review_model.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/textstyle.dart';
import 'package:apni_factory/provider/cart_screen_provider.dart';
import 'package:apni_factory/screens/cart_screen.dart';
import 'package:apni_factory/screens/wishlist_screen.dart';
import 'package:apni_factory/utils.dart';
import 'package:carousel_slider/carousel_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api_services/creator_api_services.dart';
import '../res/widgets/round_button.dart';

class ProductDetailProvider extends ChangeNotifier {
  bool loadingproductDetail = true;
  ProductDetailModel? productDetailModel;
  TextEditingController revierController = TextEditingController();
  int current = 0;
  final CarouselSliderController carouselSliderController =
      CarouselSliderController();

  List<String> imageList = [];
  // List? attributes;

  Future<void> productDetail(
      {required BuildContext context,
      required String productid,
      required String colorid}) async {
    // attributes = [];
    try {
      loadingproductDetail = true;
      current = 0;
      imageList = [];
      notifyListeners();
      productDetailModel = await CreatorApiServices.producDetailsDetails(
          context,
          productid: productid,
          colorid: colorid);

      notifyListeners();
      if (productDetailModel != null && productDetailModel!.code == 100) {
        loadingproductDetail = false;

        final List<String> merged = [];
        final Set<String> seen = {};
        void addImageIfValid(String? rawUrl) {
          final clean = (rawUrl ?? '').trim();
          if (clean.isEmpty || clean.toLowerCase() == 'null') return;
          if (seen.add(clean)) {
            merged.add(clean);
          }
        }

        final String? primaryImg = productDetailModel?.data?.image;
        final List<String> fetched =
            List<String>.from(productDetailModel?.data?.multipleimages ?? []);
        for (final url in fetched) {
          addImageIfValid(url);
        }
        if (merged.isEmpty) {
          addImageIfValid(primaryImg);
        } else if (primaryImg != null && primaryImg.trim().isNotEmpty && !seen.contains(primaryImg.trim())) {
          final lowerBase = primaryImg.trim().toLowerCase();
          if (!lowerBase.endsWith('/default.png') && !lowerBase.endsWith('/default.jpg')) {
            merged.insert(0, primaryImg.trim());
          }
        }
        imageList = merged;
        current = 0;

        notifyListeners();
      } else {
        loadingproductDetail = false;
        notifyListeners();
      }
    } catch (e) {
      loadingproductDetail = false;
      log("product detail error: ${e.toString()}");
    }
    notifyListeners();
  }

  bool loadingProductReview = false;
  Future<void> productReview(
      {required BuildContext context,
      required double height,
      required String productid,
      String? review}) async {
    try {
      if (review != null && review.isNotEmpty) {
        loadingProductReview = true;
        notifyListeners();
        ProductReviewModel? productReviewModel =
            await CreatorApiServices.producReviewDetails(context,
                productid: productid,
                rating: rating.toString(),
                review: review);

        notifyListeners();
        if (productReviewModel != null && productReviewModel.code == 100) {
          loadingProductReview = false;

          Utils.commonSnackBar(context,
              height: height, message: productReviewModel.msg.toString());


          revierController.clear();
          rating = 0.0;
          notifyListeners();
        } else {
          Utils.commonSnackBar(context,
              height: height,
              message: productReviewModel?.msg.toString() ?? "");
          loadingProductReview = false;
          notifyListeners();
        }
      } else {
        Utils.commonSnackBar(context,
            height: height, message: "Please write a review before submitting.");
      }
    } catch (e) {
      loadingProductReview = false;
      log("product review error: ${e.toString()}");
    }
    notifyListeners();
  }

  double rating = 0.0;
  void starRating(v) {
    rating = v;
    notifyListeners();
  }



  List<Map<String, String>> getAttributesList({required int id}) {
    final attrs = productDetailModel?.data?.attributes ?? const [];
    return attrs.where((entry) => entry.attributeid == id && id > 0).map((entry) {
      return {
        "id": entry.attributeid.toString(),
        "qty": "1",
      };
    }).toList();
  }

  bool loadingAddToCart = false;
  AddToCartModel? addToCartModel;
  Future<void> addToCart(
      {required BuildContext context,
      required BuildContext globalContext,
      required double height,
      required double width,
      required String productid,
      required List attributes,
      required int brandid,
      bool replaceCart = false}) async {
    if (attributes.isEmpty) {
      Utils.commonSnackBar(
        globalContext,
        height: height,
        message: "Please select a valid pack size",
      );
      return;
    }
    try {
      loadingAddToCart = true;
      notifyListeners();
      log(attributes.toString());
      log(productid);
      log(brandid.toString());
      addToCartModel = await CreatorApiServices.addToCartDetails(context,
          productid: productid,
          attributes: attributes,
          brandid: brandid.toString(),
          replaceCart: replaceCart);
      log(attributes.toString());
      notifyListeners();
      if (addToCartModel != null && addToCartModel?.code == 100) {
        if (globalContext.mounted) {
          await Provider.of<CartScreenProvider>(globalContext, listen: false)
              .userCart(context: globalContext, isSilent: true);
        }
        loadingAddToCart = false;
        notifyListeners();
        if (globalContext.mounted) {
          Navigator.push(globalContext, MaterialPageRoute(
            builder: (context) {
              return CartScreen();
            },
          ));
          Utils.commonSnackBar(globalContext,
              height: height, message: addToCartModel?.msg.toString() ?? "");
        }
      } else if (addToCartModel != null && addToCartModel?.code == 409) {
        loadingAddToCart = false;
        notifyListeners();
        if (context.mounted) {
          final confirmed = await Utils.showReplaceCartDialog(
            context,
            existingCompanyName: addToCartModel?.existingCompanyName ?? '',
            newCompanyName: addToCartModel?.newCompanyName ?? '',
            message: addToCartModel?.msg,
          );
          if (confirmed && context.mounted) {
            await addToCart(
              context: context,
              globalContext: globalContext,
              height: height,
              width: width,
              productid: productid,
              attributes: attributes,
              brandid: brandid,
              replaceCart: true,
            );
            return;
          }
        }
      } else if (addToCartModel != null && addToCartModel?.code == 500) {
        loadingAddToCart = false;
        if (globalContext.mounted) {
          Utils.commonSnackBar(globalContext,
              height: height, message: addToCartModel!.msg.toString());
        }
      } else {
        loadingAddToCart = false;
        notifyListeners();
      }
    } catch (e) {
      loadingAddToCart = false;
      log("add to cart error: ${e.toString()}");
    }
    notifyListeners();
  }

  bool loadingAddToWishlist = false;
  AddToWishlistModel? addToWishlistModel;

  Future<void> addToWishList({
    required BuildContext context,
    required double height,
    required double width,
    String? productid,
    String? color,
  }) async {
    try {
      if (productid != null &&
          productid.isNotEmpty &&
          color != null &&
          color.isNotEmpty) {
        loadingAddToWishlist = true;
        notifyListeners();
        addToWishlistModel = await CreatorApiServices.addToWishlistDetails(
            context,
            productid: productid,
            color: color);
        notifyListeners();

        if (addToWishlistModel != null && addToWishlistModel!.code == 100) {
          loadingAddToWishlist = false;

          notifyListeners();
          Utils.commonSnackBar(context,
              height: height, message: addToWishlistModel!.msg.toString());
          Utils.commonSnackBar(context,
              height: height, message: addToWishlistModel!.msg.toString());
          showModalBottomSheet(
            context: context,
            builder: (context) {
              return Container(
                  height: height / 6,
                  width: width,
                  decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                            blurRadius: 32,
                            color: AppColors.blackColor.withOpacity(0.1))
                      ],
                      // border: Border.all(color: AppColors.primaryColor),
                      borderRadius: BorderRadius.circular(height / 66.6),
                      color: AppColors.whiteColor),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: width / 16.2,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: height / 42,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              addToWishlistModel?.msg.toString() ?? "",
                              style: AppTextStyle.poppinsRegular14(
                                  context: context,
                                  fontWeight: FontWeight.w500),
                            ),
                            // Text(
                            //   "Total : ₹ ",
                            //   style: AppTextStyle.poppinsRegular16(
                            //       context: context,
                            //       color: AppColors.secondaryColor,
                            //       fontWeight: FontWeight.w500),
                            // )
                          ],
                        ),
                        SizedBox(
                          height: height / 42,
                        ),
                        RoundButton(
                          title: "View Wishlist",
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(
                              builder: (context) {
                                return WishlistScreen();
                              },
                            ));
                          },
                        )
                      ],
                    ),
                  ));
            },
          );
          notifyListeners();
        } else if (addToWishlistModel != null &&
            addToWishlistModel!.code == 500) {
          loadingAddToWishlist = false;

          Utils.commonSnackBar(context,
              height: height, message: addToWishlistModel!.msg.toString());
          showModalBottomSheet(
            context: context,
            builder: (context) {
              return Container(
                  height: height / 6,
                  width: width,
                  decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                            blurRadius: 32,
                            color: AppColors.blackColor.withOpacity(0.1))
                      ],
                      // border: Border.all(color: AppColors.primaryColor),
                      borderRadius: BorderRadius.circular(height / 66.6),
                      color: AppColors.whiteColor),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: width / 16.2,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: height / 42,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              addToWishlistModel?.msg.toString() ?? "",
                              style: AppTextStyle.poppinsRegular14(
                                  context: context,
                                  fontWeight: FontWeight.w500),
                            ),
                            // Text(
                            //   "Total : ₹ ",
                            //   style: AppTextStyle.poppinsRegular16(
                            //       context: context,
                            //       color: AppColors.secondaryColor,
                            //       fontWeight: FontWeight.w500),
                            // )
                          ],
                        ),
                        SizedBox(
                          height: height / 42,
                        ),
                        RoundButton(
                          title: "View Wishlist",
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(
                              builder: (context) {
                                return WishlistScreen();
                              },
                            ));
                          },
                        )
                      ],
                    ),
                  ));
            },
          );
        } else {
          loadingAddToWishlist = false;
          notifyListeners();
        }
      } else {
        loadingAddToWishlist = false;
        notifyListeners();
      }
    } catch (e) {
      log("add to wishlist error: ${e.toString()}");
    } finally {
      loadingAddToWishlist = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    revierController.dispose();
    super.dispose();
  }
}
