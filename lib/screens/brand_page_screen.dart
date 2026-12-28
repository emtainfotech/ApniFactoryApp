import 'package:apni_factory/model/brand_screen_model.dart';
import 'package:apni_factory/model/home_screen_model.dart';
import 'package:apni_factory/provider/brand_screen_provider.dart';
import 'package:apni_factory/provider/cart_screen_provider.dart';
import 'package:apni_factory/res/asset_image.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/widgets/app_network_image.dart';
import 'package:apni_factory/res/widgets/circular_progress_indicator_widget.dart';
import 'package:apni_factory/res/widgets/global_cart_container.dart';
import 'package:apni_factory/res/widgets/storefront_widgets.dart';
import 'package:apni_factory/res/widgets/swiggy_home_widgets.dart';
import 'package:apni_factory/screens/product_category_page_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class BrandPageScreen extends StatefulWidget {
  final int cmpid;
  final int cid;
  final int scid;
  final HomeProduct? highlightProduct;
  final int? highlightProductId;

  const BrandPageScreen({
    super.key,
    required this.cmpid,
    required this.cid,
    this.scid = 0,
    this.highlightProduct,
    this.highlightProductId,
  });

  @override
  State<BrandPageScreen> createState() => _BrandPageScreenState();
}

class _BrandPageScreenState extends State<BrandPageScreen> {
  late BrandScreenProvider _brandProvider;
  int _selectedBrandId = 0; // 0 = All Company Brands

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    await Provider.of<BrandScreenProvider>(context, listen: false)
        .brandScreen(context: context, cmpid: widget.cmpid, cid: widget.cid);
    if (!mounted) return;
    await Provider.of<CartScreenProvider>(context, listen: false)
        .userCart(context: context, isSilent: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _brandProvider = Provider.of<BrandScreenProvider>(context, listen: false);
  }

  @override
  Widget build(BuildContext context) {
    final double height = MediaQuery.of(context).size.height;
    final double width = MediaQuery.of(context).size.width;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _brandProvider.clearSearch();
      },
      child: Consumer<BrandScreenProvider>(
        builder: (context, provider, _) {
          final data = provider.brandScreenModel?.data;
          final String companyName =
              data?.companyname?.trim().isNotEmpty == true
                  ? data!.companyname!.trim()
                  : (data?.company?.name?.trim() ?? '');
          final String bannerImage = AppAssetImage.buildStorageImageUrl(data?.bannerimage).isNotEmpty
              ? data!.bannerimage!.trim()
              : (AppAssetImage.buildStorageImageUrl(data?.company?.logo).isNotEmpty
                  ? data!.company!.logo!.trim()
                  : (data?.company?.photo ?? '').trim());
          final List<Brand> brands = (data?.allBrands != null &&
                  data!.allBrands!.isNotEmpty)
              ? data.allBrands!
              : (data?.brand ?? []);
          final List<BrandCategory> categories = data?.categories ?? [];
          final List<HomeProduct> allProducts = data?.products ?? [];

          Brand? selectedBrand;
          if (_selectedBrandId != 0) {
            for (final b in brands) {
              if ((b.id ?? 0) == _selectedBrandId) {
                selectedBrand = b;
                break;
              }
            }
          }

          final String selectedBrandNameLower =
              (selectedBrand?.name ?? '').trim().toLowerCase();
          bool matchesSelectedBrand(HomeProduct p) {
            if (_selectedBrandId == 0) return true;
            if (p.brandId == _selectedBrandId) return true;
            if (selectedBrandNameLower.isNotEmpty &&
                (p.brandName ?? '').trim().toLowerCase() ==
                    selectedBrandNameLower) {
              return true;
            }
            return false;
          }

          final Set<int> brandCategoryIds = _selectedBrandId == 0
              ? categories.map((c) => c.id ?? 0).toSet()
              : allProducts
                  .where((p) =>
                      matchesSelectedBrand(p) && (p.categoryId ?? 0) > 0)
                  .map((p) => p.categoryId!)
                  .toSet();
          if (selectedBrand != null) {
            if ((selectedBrand.categoryId ?? 0) > 0) {
              brandCategoryIds.add(selectedBrand.categoryId!);
            }
            if (selectedBrand.categoryIds != null) {
              brandCategoryIds.addAll(
                selectedBrand.categoryIds!.where((id) => id > 0),
              );
            }
          }

          final List<BrandCategory> visibleCategories = _selectedBrandId == 0
              ? categories
              : categories.where((c) => brandCategoryIds.contains(c.id)).toList();

          return Scaffold(
            backgroundColor: const Color(0xFFF8F9FA),
            appBar: StorefrontAppBar(
              title: companyName.isNotEmpty ? companyName : 'Company Factory',
              subtitle: 'Select a Brand & Category • Single Factory Order',
              onBack: () {
                _brandProvider.clearSearch();
                Navigator.pop(context);
              },
            ),
            body: provider.loadingBrandScreen
                ? const CircularProgressIndicatorWidget()
                : Stack(
                    children: [
                      RefreshIndicator(
                        color: AppColors.primaryColor,
                        onRefresh: _loadData,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: const EdgeInsets.only(bottom: 120),
                          children: [
                            StorefrontSearchBar(
                              controller: provider.searchController,
                              hintText: 'Search in factories, brands or SKUs...',
                              onChanged: (value) =>
                                  provider.onSearchChanged(value, height, context),
                              onClear: provider.clearSearch,
                            ),
                            if (provider.searchModel != null)
                              StorefrontSearchResults(
                                searchModel: provider.searchModel!,
                                height: height,
                                onResultTap: provider.clearSearch,
                              )
                            else ...[
                              _buildStoreHeroCard(
                                companyName: companyName,
                                bannerImage: bannerImage,
                                company: data?.company,
                                brandCount: brands.length,
                                categoryCount: categories.length,
                                productCount: allProducts.length,
                              ),
                              if (!(data?.isPurchasable ??
                                  data?.company?.isPurchasable ??
                                  true))
                                Container(
                                  margin:
                                      const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFFFCD34D)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.visibility_outlined,
                                        size: 18,
                                        color: Color(0xFF92400E),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Currently Unavailable for Purchase — Products are displayed in Seller Demo / Preview mode only.',
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF92400E),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              _buildBrandsStrip(
                                context,
                                companyName,
                                brands,
                              ),
                              _buildCategoriesCardGrid(
                                context: context,
                                categories: visibleCategories,
                                allProducts: allProducts,
                                selectedBrandName: selectedBrand?.name,
                                fallbackCategoryId:
                                    selectedBrand?.categoryId ?? widget.cid,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (provider.searchModel == null)
                        GlobalCartContainer(width: width, height: height),
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _buildStoreHeroCard({
    required String companyName,
    required String bannerImage,
    required BrandCompanyInfo? company,
    required int brandCount,
    required int categoryCount,
    required int productCount,
  }) {
    final String displayCompany =
        companyName.isNotEmpty ? companyName : 'Verified Manufacturer';
    final String cityLine = [
      if ((company?.city ?? '').trim().isNotEmpty) company!.city!.trim(),
      if ((company?.state ?? '').trim().isNotEmpty) company!.state!.trim(),
    ].join(', ');
    final num mov = company?.minordervalue ?? 0;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      height: 162,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF1F2937), Color(0xFF374151)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bannerImage.isNotEmpty)
              AppNetworkImage(
                imageUrl: AppAssetImage.buildStorageImageUrl(bannerImage),
                fit: BoxFit.cover,
                fallbackIcon: Icons.factory_outlined,
              ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black
                        .withOpacity(bannerImage.isNotEmpty ? 0.82 : 0.35),
                    Colors.black
                        .withOpacity(bannerImage.isNotEmpty ? 0.45 : 0.15),
                  ],
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.verified_rounded,
                                color: Colors.white, size: 12),
                            const SizedBox(width: 4),
                            Text(
                              'FACTORY DIRECT',
                              style: GoogleFonts.poppins(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (mov > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.25)),
                          ),
                          child: Text(
                            'MOV: ₹${mov.toStringAsFixed(0)}',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayCompany,
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (cityLine.isNotEmpty)
                        Text(
                          cityLine,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.88),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 2),
                      Text(
                        '$brandCount Brands • $categoryCount Categories • $productCount Products',
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFFDE68A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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

  Widget _buildBrandsStrip(
    BuildContext context,
    String companyName,
    List<Brand> brands,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildSectionHeading(
              title: companyName.isNotEmpty
                  ? 'Brands by $companyName'
                  : 'Company Brands',
              badge:
                  '${brands.length} ${brands.length == 1 ? 'Brand' : 'Brands'}',
            ),
          ),
          const SizedBox(height: 10),
          if (brands.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'No separate brand filter listed for this company.',
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  color: const Color(0xFF6B7280),
                ),
              ),
            )
          else
            SizedBox(
              height: 108,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: brands.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final bool isAll = _selectedBrandId == 0;
                    return _buildBrandFilterTile(
                      label: 'All Brands',
                      image: null,
                      isAll: true,
                      isSelected: isAll,
                      onTap: () => setState(() => _selectedBrandId = 0),
                    );
                  }
                  final Brand b = brands[index - 1];
                  final int bId = b.id ?? 0;
                  final bool isSelected = _selectedBrandId == bId;
                  return _buildBrandFilterTile(
                    label: b.name ?? 'Brand',
                    image: b.image,
                    isAll: false,
                    isSelected: isSelected,
                    onTap: () => setState(() {
                      _selectedBrandId = isSelected ? 0 : bId;
                    }),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBrandFilterTile({
    required String label,
    required String? image,
    required bool isAll,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final String img = (image ?? '').trim();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 86,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFF7ED) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                isSelected ? const Color(0xFFEA580C) : const Color(0xFFE5E7EB),
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 48,
                height: 48,
                color: const Color(0xFFF9FAFB),
                child: isAll
                    ? const Icon(Icons.layers_rounded,
                        color: Color(0xFFEA580C), size: 24)
                    : AppNetworkImage(
                        imageUrl: AppAssetImage.buildStorageImageUrl(img),
                        width: 48,
                        height: 48,
                        fit: BoxFit.contain,
                        fallbackIcon: Icons.loyalty_outlined,
                      ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected
                    ? const Color(0xFFEA580C)
                    : AppColors.secondaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesCardGrid({
    required BuildContext context,
    required List<BrandCategory> categories,
    required List<HomeProduct> allProducts,
    required String? selectedBrandName,
    required int fallbackCategoryId,
  }) {
    final String sectionTitle =
        (selectedBrandName != null && selectedBrandName.trim().isNotEmpty)
            ? '$selectedBrandName Categories'
            : 'Company Categories';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeading(
            title: sectionTitle,
            badge:
                '${categories.length} ${categories.length == 1 ? 'Category' : 'Categories'}',
          ),
          const SizedBox(height: 12),
          if (categories.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                children: [
                  Icon(Icons.category_outlined,
                      size: 36, color: Colors.grey.shade400),
                  const SizedBox(height: 8),
                  Text(
                    selectedBrandName != null
                        ? 'No categories found for $selectedBrandName.'
                        : 'No categories available for this company yet.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF4B5563),
                    ),
                  ),
                  if (_selectedBrandId > 0 && fallbackCategoryId > 0) ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductCategoryPageScreen(
                              bid: _selectedBrandId,
                              cid: fallbackCategoryId,
                              scid: widget.scid,
                              cmpid: widget.cmpid,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                      label: const Text('Explore Brand Catalogue'),
                    ),
                  ],
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.94,
              ),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final int catId = cat.id ?? 0;
                final String selectedLower =
                    (selectedBrandName ?? '').trim().toLowerCase();
                final matchingProds = allProducts.where((p) {
                  final bool brandMatch = _selectedBrandId == 0 ||
                      p.brandId == _selectedBrandId ||
                      (selectedLower.isNotEmpty &&
                          (p.brandName ?? '').trim().toLowerCase() ==
                              selectedLower);
                  return brandMatch && p.categoryId == catId;
                }).toList();
                final int productCount = matchingProds.length;

                // Strictly scoped to THIS company/brand + THIS category only (1->1, 2->2, 3+->3, 0->admin default)
                final List<String> matchingUrls = matchingProds
                    .map((p) => (p.image ?? '').trim())
                    .where((u) => u.isNotEmpty)
                    .toSet()
                    .take(3)
                    .toList();
                final List<String> cardProductImgs = _selectedBrandId > 0
                    ? matchingUrls
                    : (matchingUrls.isNotEmpty
                        ? matchingUrls
                        : (cat.productImages ?? const <String>[])
                            .take(3)
                            .toList());

                return _buildCategoryCard(
                  context: context,
                  category: cat,
                  productImages: cardProductImgs,
                  productCount: productCount,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProductCategoryPageScreen(
                          bid: _selectedBrandId,
                          cid: catId > 0 ? catId : fallbackCategoryId,
                          scid: widget.scid,
                          cmpid: widget.cmpid,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard({
    required BuildContext context,
    required BrandCategory category,
    required List<String> productImages,
    required int productCount,
    required VoidCallback onTap,
  }) {
    final String img = (category.image ?? '').trim();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) =>
                      CategoryProductCollagePoster(
                    productImages: productImages,
                    fallbackImage: img,
                    width: constraints.maxWidth,
                    height: constraints.maxHeight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                category.name ?? 'Category',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF111827),
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    productCount > 0
                        ? '$productCount ${productCount == 1 ? 'Product' : 'Products'}'
                        : 'View Products',
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF16A34A),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: Color(0xFFEA580C),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeading({
    required String title,
    required String badge,
  }) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: const Color(0xFFEA580C),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.secondaryColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Text(
            badge,
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1D4ED8),
            ),
          ),
        ),
      ],
    );
  }
}
