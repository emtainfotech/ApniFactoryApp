import 'package:apni_factory/model/user_wishlist_model.dart';
import 'package:apni_factory/provider/cart_screen_provider.dart';
import 'package:apni_factory/provider/wishlist_screen_provider.dart';
import 'package:apni_factory/res/asset_image.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/widgets/app_network_image.dart';
import 'package:apni_factory/res/widgets/circular_progress_indicator_widget.dart';
import 'package:apni_factory/res/widgets/product_cart_stepper_button.dart';
import 'package:apni_factory/res/widgets/product_size_picker_sheet.dart';
import 'package:apni_factory/screens/description_page_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<WishlistProvider>(context, listen: false)
          .userWishList(context: context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: canPop
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 20, color: Color(0xFF1E293B)),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Consumer<WishlistProvider>(
          builder: (context, prov, _) {
            final count = prov.userWishlistModel?.data?.length ?? 0;
            return Row(
              children: [
                Text(
                  "My Wishlist",
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827),
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      "$count items",
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryColor,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: "Refresh Wishlist",
            icon: const Icon(Icons.refresh_rounded,
                size: 22, color: Color(0xFF64748B)),
            onPressed: () {
              HapticFeedback.lightImpact();
              Provider.of<WishlistProvider>(context, listen: false)
                  .userWishList(context: context);
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Consumer<WishlistProvider>(
        builder: (context, provider, child) {
          if (provider.loadingUserWishlist) {
            return const Center(child: CircularProgressIndicatorWidget());
          }

          final items = provider.userWishlistModel?.data ?? [];
          if (items.isEmpty) {
            return _buildEmptyState(context);
          }

          return RefreshIndicator(
            color: AppColors.primaryColor,
            onRefresh: () => provider.userWishList(context: context),
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.56,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                return _buildWishlistCard(context, items[index], provider);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildWishlistCard(
      BuildContext context, Data item, WishlistProvider wishProv) {
    final int pId = item.productid ?? 0;
    final int wId = item.id ?? 0;

    num price = 0;
    num oldPrice = 0;
    String packSize = "";
    int? packPcs;
    String colorName = "";
    int? attrId;

    final cartProv = Provider.of<CartScreenProvider>(context);
    final List<ProductPackOption> sizeOptions = [];

    if (item.attribute != null && item.attribute!.isNotEmpty) {
      final sortedAttrs = List<Attribute>.from(item.attribute!)
        ..sort((a, b) => (a.price ?? 0).compareTo(b.price ?? 0));
      Attribute? inCartTarget;
      for (final a in sortedAttrs) {
        final String pLabel = (a.packSize ?? '').trim().isNotEmpty
            ? a.packSize!.trim()
            : ((a.quantity ?? '').trim().isNotEmpty &&
                    int.tryParse(a.quantity!.trim()) == null
                ? a.quantity!.trim()
                : 'Standard Pack');
        sizeOptions.add(ProductPackOption(
          attributeId: a.id,
          packSize: pLabel,
          packPcs: a.packPcs,
          price: a.price ?? 0,
          oldPrice: a.oldprice,
        ));
        if (inCartTarget == null &&
            (a.id ?? 0) > 0 &&
            cartProv.getProductAttributeCartQty(pId, attributeId: a.id) > 0) {
          inCartTarget = a;
        }
      }

      final validAttrs = sortedAttrs.where((a) => (a.price ?? 0) > 0).toList();
      final target = inCartTarget ??
          (validAttrs.isNotEmpty ? validAttrs.first : sortedAttrs.first);
      price = target.price ?? 0;
      oldPrice = target.oldprice ?? 0;
      attrId = target.id;
      packPcs = target.packPcs;
      final String resolvedPack = (target.packSize ?? '').trim();
      final String rawQty = (target.quantity ?? '').trim();
      if (resolvedPack.isNotEmpty) {
        packSize = resolvedPack;
      } else if (rawQty.isNotEmpty && int.tryParse(rawQty) == null) {
        packSize = rawQty;
      }
      colorName = (target.colorName ?? '').trim();
    }

    final bool hasDiscount = oldPrice > price && price > 0;
    final int discountPct =
        hasDiscount ? (((oldPrice - price) / oldPrice) * 100).round() : 0;

    final String companyLabel = (item.company ?? '').trim();
    final String brandLabel = (item.brand ?? '').trim();
    final String imgUrl = AppAssetImage.buildStorageImageUrl(item.image);

    void openAllSizesPopup() {
      ProductSizePickerSheet.show(
        context: context,
        productId: pId,
        brandId: item.brandid?.toString() ?? '0',
        productName: item.name ?? brandLabel,
        imageUrl: item.image,
        shadeName: colorName,
        selectedAttributeId: attrId,
        options: sizeOptions,
        isPurchasable: item.isPurchasable,
      );
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () {
          if (pId > 0) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    DescriptionPageScreen(productId: pId, colorId: "0"),
              ),
            );
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Image matching Blinkit/Home product card
              Expanded(
                flex: 5,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(15)),
                      child: Container(
                        color: Colors.white,
                        padding: const EdgeInsets.all(4),
                        child: AppNetworkImage(
                          imageUrl: imgUrl.isNotEmpty ? imgUrl : null,
                          fit: BoxFit.contain,
                          fallbackIcon: Icons.format_paint_outlined,
                        ),
                      ),
                    ),
                    if (hasDiscount && discountPct > 0)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: AppColors.primaryColor,
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryColor.withOpacity(0.28),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Text(
                            '$discountPct% OFF',
                            style: GoogleFonts.poppins(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 7,
                      right: 7,
                      child: Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        elevation: 2,
                        shadowColor: Colors.black26,
                        child: InkWell(
                          onTap: () async {
                            HapticFeedback.mediumImpact();
                            await wishProv.quickRemoveWishlist(
                              context: context,
                              wishlistId: wId.toString(),
                              productId: pId,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).clearSnackBars();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Removed from Wishlist",
                                      style: GoogleFonts.poppins(fontSize: 12)),
                                  duration: const Duration(milliseconds: 1000),
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                              );
                            }
                          },
                          customBorder: const CircleBorder(),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.favorite_rounded,
                              size: 16,
                              color: AppColors.primaryColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Product Details matching app card style
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (companyLabel.isNotEmpty)
                            Text(
                              companyLabel,
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryColor,
                                height: 1.15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (brandLabel.isNotEmpty)
                            Text(
                              brandLabel.toUpperCase(),
                              style: GoogleFonts.poppins(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF6B7280),
                                letterSpacing: 0.4,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          const SizedBox(height: 2),
                          Text(
                            item.name ?? "Factory Product",
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF111827),
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (packSize.isNotEmpty || colorName.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(5),
                                border:
                                    Border.all(color: const Color(0xFFE5E7EB)),
                              ),
                              child: Text(
                                [
                                  if (packSize.isNotEmpty) packSize,
                                  if (colorName.isNotEmpty) colorName,
                                ].join(' • '),
                                style: GoogleFonts.poppins(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF374151),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Price + Live Cart Stepper
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (hasDiscount)
                                  Text(
                                    "₹${oldPrice.toStringAsFixed(2)}",
                                    style: GoogleFonts.poppins(
                                      fontSize: 9.5,
                                      decoration: TextDecoration.lineThrough,
                                      color: const Color(0xFF94A3B8),
                                    ),
                                  ),
                                Text(
                                  price > 0
                                      ? "₹${price.toStringAsFixed(2)}"
                                      : "Factory Rate",
                                  style: GoogleFonts.poppins(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF111827),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if ((packPcs ?? 0) > 0)
                                  Text(
                                    formatBoxPcsSubtitle(packPcs),
                                    style: GoogleFonts.poppins(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF6B7280),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          ProductCartStepperButton(
                            productId: pId,
                            brandId: item.brandid?.toString() ?? '0',
                            attributeId: attrId?.toString(),
                            isCompact: true,
                            isPurchasable: item.isPurchasable,
                            onAddTap: openAllSizesPopup,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: const BoxDecoration(
                color: Color(0xFFFEF2F2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.favorite_outline_rounded,
                size: 44,
                color: AppColors.primaryColor,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "Your Wishlist is Empty",
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Save your favorite factory direct paints, primers, and hardware items by tapping the heart icon on any product card.",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: const Color(0xFF6B7280),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: Text(
                "Explore Factory Products",
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
