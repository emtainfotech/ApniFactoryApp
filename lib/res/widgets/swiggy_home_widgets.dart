import 'package:apni_factory/provider/cart_screen_provider.dart';
import 'package:apni_factory/model/home_screen_model.dart';
import 'package:apni_factory/provider/wishlist_screen_provider.dart';
import 'package:apni_factory/res/asset_image.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/widgets/app_network_image.dart';
import 'package:apni_factory/res/widgets/product_cart_stepper_button.dart';
import 'package:apni_factory/res/widgets/product_size_picker_sheet.dart';
import 'package:apni_factory/screens/brand_page_screen.dart';
import 'package:apni_factory/screens/description_page_screen.dart';
import 'package:apni_factory/screens/product_category_page_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

/// Formats a company's city and state into a clean "City, State" label.
String formatCompanyLocation(String? city, String? state) {
  bool isPlaceholder(String v) {
    final upper = v.toUpperCase();
    return upper.isEmpty ||
        upper == 'NA' ||
        upper == 'N/A' ||
        upper == 'NULL' ||
        upper == 'NONE' ||
        upper == '-';
  }

  final String rawC = (city ?? '').trim();
  final String rawS = (state ?? '').trim();
  final String c = isPlaceholder(rawC) ? '' : rawC;
  final String s = isPlaceholder(rawS) ? '' : rawS;
  if (c.isNotEmpty && s.isNotEmpty) return '$c, $s';
  if (c.isNotEmpty) return c;
  if (s.isNotEmpty) return s;
  return 'India';
}

/// Navigates from a Home Screen product tap directly to the Product Matrix
/// (showing all relevant shades & sizes for that product/brand/category),
/// falling back to the Company Storefront or Details only if category/company IDs are absent.
void openProductDetailsFromHome(BuildContext context, HomeProduct product) {
  final int catId = product.categoryId ?? 0;
  final int companyId = product.companyId ?? 0;
  final int brandId = product.brandId ?? 0;
  final int prodId = product.id ?? 0;

  if (catId > 0) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductCategoryPageScreen(
          bid: brandId,
          cid: catId,
          cmpid: companyId,
          focusPid: prodId,
        ),
      ),
    );
    return;
  }

  if (companyId > 0) {
    openCompanyStoreFromProduct(context, product);
    return;
  }

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => DescriptionPageScreen(
        productId: prodId,
        colorId: product.colorId ?? '0',
      ),
    ),
  );
}

/// Navigates from a product tap to the product's Company Store storefront
/// when [product.companyId] is available, falling back to details if absent.
void openCompanyStoreFromProduct(BuildContext context, HomeProduct product) {
  final int companyId = product.companyId ?? 0;
  if (companyId > 0) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BrandPageScreen(
          cmpid: companyId,
          cid: 0,
          scid: 0,
          highlightProduct: product,
        ),
      ),
    );
    return;
  }

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => DescriptionPageScreen(
        productId: product.id ?? 0,
        colorId: product.colorId ?? '0',
      ),
    ),
  );
}

/// Resolves the active pack size variant for a Home Screen [HomeProduct],
/// preferring explicit user choice, then any variant already present in cart.
HomeProductSizeVariant? resolveActiveHomeVariant(
  HomeProduct product,
  CartScreenProvider cartProv,
  HomeProductSizeVariant? explicitSelection,
) {
  if (explicitSelection != null) return explicitSelection;
  final List<HomeProductSizeVariant> variants = product.attributes;
  if (variants.isEmpty) return null;
  final int pid = product.id ?? 0;
  if (pid > 0) {
    for (final v in variants) {
      if ((v.attributeId ?? 0) > 0 &&
          cartProv.getProductAttributeCartQty(pid, attributeId: v.attributeId) >
              0) {
        return v;
      }
    }
  }
  return variants.first;
}

/// Home-screen specialized All-Sizes quick-add sheet with factory header,
/// shade swatch, live steppers per pack size, and Factory Store shortcut.
Future<void> showHomeProductSizePicker(
  BuildContext context, {
  required HomeProduct product,
  int? selectedAttributeId,
  ValueChanged<HomeProductSizeVariant>? onVariantSelected,
}) {
  final List<HomeProductSizeVariant> variants = product.attributes;
  final List<ProductPackOption> options = variants
      .map((v) => ProductPackOption(
            attributeId: v.attributeId,
            packSize: (v.packSize ?? '').trim().isNotEmpty
                ? v.packSize!.trim()
                : 'Standard Pack',
            packPcs: v.packPcs,
            price: v.price ?? 0,
            oldPrice: v.oldPrice,
          ))
      .toList();

  return ProductSizePickerSheet.show(
    context: context,
    productId: product.id ?? 0,
    brandId: product.brandId?.toString() ?? '1',
    productName: product.name ?? product.brandName ?? 'Factory Product',
    imageUrl: product.image,
    companyName: (product.companyName ?? '').trim().isNotEmpty
        ? product.companyName!.trim()
        : 'Factory Direct',
    companyLocation: formatCompanyLocation(
      product.companyCity,
      product.companyState,
    ),
    colorId: product.colorId ?? '0',
    shadeHex: product.colorHex,
    shadeImage: product.hexcodeImage,
    shadeName: product.colorName,
    selectedAttributeId: selectedAttributeId ?? product.attributeId,
    options: options,
    isHomeScreen: true,
    isPurchasable: product.isPurchasable,
    onVisitFactory: () => openCompanyStoreFromProduct(context, product),
    onOptionSelected: (opt) {
      if (onVariantSelected == null) return;
      final matched = variants.firstWhere(
        (v) => v.attributeId == opt.attributeId,
        orElse: () => HomeProductSizeVariant(
          attributeId: opt.attributeId,
          packSize: opt.packSize,
          packPcs: opt.packPcs,
          price: opt.price,
          oldPrice: opt.oldPrice,
        ),
      );
      onVariantSelected(matched);
    },
  );
}

/// Shared wishlist toggle action with haptic and floating snackbar feedback.
Future<void> toggleProductWishlist(
  BuildContext context, {
  required int productId,
  required String colorId,
}) async {
  if (productId <= 0) return;
  HapticFeedback.lightImpact();
  final wishProv = Provider.of<WishlistProvider>(context, listen: false);
  final bool nowWishlisted = await wishProv.toggleWishlist(
    context: context,
    productId: productId,
    color: colorId,
  );
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).clearSnackBars();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: const Duration(milliseconds: 1100),
      margin: const EdgeInsets.only(bottom: 70, left: 16, right: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor:
          nowWishlisted ? const Color(0xFFE11D48) : const Color(0xFF1E293B),
      content: Row(
        children: [
          Icon(
            nowWishlisted
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: Colors.white,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            nowWishlisted ? 'Saved to Wishlist' : 'Removed from Wishlist',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Resolves an illustrative icon based on category keywords.
IconData getCategoryIcon(String? name) {
  final lower = (name ?? '').toLowerCase();
  if (lower.contains('paint') || lower.contains('distemper')) {
    return Icons.format_paint_rounded;
  }
  if (lower.contains('putty') || lower.contains('gypsum')) {
    return Icons.handyman_rounded;
  }
  if (lower.contains('primer')) return Icons.brush_rounded;
  if (lower.contains('auto') || lower.contains('car')) {
    return Icons.directions_car_rounded;
  }
  if (lower.contains('tarpine') ||
      lower.contains('thinner') ||
      lower.contains('solvent')) {
    return Icons.science_rounded;
  }
  if (lower.contains('water') || lower.contains('proof')) {
    return Icons.water_drop_rounded;
  }
  if (lower.contains('enamel') || lower.contains('coat')) {
    return Icons.layers_rounded;
  }
  if (lower.contains('clean') || lower.contains('home')) {
    return Icons.cleaning_services_rounded;
  }
  return Icons.palette_outlined;
}

/// Swiggy-style circular platter category tile with active orange ring and check badge.
class SwiggyCategoryPlatterChip extends StatelessWidget {
  final String label;
  final String? imagePath;
  final bool isSelected;
  final bool isAll;
  final VoidCallback onTap;

  const SwiggyCategoryPlatterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.imagePath,
    this.isAll = false,
  });

  @override
  Widget build(BuildContext context) {
    final String img = (imagePath ?? '').trim();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 70,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 52,
                  height: 52,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primaryColor
                          : AppColors.primaryColor.withOpacity(0.85),
                      width: isSelected ? 2.4 : 1.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isSelected
                            ? AppColors.primaryColor.withOpacity(0.22)
                            : AppColors.primaryColor.withOpacity(0.08),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: isAll
                        ? Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFFFEF08A), Color(0xFFF59E0B)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: const Icon(
                              Icons.apps_rounded,
                              size: 24,
                              color: Color(0xFF78350F),
                            ),
                          )
                        : AppNetworkImage(
                            imageUrl: AppAssetImage.buildStorageImageUrl(img),
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            fallbackIcon: getCategoryIcon(label),
                          ),
                  ),
                ),
                if (isSelected)
                  Positioned(
                    top: -1,
                    right: -1,
                    child: Container(
                      width: 17,
                      height: 17,
                      decoration: BoxDecoration(
                        color: AppColors.primaryColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 10,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? const Color(0xFFEA580C)
                      : const Color(0xFF374151),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Swiggy "Top Offers" portrait card showcasing verified factories with photo and promo scrim.
class SwiggyTopOfferCompanyCard extends StatelessWidget {
  final HomeCompany company;
  final String? fallbackImage;
  final String offerHeadline;
  final String offerSubline;
  final VoidCallback onTap;

  const SwiggyTopOfferCompanyCard({
    super.key,
    required this.company,
    required this.onTap,
    this.fallbackImage,
    this.offerHeadline = 'FACTORY DIRECT',
    this.offerSubline = 'WHOLESALE RATES',
  });

  @override
  Widget build(BuildContext context) {
    final String logoUrl = AppAssetImage.buildStorageImageUrl(company.logo);
    final String photoUrl = AppAssetImage.buildStorageImageUrl(company.photo);
    final String fallbackUrl = AppAssetImage.buildStorageImageUrl(fallbackImage);
    final String imgUrl = logoUrl.isNotEmpty
        ? logoUrl
        : (photoUrl.isNotEmpty ? photoUrl : fallbackUrl);
    final String locationLabel = formatCompanyLocation(company.city, company.state);
    final num mov = company.minordervalue ?? 0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 150,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 146,
                width: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 34),
                      child: AppNetworkImage(
                        imageUrl: imgUrl.isNotEmpty ? imgUrl : null,
                        width: 150,
                        height: 146,
                        fit: BoxFit.contain,
                        fallbackIcon: Icons.factory_outlined,
                      ),
                    ),
                    // Dark bottom scrim matching Swiggy Top Offers portrait cards
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.12),
                              Colors.transparent,
                              Colors.black.withOpacity(0.84),
                            ],
                            stops: const [0.0, 0.45, 1.0],
                          ),
                        ),
                      ),
                    ),
                    // Top promo pill
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          gradient: company.isPurchasable
                              ? const LinearGradient(
                                  colors: [Color(0xFFFB7185), Color(0xFFE11D48)],
                                )
                              : const LinearGradient(
                                  colors: [Color(0xFFD97706), Color(0xFFB45309)],
                                ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                                company.isPurchasable
                                    ? Icons.verified_rounded
                                    : Icons.visibility_outlined,
                                size: 10,
                                color: Colors.white),
                            const SizedBox(width: 3),
                            Text(
                              company.isPurchasable
                                  ? 'FACTORY'
                                  : 'DEMO • UNAVAILABLE',
                              style: GoogleFonts.poppins(
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Bottom bold promo copy over scrim
                    Positioned(
                      bottom: 8,
                      left: 10,
                      right: 10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            offerHeadline,
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              height: 1.05,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            offerSubline,
                            style: GoogleFonts.poppins(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withOpacity(0.92),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              company.name ?? 'Verified Factory',
              style: GoogleFonts.poppins(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF111827),
                height: 1.15,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 11,
                  color: Color(0xFF6B7280),
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    locationLabel,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF6B7280),
                      height: 1.15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: const BoxDecoration(
                    color: Color(0xFF15803D),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.star_rounded,
                      size: 9, color: Colors.white),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    mov > 0
                        ? '4.4 • MOV ₹${mov.toStringAsFixed(0)}'
                        : '4.4 • Direct Dispatch',
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1F2937),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Swiggy horizontal-split feed card matching the reference feed screenshots.
/// Tapping the card calls [onTap] (Product Matrix), while tapping "Visit Factory"
/// calls [onVisitFactory] (defaulting to [openCompanyStoreFromProduct] / [BrandPageScreen]).
class SwiggyHorizontalFeedCard extends StatelessWidget {
  final HomeProduct product;
  final VoidCallback onTap;
  final VoidCallback? onVisitFactory;
  final HomeProductSizeVariant? selectedVariant;
  final ValueChanged<HomeProductSizeVariant>? onVariantSelected;

  const SwiggyHorizontalFeedCard({
    super.key,
    required this.product,
    required this.onTap,
    this.onVisitFactory,
    this.selectedVariant,
    this.onVariantSelected,
  });

  @override
  Widget build(BuildContext context) {
    final cartProv = Provider.of<CartScreenProvider>(context);
    final HomeProductSizeVariant? activeVariant =
        resolveActiveHomeVariant(product, cartProv, selectedVariant);
    final num price = activeVariant?.price ?? product.price ?? 0;
    final num oldPrice = activeVariant?.oldPrice ?? product.oldprice ?? 0;
    final int? effectiveAttrId =
        activeVariant?.attributeId ?? product.attributeId;
    final String displayPackSize =
        (activeVariant?.packSize ?? product.packSize ?? '').trim();
    final int? displayPackPcs = activeVariant?.packPcs ?? product.packPcs;
    final String boxPcsSubtitle = formatBoxPcsSubtitle(displayPackPcs);
    final bool hasDiscount = oldPrice > price && price > 0;
    final int discountPct =
        hasDiscount ? (((oldPrice - price) / oldPrice) * 100).round() : 0;

    final String img = (product.image ?? '').trim();
    final String imgUrl = AppAssetImage.buildStorageImageUrl(img);

    final String companyLabel = (product.companyName ?? '').trim().isNotEmpty
        ? product.companyName!.trim()
        : 'Factory Direct';
    final String locationLabel =
        formatCompanyLocation(product.companyCity, product.companyState);
    final String subtitleLine = [
      if ((product.categoryName ?? '').trim().isNotEmpty)
        product.categoryName!.trim(),
      if ((product.brandName ?? '').trim().isNotEmpty) product.brandName!.trim(),
    ].join(' • ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF1F5F9)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left portrait image with bottom scrim ("ITEMS AT ₹...") & heart
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 118,
                  height: 134,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: AppNetworkImage(
                            imageUrl: imgUrl.isNotEmpty ? imgUrl : null,
                            width: 118,
                            height: 134,
                            fit: BoxFit.contain,
                            fallbackIcon: Icons.format_paint_outlined,
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withOpacity(0.10),
                                Colors.transparent,
                                Colors.black.withOpacity(0.82),
                              ],
                              stops: const [0.0, 0.45, 1.0],
                            ),
                          ),
                        ),
                      ),
                      // In-Cart ADDED / Unavailable Badge Top Left
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Builder(
                          builder: (context) {
                            if (!product.isPurchasable) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD97706),
                                  borderRadius: BorderRadius.circular(6),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.block_rounded,
                                        color: Colors.white, size: 10),
                                    const SizedBox(width: 3),
                                    Text(
                                      "CURRENTLY UNAVAILABLE",
                                      style: GoogleFonts.poppins(
                                        fontSize: 8,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                            final int cQty =
                                cartProv.getProductCartQty(product.id ?? 0);
                            if (cQty <= 0) return const SizedBox.shrink();
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF15803D),
                                borderRadius: BorderRadius.circular(6),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.check_circle_rounded,
                                      color: Colors.white, size: 10),
                                  const SizedBox(width: 3),
                                  Text(
                                    "ADDED ($cQty)",
                                    style: GoogleFonts.poppins(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      // Wishlist Heart Icon Top Right
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Consumer<WishlistProvider>(
                          builder: (context, wishProv, _) {
                            final bool isWishlisted =
                                wishProv.isWishlisted(product.id);
                            return InkWell(
                              onTap: () => toggleProductWishlist(
                                context,
                                productId: product.id ?? 0,
                                colorId: product.colorId ?? '0',
                              ),
                              customBorder: const CircleBorder(),
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.35),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isWishlisted
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 16,
                                  color: isWishlisted
                                      ? const Color(0xFFEF4444)
                                      : Colors.white,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      // Bottom scrim label ("ITEMS / AT ₹...")
                      Positioned(
                        bottom: 8,
                        left: 8,
                        right: 8,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              hasDiscount && discountPct > 0
                                  ? 'UP TO $discountPct% OFF'
                                  : 'ITEMS',
                              style: GoogleFonts.poppins(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withOpacity(0.92),
                                letterSpacing: 0.4,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              price > 0
                                  ? 'AT ₹${price.toStringAsFixed(2)}'
                                  : 'FACTORY RATE',
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                height: 1.05,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Right details column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7ED),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFFFED7AA)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.bolt_rounded,
                                  size: 11, color: Color(0xFFEA580C)),
                              Text(
                                'FACTORY DIRECT',
                                style: GoogleFonts.poppins(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFFC2410C),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (displayPackSize.isNotEmpty ||
                            product.attributes.isNotEmpty)
                          GestureDetector(
                            onTap: () => showHomeProductSizePicker(
                              context,
                              product: product,
                              selectedAttributeId: effectiveAttrId,
                              onVariantSelected: onVariantSelected,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: AppColors.primaryColor.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color:
                                      AppColors.primaryColor.withOpacity(0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      displayPackSize.isNotEmpty
                                          ? displayPackSize
                                          : '${product.attributes.length} Sizes',
                                      style: GoogleFonts.poppins(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primaryColor,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 12,
                                    color: AppColors.primaryColor,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      companyLabel,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111827),
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 12,
                          color: Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            locationLabel,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF6B7280),
                              height: 1.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: const BoxDecoration(
                            color: Color(0xFF15803D),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.star_rounded,
                              size: 10, color: Colors.white),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '4.2 • Bulk Dispatch',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1F2937),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    if (subtitleLine.isNotEmpty)
                      Text(
                        subtitleLine,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF6B7280),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    Text(
                      product.name ?? product.brandName ?? 'Factory Product',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF6B7280),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    // Price and Stepper Button Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (hasDiscount)
                              Text(
                                '₹${oldPrice.toStringAsFixed(2)}',
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  decoration: TextDecoration.lineThrough,
                                  color: const Color(0xFF94A3B8),
                                ),
                              ),
                            Text(
                              price > 0 ? '₹${price.toStringAsFixed(2)}' : 'Factory Rate',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF111827),
                              ),
                            ),
                            if (boxPcsSubtitle.isNotEmpty)
                              Text(
                                boxPcsSubtitle,
                                style: GoogleFonts.poppins(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                          ],
                        ),
                        ProductCartStepperButton(
                          productId: product.id ?? 0,
                          brandId: product.brandId?.toString() ?? '1',
                          attributeId: effectiveAttrId?.toString(),
                          isPurchasable: product.isPurchasable,
                          onAddTap: () => showHomeProductSizePicker(
                            context,
                            product: product,
                            selectedAttributeId: effectiveAttrId,
                            onVariantSelected: onVariantSelected,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Swiggy Footer Pill ("FACTORY RATES" + "Visit Factory")
                    Container(
                      padding: const EdgeInsets.fromLTRB(10, 2, 4, 2),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFF5F5), Color(0xFFFFFFFF)],
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFEE2E2)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              hasDiscount && (oldPrice - price) > 0
                                  ? 'SAVE ₹${(oldPrice - price).toStringAsFixed(2)} DIRECT'
                                  : 'FACTORY RATES',
                              style: GoogleFonts.poppins(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFFDC2626),
                                letterSpacing: 0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: onVisitFactory ??
                                  () => openCompanyStoreFromProduct(
                                      context, product),
                              borderRadius: BorderRadius.circular(6),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 3),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Visit Factory',
                                      style: GoogleFonts.poppins(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFFEA580C),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 11,
                                      color: Color(0xFFEA580C),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Swiggy "Top Offers" portrait card showcasing top discounted products matching screenshots.
class SwiggyTopOfferProductCard extends StatelessWidget {
  final HomeProduct product;
  final VoidCallback onTap;
  final HomeProductSizeVariant? selectedVariant;
  final ValueChanged<HomeProductSizeVariant>? onVariantSelected;

  const SwiggyTopOfferProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.selectedVariant,
    this.onVariantSelected,
  });

  @override
  Widget build(BuildContext context) {
    final cartProv = Provider.of<CartScreenProvider>(context);
    final HomeProductSizeVariant? activeVariant =
        resolveActiveHomeVariant(product, cartProv, selectedVariant);
    final num price = activeVariant?.price ?? product.price ?? 0;
    final num oldPrice = activeVariant?.oldPrice ?? product.oldprice ?? 0;
    final int? effectiveAttrId =
        activeVariant?.attributeId ?? product.attributeId;
    final int? displayPackPcs = activeVariant?.packPcs ?? product.packPcs;
    final String boxPcsSubtitle = formatBoxPcsSubtitle(displayPackPcs);
    final bool hasDiscount = oldPrice > price && price > 0;
    final int discountPct =
        hasDiscount ? (((oldPrice - price) / oldPrice) * 100).round() : 0;

    final String img = (product.image ?? '').trim();
    final String imgUrl = AppAssetImage.buildStorageImageUrl(img);

    final String companyLabel = (product.companyName ?? '').trim().isNotEmpty
        ? product.companyName!.trim()
        : 'Factory Direct';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 156,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Image with Scrim, Discount Overlay, Heart, and Pink Pill
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: SizedBox(
                height: 125,
                width: 156,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: AppNetworkImage(
                          imageUrl: imgUrl.isNotEmpty ? imgUrl : null,
                          width: 156,
                          height: 125,
                          fit: BoxFit.contain,
                          fallbackIcon: Icons.format_paint_outlined,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.12),
                              Colors.transparent,
                              Colors.black.withOpacity(0.85),
                            ],
                            stops: const [0.0, 0.45, 1.0],
                          ),
                        ),
                      ),
                    ),
                    // In-Cart ADDED or Pink Offer badge at top left
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Builder(
                        builder: (context) {
                          if (!product.isPurchasable) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(6),
                                border:
                                    Border.all(color: const Color(0xFFFCD34D)),
                              ),
                              child: Text(
                                'CURRENTLY UNAVAILABLE',
                                style: GoogleFonts.poppins(
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF92400E),
                                ),
                              ),
                            );
                          }
                          final int cQty =
                              cartProv.getProductCartQty(product.id ?? 0);
                          if (cQty > 0) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF15803D),
                                borderRadius: BorderRadius.circular(6),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.check_circle_rounded, color: Colors.white, size: 9),
                                  const SizedBox(width: 3),
                                  Text(
                                    "ADDED ($cQty)",
                                    style: GoogleFonts.poppins(
                                      fontSize: 8,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFB7185), Color(0xFFE11D48)],
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              hasDiscount && discountPct > 0 ? '$discountPct% OFF' : 'SPECIAL DEAL',
                              style: GoogleFonts.poppins(
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    // Heart icon top right
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Consumer<WishlistProvider>(
                        builder: (context, wishProv, _) {
                          final bool isWishlisted = wishProv.isWishlisted(product.id);
                          return InkWell(
                            onTap: () => toggleProductWishlist(
                              context,
                              productId: product.id ?? 0,
                              colorId: product.colorId ?? '0',
                            ),
                            customBorder: const CircleBorder(),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.35),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isWishlisted
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 14,
                                color: isWishlisted ? const Color(0xFFEF4444) : Colors.white,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    // Big Discount Banner at bottom of image (matching "70% OFF UPTO ₹140")
                    Positioned(
                      bottom: 6,
                      left: 8,
                      right: 8,
                      child: Text(
                        hasDiscount && discountPct > 0
                            ? '$discountPct% OFF'
                            : 'ITEMS AT ₹${price.toStringAsFixed(2)}',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.05,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Details
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    companyLabel,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF111827),
                      height: 1.15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    formatCompanyLocation(product.companyCity, product.companyState),
                    style: GoogleFonts.poppins(
                      fontSize: 9.5,
                      color: const Color(0xFF6B7280),
                      height: 1.15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Color(0xFF15803D),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.star_rounded, size: 8, color: Colors.white),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '4.2 • 24-48 hrs',
                          style: GoogleFonts.poppins(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1F2937),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    product.name ?? product.brandName ?? 'Factory Product',
                    style: GoogleFonts.poppins(
                      fontSize: 9.5,
                      color: const Color(0xFF6B7280),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '₹${price.toStringAsFixed(2)}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF111827),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (boxPcsSubtitle.isNotEmpty)
                              Text(
                                boxPcsSubtitle,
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
                      ProductCartStepperButton(
                        productId: product.id ?? 0,
                        brandId: product.brandId?.toString() ?? '1',
                        attributeId: effectiveAttrId?.toString(),
                        isCompact: true,
                        isPurchasable: product.isPurchasable,
                        onAddTap: () => showHomeProductSizePicker(
                          context,
                          product: product,
                          selectedAttributeId: effectiveAttrId,
                          onVariantSelected: onVariantSelected,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Blinkit-style subcategory poster showing strictly category-specific products
/// (1, 2 close together, or 3 grouped), falling back to the admin category image when none exist.
class CategoryProductCollagePoster extends StatelessWidget {
  final List<String> productImages;
  final String? fallbackImage;
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const CategoryProductCollagePoster({
    super.key,
    required this.productImages,
    this.fallbackImage,
    this.width = 96,
    this.height = 82,
    this.borderRadius,
  });

  static bool _isDefaultPlaceholder(String path) {
    final String lower = path.trim().toLowerCase();
    return lower.isEmpty ||
        lower == 'default.png' ||
        lower == 'default.jpg' ||
        lower == 'null' ||
        lower == 'na' ||
        lower.endsWith('/default.png') ||
        lower.endsWith('/default.jpg');
  }

  @override
  Widget build(BuildContext context) {
    final List<String> validProductImgs = productImages
        .map((e) => e.trim())
        .where((e) => !_isDefaultPlaceholder(e))
        .toSet()
        .take(3)
        .toList();

    final String cleanFallback = (fallbackImage ?? '').trim();
    final bool hasFallback = !_isDefaultPlaceholder(cleanFallback);

    final BorderRadius effectiveRadius =
        borderRadius ?? BorderRadius.circular(14);

    Widget buildFloatingProduct(String url, double w, double h) {
      return SizedBox(
        width: w,
        height: h,
        child: AppNetworkImage(
          imageUrl: url,
          width: w,
          height: h,
          fit: BoxFit.contain,
          fallbackIcon: Icons.category_outlined,
        ),
      );
    }

    Widget content;
    if (validProductImgs.length >= 3) {
      final double sideW = width * 0.45;
      final double sideH = height * 0.78;
      final double centerW = width * 0.55;
      final double centerH = height * 0.88;

      content = Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: width * 0.04,
            bottom: height * 0.05,
            child: buildFloatingProduct(validProductImgs[0], sideW, sideH),
          ),
          Positioned(
            right: width * 0.04,
            bottom: height * 0.05,
            child: buildFloatingProduct(validProductImgs[1], sideW, sideH),
          ),
          Positioned(
            bottom: height * 0.04,
            child: buildFloatingProduct(validProductImgs[2], centerW, centerH),
          ),
        ],
      );
    } else if (validProductImgs.length == 2) {
      // Blinkit-style close-set pair
      final double leftW = width * 0.50;
      final double leftH = height * 0.84;
      final double rightW = width * 0.52;
      final double rightH = height * 0.88;
      content = Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: width * 0.09,
            bottom: height * 0.05,
            child: buildFloatingProduct(validProductImgs[0], leftW, leftH),
          ),
          Positioned(
            right: width * 0.09,
            bottom: height * 0.04,
            child: buildFloatingProduct(validProductImgs[1], rightW, rightH),
          ),
        ],
      );
    } else if (validProductImgs.length == 1) {
      // Single product in this category
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: buildFloatingProduct(
            validProductImgs.first,
            width * 0.78,
            height * 0.88,
          ),
        ),
      );
    } else if (hasFallback) {
      // Default image uploaded from Admin when category has 0 products
      content = AppNetworkImage(
        imageUrl: cleanFallback,
        width: width,
        height: height,
        fit: BoxFit.cover,
        fallbackIcon: Icons.category_outlined,
      );
    } else {
      content = const Center(
        child: Icon(
          Icons.category_outlined,
          color: Color(0xFFEA580C),
          size: 28,
        ),
      );
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFECF3FB),
        borderRadius: effectiveRadius,
      ),
      child: ClipRRect(
        borderRadius: effectiveRadius,
        child: content,
      ),
    );
  }
}
