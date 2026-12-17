import 'package:apni_factory/provider/product_detail_provider.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/textstyle.dart';
import 'package:apni_factory/res/widgets/app_network_image.dart';
import 'package:apni_factory/res/widgets/product_size_picker_sheet.dart';
import 'package:apni_factory/screens/description_page_screen.dart';
import 'package:apni_factory/screens/product_category_page_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class FrequentlyBroughtTogetherWidget extends StatelessWidget {
  final double width;
  final double height;
  final ProductDetailProvider provider;
  const FrequentlyBroughtTogetherWidget(
      {super.key,
      required this.width,
      required this.height,
      required this.provider});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(height / 90),
      child: Container(
          height: height / 2.45,
          width: width,
          decoration: BoxDecoration(
              color: AppColors.whiteColor,
              borderRadius: BorderRadius.circular(height / 30),
              boxShadow: [BoxShadow()]),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: height / 55),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: height / 45,
                ),
                Text(
                  "Frequently Brought Together",
                  style: AppTextStyle.poppinsRegular16(
                      context: context,
                      color: AppColors.secondaryColor,
                      fontWeight: FontWeight.w500),
                ),
                SizedBox(
                  height: height / 55,
                ),
                Expanded(
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: provider
                        .productDetailModel?.data?.relatedproductlist?.length,
                    shrinkWrap: true,
                    itemBuilder: (context, index) {
                      return InkWell(
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (context) {
                              return DescriptionPageScreen(
                                  productId: provider.productDetailModel?.data
                                          ?.relatedproductlist?[index].id ??
                                      0,
                                  colorId: provider
                                          .productDetailModel
                                          ?.data
                                          ?.relatedproductlist?[index]
                                          .colorid ??
                                      "");
                            },
                          ));
                        },
                        child: Padding(
                          padding: EdgeInsets.only(
                              right: height / 50, bottom: 4),
                          child: SizedBox(width: width/3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: height / 8.5,
                                  width: width / 4,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(height / 66.6),
                                    border: Border.all(
                                        color: const Color(0xFFE5E7EB)),
                                  ),
                                  child: AppNetworkImage(
                                    imageUrl: provider.productDetailModel?.data
                                        ?.relatedproductlist?[index].image,
                                    width: width / 4,
                                    height: height / 8.5,
                                    fit: BoxFit.contain,
                                    borderRadius:
                                        BorderRadius.circular(height / 66.6),
                                    fallbackIcon: Icons.format_paint_outlined,
                                  ),
                                ),
                                const SizedBox(
                                  height: 6,
                                ),
                                Text(
                                    provider.productDetailModel?.data
                                            ?.relatedproductlist?[index].name ??
                                        "",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyle.poppinsRegular14(
                                        context: context,
                                        color: AppColors.secondaryColor,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(
                                  height: 2,
                                ),
                                Builder(
                                  builder: (context) {
                                    final rel = provider.productDetailModel
                                        ?.data?.relatedproductlist?[index];
                                    final parsed = splitPriceAndPackInfo(
                                      rawPrice: rel?.price,
                                      unitPrice: rel?.unitPrice,
                                      packSize: rel?.packSize,
                                      packPcs: rel?.packPcs,
                                    );
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (parsed.packSizeText.isNotEmpty)
                                          Text(
                                            parsed.packSizeText,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFFC2410C),
                                            ),
                                          ),
                                        Text(
                                          parsed.priceText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyle.poppinsBold13(
                                              context: context,
                                              color: AppColors.secondaryColor,
                                              fontWeight: FontWeight.w700),
                                        ),
                                        if (parsed.boxPcsText.isNotEmpty)
                                          Text(
                                            parsed.boxPcsText,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w500,
                                              color: Color(0xFF6B7280),
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                                // SizedBox(
                                //   height: height / 150,
                                // ),
                                // Text(
                                //     "₹ ${provider.productDetailModel?.data?.relatedproductlist?[index].price.toString() ?? ""}",
                                //     style: AppTextStyle.poppinsBold13(
                                //         context: context,
                                //         color: AppColors.secondaryColor,
                                //         fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(
                  height: height / 60,
                ),
              ],
            ),
          )),
    );
  }
}
