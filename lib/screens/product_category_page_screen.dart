import 'package:apni_factory/model/product_category_list_model.dart'
    show MatrixBrandGroup, ProductSizeVariant;
import 'package:apni_factory/provider/cart_screen_provider.dart';
import 'package:apni_factory/provider/product_category_list_screen_provider.dart';
import 'package:apni_factory/res/asset_image.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/widgets/app_network_image.dart';
import 'package:apni_factory/res/widgets/app_state_views.dart';
import 'package:apni_factory/res/widgets/global_cart_container.dart';
import 'package:apni_factory/res/widgets/product_cart_stepper_button.dart';
import 'package:apni_factory/res/widgets/product_size_picker_sheet.dart';
import 'package:apni_factory/res/widgets/swiggy_home_widgets.dart';
import 'package:apni_factory/screens/cart_screen.dart';
import 'package:apni_factory/screens/description_page_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class ProductCategoryPageScreen extends StatefulWidget {
  final int bid;
  final int cid;
  final int scid;
  final int cmpid;
  final int focusPid;
  const ProductCategoryPageScreen({
    super.key,
    required this.bid,
    required this.cid,
    this.scid = 0,
    this.cmpid = 0,
    this.focusPid = 0,
  });

  @override
  State<ProductCategoryPageScreen> createState() =>
      _ProductCategoryPageScreenState();
}

class _ProductCategoryPageScreenState extends State<ProductCategoryPageScreen> {
  final Set<String> _addedItemKeys = {};
  final Map<String, ProductSizeVariant> _selectedVariants = {};
  final ScrollController _gridScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _gridScrollController.addListener(_onGridScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _onGridScroll() {
    if (!_gridScrollController.hasClients || !mounted) return;
    final pos = _gridScrollController.position;
    if (pos.maxScrollExtent - pos.pixels <= 250) {
      Provider.of<ProductCategoryListScreenProvider>(context, listen: false)
          .loadMoreProducts();
    }
  }

  @override
  void dispose() {
    _gridScrollController.removeListener(_onGridScroll);
    _gridScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final provider =
        Provider.of<ProductCategoryListScreenProvider>(context, listen: false);
    final cartProvider =
        Provider.of<CartScreenProvider>(context, listen: false);

    provider.resetState();
    await provider.productCategoryListScreen(
      context: context,
      bid: widget.bid,
      cid: widget.cid,
      scid: widget.scid,
      cmpid: widget.cmpid,
      focusPid: widget.focusPid,
    );
    await cartProvider.userCart(context: context, isSilent: true);
  }

  void _handleQuickAdd(
    BuildContext context,
    String itemKey,
    int productId,
    String brandId,
    String productName,
  ) async {
    final cartProvider = Provider.of<CartScreenProvider>(context, listen: false);
    setState(() {
      _addedItemKeys.add(itemKey);
    });

    final success = await cartProvider.quickAddToCart(
      context: context,
      productId: productId.toString(),
      brandId: brandId,
    );

    if (mounted) {
      if (!success) {
        setState(() {
          _addedItemKeys.remove(itemKey);
        });
      }
      if (success) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "$productName added to cart",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF16A34A),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            action: SnackBarAction(
              label: "VIEW CART",
              textColor: Colors.white,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CartScreen()),
                );
              },
            ),
          ),
        );
      }
      Future.delayed(const Duration(milliseconds: 1800), () {
        if (mounted) {
          setState(() {
            _addedItemKeys.remove(itemKey);
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final double height = MediaQuery.of(context).size.height;
    final double width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        titleSpacing: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_rounded,
                size: 18, color: AppColors.secondaryColor),
          ),
          onPressed: () {
            Provider.of<ProductCategoryListScreenProvider>(context, listen: false)
                .resetState();
            Navigator.pop(context);
          },
        ),
        title: Consumer<ProductCategoryListScreenProvider>(
          builder: (context, provider, child) {
            final String companyName =
                provider.productListBySubCategoryScreenModel?.data?.companyName ??
                    provider.productCategoryListScreenModel?.data?.companyName ??
                    "";
            final String brandName =
                provider.productCategoryListScreenModel?.data?.brandname ?? "";
            final String title = companyName.isNotEmpty
                ? companyName
                : (brandName.isNotEmpty
                    ? brandName
                    : (provider.selectedCategory ?? "Products"));
            final String subtitle = companyName.isNotEmpty && brandName.isNotEmpty
                ? "$brandName • Single Company Factory"
                : (companyName.isNotEmpty
                    ? "Verified Company Factory"
                    : "Wholesale Factory Direct");
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondaryColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF16A34A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            );
          },
        ),
        actions: [
          Consumer<CartScreenProvider>(
            builder: (context, cartProvider, child) {
              final int count = cartProvider.userCartModel?.counter ?? 0;
              return InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CartScreen()),
                  );
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFFEDD5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.shopping_bag_outlined,
                          size: 18, color: Color(0xFFEA580C)),
                      if (count > 0) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEA580C),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            count.toString(),
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<ProductCategoryListScreenProvider>(
        builder: (context, provider, child) {
          if (provider.loadingProductCategoryListScreen) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryColor),
            );
          }

          if (provider.errorMessage != null) {
            return AppErrorRetryView(
              message: provider.errorMessage!,
              onRetry: _loadData,
            );
          }

          final subcategories = (provider.subCategoryDetails != null &&
                  provider.subCategoryDetails!.isNotEmpty)
              ? provider.subCategoryDetails!
              : (provider.productCategoryListScreenModel?.data?.subcategory ??
                  []);
          final products = provider.productDetails ?? [];
          final availableBrands = provider.currentAvailableBrands;
          final bool showBrandSelectorFirst =
              widget.bid == 0 && provider.shouldPromptBrandSelection;
          final filteredProducts = provider.filteredMatrixProducts;
          final visibleProducts = provider.paginatedProducts;
          MatrixBrandGroup? activeBrandObj;
          if (provider.selectedMatrixBrandKey != null &&
              provider.selectedMatrixBrandKey != '_ALL_') {
            for (final b in availableBrands) {
              if (b.key == provider.selectedMatrixBrandKey) {
                activeBrandObj = b;
                break;
              }
            }
          }

          return Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left: Subcategories Sidebar
                  if (subcategories.isNotEmpty)
                    Container(
                      width: 90,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          right: BorderSide(color: Color(0xFFEEEEEE), width: 1),
                        ),
                      ),
                      child: ListView.builder(
                        itemCount: subcategories.length,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        physics: const BouncingScrollPhysics(),
                        itemBuilder: (context, index) {
                          final subcat = subcategories[index];
                          final bool isSelected =
                              provider.selectedCategoryIndex == index;

                          return InkWell(
                            onTap: () {
                              provider.selectedSubCategory(
                                index: index,
                                context: context,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFFFF7ED)
                                    : Colors.transparent,
                                border: Border(
                                  left: BorderSide(
                                    color: isSelected
                                        ? const Color(0xFFEA580C)
                                        : Colors.transparent,
                                    width: 3.5,
                                  ),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    height: 54,
                                    width: 60,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFFEA580C)
                                            : const Color(0xFFE2E8F0),
                                        width: isSelected ? 1.5 : 1,
                                      ),
                                    ),
                                    child: CategoryProductCollagePoster(
                                      productImages: (subcat.productImages is List<String>)
                                          ? (subcat.productImages as List<String>)
                                          : const <String>[],
                                      fallbackImage: subcat.image?.toString(),
                                      width: 58,
                                      height: 52,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    subcat.name ?? "",
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? const Color(0xFFEA580C)
                                          : const Color(0xFF4B5563),
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                  // Right: Products List / Grid
                  Expanded(
                    child: provider.loadingProductListBySubcategory
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primaryColor,
                            ),
                          )
                        : products.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF3F4F6),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Icon(
                                        Icons.inventory_2_outlined,
                                        size: 40,
                                        color: Color(0xFF9CA3AF),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      "No Products Available",
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.secondaryColor,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Select another subcategory from the left",
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: AppColors.lightText,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : showBrandSelectorFirst
                                ? _buildBrandSelectionPane(
                                    context,
                                    provider,
                                    availableBrands,
                                    products.length,
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Selected Brand Filter / Subcategory Header Tag
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        decoration: const BoxDecoration(
                                          color: Colors.white,
                                          border: Border(
                                            bottom: BorderSide(
                                                color: Color(0xFFEEEEEE),
                                                width: 1),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Row(
                                                children: [
                                                  if (widget.bid == 0 &&
                                                      availableBrands.length >=
                                                          2) ...[
                                                    InkWell(
                                                      onTap: () => provider
                                                          .selectMatrixBrand(
                                                              null),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 8,
                                                                vertical: 4),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: const Color(
                                                              0xFFFFF7ED),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(8),
                                                          border: Border.all(
                                                              color: const Color(
                                                                  0xFFFED7AA)),
                                                        ),
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            const Icon(
                                                                Icons
                                                                    .arrow_back_ios_new_rounded,
                                                                size: 11,
                                                                color: Color(
                                                                    0xFFEA580C)),
                                                            const SizedBox(
                                                                width: 4),
                                                            Text(
                                                              'Brands',
                                                              style: GoogleFonts
                                                                  .poppins(
                                                                fontSize: 10.5,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                color: const Color(
                                                                    0xFFEA580C),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                  ],
                                                  Flexible(
                                                    child: Text(
                                                      activeBrandObj != null
                                                          ? "${activeBrandObj.name} (${filteredProducts.length})"
                                                          : (provider
                                                                  .hasMoreProducts
                                                              ? "Showing ${visibleProducts.length} of ${filteredProducts.length}"
                                                              : "${filteredProducts.length} Products Found"),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style:
                                                          GoogleFonts.poppins(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: const Color(
                                                            0xFF374151),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFDCFCE7),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                "FACTORY RATES",
                                                style: GoogleFonts.poppins(
                                                  fontSize: 8.5,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      const Color(0xFF166534),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                  // Paired Adaptive 2-Column Product Matrix (prevents long-name clipping)
                                  Expanded(
                                    child: ListView.builder(
                                      controller: _gridScrollController,
                                      padding: const EdgeInsets.fromLTRB(
                                          10, 10, 10, 80),
                                      physics: const BouncingScrollPhysics(),
                                      itemCount: (visibleProducts.length / 2).ceil(),
                                      itemBuilder: (context, rowIndex) {
                                        final int firstIndex = rowIndex * 2;
                                        final int secondIndex = firstIndex + 1;
                                        final firstProd = visibleProducts[firstIndex];
                                        final String firstKey =
                                            '${firstProd.pid ?? 0}_${firstProd.colorid?.toString() ?? "0"}_${firstProd.name ?? ''}';

                                        Widget firstCard = _buildProductCard(
                                          context,
                                          firstProd,
                                          _addedItemKeys.contains(firstKey),
                                          firstKey,
                                        );

                                        Widget secondCard;
                                        if (secondIndex < visibleProducts.length) {
                                          final secondProd = visibleProducts[secondIndex];
                                          final String secondKey =
                                              '${secondProd.pid ?? 0}_${secondProd.colorid?.toString() ?? "0"}_${secondProd.name ?? ''}';
                                          secondCard = _buildProductCard(
                                            context,
                                            secondProd,
                                            _addedItemKeys.contains(secondKey),
                                            secondKey,
                                          );
                                        } else {
                                          secondCard = const SizedBox.shrink();
                                        }

                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 10),
                                          child: IntrinsicHeight(
                                            child: Row(
                                              crossAxisAlignment: CrossAxisAlignment.stretch,
                                              children: [
                                                Expanded(child: firstCard),
                                                const SizedBox(width: 8),
                                                Expanded(child: secondCard),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  if (provider.hasMoreProducts)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Center(
                                        child: TextButton(
                                          onPressed: provider.loadMoreProducts,
                                          child: Text(
                                            'Load more products',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primaryColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                  ),
                ],
              ),

              // Floating Global Cart Pill
              GlobalCartContainer(width: width, height: height),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBrandSelectionPane(
    BuildContext context,
    ProductCategoryListScreenProvider provider,
    List<MatrixBrandGroup> brands,
    int totalProductsCount,
  ) {
    final String catTitle =
        (provider.selectedCategory ?? 'This Category').trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: Color(0xFFEEEEEE), width: 1),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select Brand in $catTitle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111827),
                      ),
                    ),
                    Text(
                      '${brands.length} Brands • Tap a brand to view its products',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => provider.selectMatrixBrand('_ALL_'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'All ($totalProductsCount)',
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFEA580C),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 88),
            physics: const BouncingScrollPhysics(),
            itemCount: brands.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.88,
            ),
            itemBuilder: (context, index) {
              final brand = brands[index];
              final String imgUrl =
                  AppAssetImage.buildStorageImageUrl(brand.image);
              return InkWell(
                onTap: () => provider.selectMatrixBrand(brand.key),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: imgUrl.isNotEmpty
                              ? AppNetworkImage(
                                  imageUrl: imgUrl,
                                  fit: BoxFit.contain,
                                  fallbackIcon: Icons.loyalty_outlined,
                                )
                              : Center(
                                  child: CircleAvatar(
                                    radius: 26,
                                    backgroundColor: const Color(0xFFFFF7ED),
                                    child: Text(
                                      brand.name.isNotEmpty
                                          ? brand.name[0].toUpperCase()
                                          : 'B',
                                      style: GoogleFonts.poppins(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFFEA580C),
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        brand.name,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFFED7AA)),
                        ),
                        child: Text(
                          '${brand.productCount} ${brand.productCount == 1 ? 'Product' : 'Products'} →',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFEA580C),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    dynamic prod,
    bool isAdded,
    String itemKey,
  ) {
    final int pId = prod.pid ?? 0;
    final String colorId = prod.colorid?.toString() ?? "0";
    final List<ProductSizeVariant> variants =
        (prod.attributes is List<ProductSizeVariant>)
            ? prod.attributes as List<ProductSizeVariant>
            : const <ProductSizeVariant>[];
    final cartProv = Provider.of<CartScreenProvider>(context);
    ProductSizeVariant? resolvedInCartVariant;
    if (_selectedVariants[itemKey] == null && pId > 0 && variants.isNotEmpty) {
      for (final v in variants) {
        if ((v.attributeId ?? 0) > 0 &&
            cartProv.getProductAttributeCartQty(pId, attributeId: v.attributeId) >
                0) {
          resolvedInCartVariant = v;
          break;
        }
      }
    }
    final ProductSizeVariant? activeVariant = _selectedVariants[itemKey] ??
        resolvedInCartVariant ??
        (variants.isNotEmpty ? variants.first : null);
    final num price = activeVariant?.price ?? prod.price ?? 0;
    final int? effectiveAttrId = activeVariant?.attributeId ?? prod.attributeId;
    final String displaySize =
        (activeVariant?.packSize ?? prod.packSize ?? '').toString().trim();
    final int? displayPcs = activeVariant?.packPcs ?? prod.packPcs;
    final String boxPcsSubtitle = formatBoxPcsSubtitle(displayPcs);

    final String shadeHex = (prod.hexcode ?? '').toString().trim();
    final String shadeImage = (prod.hexcodeImage ?? '').toString().trim();
    final bool hasShadeSwatch = shadeHex.isNotEmpty || shadeImage.isNotEmpty;
    final String cleanTitle = stripParenthesizedColor(
      prod.name?.toString() ?? "",
      prod.color?.toString(),
    );
    final provider = Provider.of<ProductCategoryListScreenProvider>(
      context,
      listen: false,
    );
    final bool companyPurchasable =
        provider.productListBySubCategoryScreenModel?.data?.isPurchasable ??
            provider.productCategoryListScreenModel?.data?.isPurchasable ??
            true;
    final bool isProdPurchasable =
        (prod.isPurchasable ?? true) && companyPurchasable;

    void openAllSizesPopup() {
      _showVariantPickerSheet(
        context,
        prodName: cleanTitle,
        itemKey: itemKey,
        productId: pId,
        brandId: widget.bid.toString(),
        imageUrl: prod.image?.toString(),
        colorId: colorId,
        shadeHex: shadeHex,
        shadeImage: shadeImage,
        shadeName: prod.color?.toString(),
        variants: variants,
        selectedAttributeId: effectiveAttrId,
        isPurchasable: isProdPurchasable,
      );
    }

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DescriptionPageScreen(
              productId: pId,
              colorId: colorId,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.max,
          children: [
            // Fixed-height Thumbnail Image Area so text grows cleanly downward
            SizedBox(
              height: 118,
              width: double.infinity,
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(14)),
                    ),
                    child: ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(14)),
                      child: (prod.image != null &&
                              prod.image.isNotEmpty &&
                              prod.image != "default.png")
                          ? Padding(
                              padding: const EdgeInsets.all(4),
                              child: AppNetworkImage(
                                imageUrl: AppAssetImage.buildStorageImageUrl(
                                    prod.image),
                                fit: BoxFit.contain,
                                width: 160,
                                fallbackIcon: Icons.format_paint_outlined,
                              ),
                            )
                          : const Center(
                              child: Icon(
                                Icons.format_paint_outlined,
                                size: 28,
                                color: Color(0xFF9CA3AF),
                              ),
                            ),
                    ),
                  ),

                  // Larger Square Shade Color Swatch
                  if (hasShadeSwatch)
                    Positioned(
                      top: 7,
                      left: 7,
                      child: Container(
                        width: 26,
                        height: 26,
                        padding: const EdgeInsets.all(1.5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: const Color(0xFF9CA3AF),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.16),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: shadeHex.isNotEmpty
                              ? Container(color: _hexToColor(shadeHex))
                              : AppNetworkImage(
                                  imageUrl: AppAssetImage.buildStorageImageUrl(
                                      shadeImage),
                                  fit: BoxFit.cover,
                                  fallbackIcon: Icons.palette_outlined,
                                ),
                        ),
                      ),
                    ),
                  if (!isProdPurchasable)
                    Positioned(
                      bottom: 6,
                      left: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7).withOpacity(0.95),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFCD34D)),
                        ),
                        child: Text(
                          'CURRENTLY UNAVAILABLE',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Adaptive Product Details Area (long product names shift content cleanly downward)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cleanTitle,
                          softWrap: true,
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.secondaryColor,
                            height: 1.28,
                          ),
                        ),
                        if ((prod.color ?? '').toString().trim().isNotEmpty &&
                            hasShadeSwatch) ...[
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: shadeHex.isNotEmpty
                                      ? _hexToColor(shadeHex)
                                      : const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(3),
                                  border: Border.all(
                                    color: const Color(0xFF9CA3AF),
                                    width: 0.8,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  prod.color.toString().trim(),
                                  softWrap: true,
                                  style: GoogleFonts.poppins(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF4B5563),
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (displaySize.isNotEmpty || variants.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: openAllSizesPopup,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: variants.isNotEmpty
                                    ? AppColors.primaryColor.withOpacity(0.08)
                                    : const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: variants.isNotEmpty
                                      ? AppColors.primaryColor.withOpacity(0.28)
                                      : const Color(0xFFE5E7EB),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      displaySize.isNotEmpty
                                          ? displaySize
                                          : '${variants.length} Sizes',
                                      style: GoogleFonts.poppins(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w600,
                                        color: variants.isNotEmpty
                                            ? AppColors.primaryColor
                                            : const Color(0xFF4B5563),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (variants.isNotEmpty) ...[
                                    const SizedBox(width: 2),
                                    const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 13,
                                      color: AppColors.primaryColor,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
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
                                "₹${price.toStringAsFixed(2)}",
                                style: GoogleFonts.poppins(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.secondaryColor,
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
                        const SizedBox(width: 4),
                        // Quick Add / Stepper Button (Always opens All Sizes popup on ADD)
                        ProductCartStepperButton(
                          productId: pId,
                          brandId: widget.bid.toString(),
                          attributeId: (effectiveAttrId != null && effectiveAttrId > 0)
                              ? effectiveAttrId.toString()
                              : null,
                          isCompact: true,
                          isPurchasable: isProdPurchasable,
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
    );
  }

  void _showVariantPickerSheet(
    BuildContext context, {
    required String prodName,
    required String itemKey,
    required int productId,
    required String brandId,
    String? imageUrl,
    String? colorId,
    String? shadeHex,
    String? shadeImage,
    String? shadeName,
    required List<ProductSizeVariant> variants,
    required int? selectedAttributeId,
    bool isPurchasable = true,
  }) {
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

    ProductSizePickerSheet.show(
      context: context,
      productId: productId,
      brandId: brandId,
      productName: prodName.isNotEmpty ? prodName : 'Select Pack Size',
      imageUrl: imageUrl,
      colorId: colorId,
      shadeHex: shadeHex,
      shadeImage: shadeImage,
      shadeName: shadeName,
      selectedAttributeId: selectedAttributeId,
      options: options,
      isPurchasable: isPurchasable,
      onOptionSelected: (opt) {
        final matched = variants.firstWhere(
          (v) => v.attributeId == opt.attributeId,
          orElse: () => ProductSizeVariant(
            attributeId: opt.attributeId,
            packSize: opt.packSize,
            packPcs: opt.packPcs,
            price: opt.price,
            oldPrice: opt.oldPrice,
          ),
        );
        if (mounted) {
          setState(() {
            _selectedVariants[itemKey] = matched;
          });
        }
      },
    );
  }

  Color _hexToColor(String hex) {
    try {
      hex = hex.replaceFirst('#', '');
      if (hex.length == 6) hex = 'FF$hex';
      return Color(int.parse(hex, radix: 16));
    } catch (_) {
      return Colors.transparent;
    }
  }
}
