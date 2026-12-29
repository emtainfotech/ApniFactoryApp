import 'dart:async';
import 'package:apni_factory/api_services/notification_services.dart';
import 'package:apni_factory/provider/cart_screen_provider.dart';
import 'package:apni_factory/provider/homeScreen_provider.dart';
import 'package:apni_factory/provider/wishlist_screen_provider.dart';
import 'package:apni_factory/res/colors.dart';
import 'package:apni_factory/res/textstyle.dart';
import 'package:apni_factory/res/widgets/app_network_image.dart';
import 'package:apni_factory/res/widgets/app_update_dialog.dart';
import 'package:apni_factory/res/widgets/global_cart_container.dart';
import 'package:apni_factory/res/widgets/swiggy_home_widgets.dart';
import 'package:apni_factory/res/widgets/product_cart_stepper_button.dart';
import 'package:apni_factory/res/widgets/product_size_picker_sheet.dart';
import 'package:apni_factory/res/widgets/personal_add_address_widget.dart';
import 'package:apni_factory/screens/category_screen.dart';
import 'package:apni_factory/screens/company_page_screen.dart';
import 'package:apni_factory/screens/description_page_screen.dart';
import 'package:apni_factory/screens/notification_screen.dart';
import 'package:apni_factory/screens/brand_page_screen.dart';
import 'package:apni_factory/screens/product_category_page_screen.dart';
import 'package:apni_factory/model/home_screen_model.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:apni_factory/utils/web_view_bridge.dart';
import '../res/asset_image.dart';
import '../utils.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  NotificationServices notificationServices = NotificationServices();
  late HomeScreenProvider _homeProvider;
  final ScrollController _scrollController = ScrollController();

  final CarouselSliderController _heroCarouselController = CarouselSliderController();
  final CarouselSliderController _adSlider1Controller = CarouselSliderController();
  Timer? _heroBannerTimer;
  Timer? _adSliderTimer;

  int _heroSliderIndex = 0;
  int _adSlider1Index = 0;

  final Set<int> _addedProductIds = {};
  final Map<String, HomeProductSizeVariant> _selectedHomeVariants = {};
  int _selectedTier1Tab = 0;
  final ValueNotifier<bool> _showGoToTopNotifier = ValueNotifier<bool>(false);
  bool _isSwiggyCardView = true;
  bool _freeCashClaimed = false;

  int _hintIndex = 0;
  Timer? _hintTimer;
  final List<String> _searchHints = [
    "Search 'Wall Primer'...",
    "Search 'PU Clear Coat'...",
    "Search 'Luxury Silk Emulsion'...",
    "Search 'Synthetic Enamel'...",
    "Search 'Floor Epoxy Coating'...",
    "Search 'Distemper & Base'...",
  ];

  @override
  void initState() {
    super.initState();

    _hintTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted) {
        setState(() {
          _hintIndex = (_hintIndex + 1) % _searchHints.length;
        });
      }
    });

    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      final homeProv = Provider.of<HomeScreenProvider>(context, listen: false);
      final cartProv = Provider.of<CartScreenProvider>(context, listen: false);

      homeProv.homeScreen(context: context).then((_) {
        if (mounted) {
          AppUpdateChecker.checkAndPrompt(
            context,
            homeConfig: homeProv.homeScreenModel?.data?.appUpdate,
          );
        }
      });
      homeProv.getAddressList(context: context);
      cartProv.userCart(context: context);
      homeProv.stateDropDown(context: context);
      homeProv.adminAppPages(context: context);
      NotificationServices().init(context).catchError((_) {});
    });
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      final currentScroll = _scrollController.position.pixels;

      if (currentScroll < 250 && _showGoToTopNotifier.value) {
        _showGoToTopNotifier.value = false;
      }

      final maxScroll = _scrollController.position.maxScrollExtent;
      if (maxScroll - currentScroll <= 350) {
        if (!_homeProvider.loadingMoreProducts && _homeProvider.hasMoreProducts) {
          _homeProvider.loadMoreProducts(context);
        }
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _homeProvider = Provider.of<HomeScreenProvider>(context, listen: false);
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _showGoToTopNotifier.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double height = MediaQuery.of(context).size.height;
    final double width = MediaQuery.of(context).size.width;

    return Consumer<HomeScreenProvider>(
      builder: (context, provider, child) {
        return WillPopScope(
          onWillPop: () async {
            provider.clearSearch();
            return true;
          },
          child: Scaffold(
            key: provider.key,
            backgroundColor: const Color(0xffF8F9FA),
            drawer: Utils.drawer(
              height: height,
              width: width,
              context: context,
              provider: provider,
            ),
            body: provider.loadingHomeScreen && provider.homeScreenModel == null
                ? _buildHomeLoadingSkeleton(width)
                : Stack(
                    children: [
                      NotificationListener<UserScrollNotification>(
                        onNotification: (notification) {
                          if (_scrollController.hasClients) {
                            final currentScroll = _scrollController.position.pixels;
                            if (notification.direction == ScrollDirection.forward &&
                                currentScroll > 350) {
                              if (!_showGoToTopNotifier.value) {
                                _showGoToTopNotifier.value = true;
                              }
                            } else if (notification.direction == ScrollDirection.reverse) {
                              if (_showGoToTopNotifier.value) {
                                _showGoToTopNotifier.value = false;
                              }
                            }
                          }
                          return false;
                        },
                        child: ColoredBox(
                          color: AppColors.whiteColor,
                          child: SafeArea(
                            bottom: false,
                            child: RefreshIndicator(
                              color: AppColors.primaryColor,
                              onRefresh: () async {
                                await provider.refreshHomeScreen(context);
                                if (context.mounted) {
                                  await Provider.of<CartScreenProvider>(context, listen: false)
                                      .userCart(context: context, isSilent: true);
                                  await AppUpdateChecker.checkAndPrompt(
                                    context,
                                    homeConfig: provider.homeScreenModel?.data?.appUpdate,
                                  );
                                }
                              },
                              child: Container(
                                color: const Color(0xffF8F9FA),
                                child: CustomScrollView(
                            controller: _scrollController,
                            cacheExtent: 700,
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            slivers: [
                              if (provider.searchModel != null)
                                SliverToBoxAdapter(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildTopHeader(context, provider, height, width),
                                      _buildModernSearchBar(context, provider, height, width),
                                      _buildSearchResults(context, provider, height, width),
                                      const SizedBox(height: 160),
                                    ],
                                  ),
                                )
                              else ...[
                                // 1. Top Scrollable Content (Header, Search Bar, Hero Banner)
                                SliverToBoxAdapter(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildTopHeader(context, provider, height, width),
                                      _buildModernSearchBar(context, provider, height, width),
                                      _buildHeroBannerSlider(context, provider, height, width),
                                      const SizedBox(height: 4),
                                      // "What's on your mind?" Section Title
                                      Container(
                                        padding: const EdgeInsets.only(left: 14, right: 14, top: 6, bottom: 2),
                                        color: AppColors.whiteColor,
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  height: 14,
                                                  width: 3.5,
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFFEA580C),
                                                    borderRadius: BorderRadius.circular(2),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  "What's on your mind?",
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                    color: const Color(0xFF1F2937),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFFEDD5),
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(color: const Color(0xFFFED7AA)),
                                              ),
                                              child: Text(
                                                "Direct Factory Rates",
                                                style: GoogleFonts.poppins(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: const Color(0xFFC2410C),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // 2. 120 FPS Native Sliver Pinned Sticky Category Header (Swiggy Style)
                                SliverAppBar(
                                  pinned: true,
                                  floating: false,
                                  primary: false,
                                  automaticallyImplyLeading: false,
                                  backgroundColor: Colors.white,
                                  surfaceTintColor: Colors.transparent,
                                  elevation: 1.5,
                                  shadowColor: Colors.black.withOpacity(0.08),
                                  toolbarHeight: 0,
                                  bottom: PreferredSize(
                                    preferredSize: const Size.fromHeight(90),
                                    child: _buildStickyBarContent(
                                      categories: provider.homeScreenModel?.data?.maincategory ?? [],
                                      selectedId: provider.selectedMainCategoryId,
                                      selectedTier1Tab: _selectedTier1Tab,
                                      onSelectTier1Tab: (idx) {
                                        setState(() => _selectedTier1Tab = idx);
                                        provider.selectCategory(0, context: context);
                                      },
                                      onSelectCategory: (catId) {
                                        provider.selectCategory(catId, context: context);
                                      },
                                    ),
                                  ),
                                ),

                                // 3. Content Below Sticky Section (Lazy Sliver Architecture)
                                SliverToBoxAdapter(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildCategoryFilteredSection(context, provider, height, width),
                                      _buildBelowTopProductsAdSlider(context, provider, width),
                                    ],
                                  ),
                                ),
                                if (provider.selectedMainCategoryId == 0 &&
                                    provider.categoryCarousels.isNotEmpty)
                                  SliverList.builder(
                                    itemCount: provider.categoryCarousels.length,
                                    itemBuilder: (context, index) {
                                      return _buildCategoryCarousel(
                                        context: context,
                                        carousel: provider.categoryCarousels[index],
                                        height: height,
                                        width: width,
                                        shelfIndex: index,
                                      );
                                    },
                                  ),
                                if (provider.moreProducts.isNotEmpty ||
                                    provider.loadingMoreProducts) ...[
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                height: 14,
                                                width: 3.5,
                                                decoration: BoxDecoration(
                                                  color: AppColors.primaryColor,
                                                  borderRadius: BorderRadius.circular(2),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                "Explore All Products",
                                                style: GoogleFonts.poppins(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.secondaryColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            "${provider.moreProducts.length} Products",
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.lightText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SliverPadding(
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    sliver: SliverGrid.builder(
                                      itemCount: provider.moreProducts.length,
                                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        childAspectRatio: 0.51,
                                        crossAxisSpacing: 10,
                                        mainAxisSpacing: 10,
                                      ),
                                      itemBuilder: (context, index) {
                                        return _buildBlinkitProductCard(
                                          context,
                                          provider.moreProducts[index],
                                          isGrid: true,
                                        );
                                      },
                                    ),
                                  ),
                                  SliverToBoxAdapter(
                                    child: _buildLazyFeedFooter(provider),
                                  ),
                                ],
                                const SliverToBoxAdapter(
                                  child: SizedBox(height: 160),
                                ),
                              ],
                            ],
                          ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: _showGoToTopNotifier,
                        builder: (context, show, child) {
                          return show ? _buildGoToTopButton() : const SizedBox.shrink();
                        },
                      ),
                      if (provider.searchModel == null)
                        GlobalCartContainer(width: width, height: height),
                    ],
                  ),
          ),
        );
      },
    );
  }

  // 1. Top Location & Notification Header
  Widget _buildTopHeader(
      BuildContext context, HomeScreenProvider provider, double height, double width) {
    return Container(
      padding: const EdgeInsets.only(
        top: 6,
        left: 14,
        right: 14,
        bottom: 6,
      ),
      color: AppColors.whiteColor,
      child: Row(
        children: [
          InkWell(
            onTap: () => provider.key.currentState!.openDrawer(),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xffF1F3F5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.menu_rounded,
                color: AppColors.secondaryColor,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: () => _openAddressSelector(context, provider, height, width),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: AppColors.primaryColor,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "Delivering to Factory/Site",
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryColor,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.primaryColor,
                        size: 18,
                      ),
                    ],
                  ),
                  Text(
                    provider.selectedAddressText ?? "Tap to select delivery location",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.secondaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => NotificationScreen()),
              );
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xffF1F3F5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.secondaryColor,
                    size: 22,
                  ),
                  if ((provider.homeScreenModel?.data?.notification ?? 0) > 0)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryColor,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                        child: Text(
                          "${provider.homeScreenModel?.data?.notification}",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: AppColors.whiteColor,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 2. Swiggy-Style White Outlined Search Bar + Right View Toggle Pill
  Widget _buildModernSearchBar(
      BuildContext context, HomeScreenProvider provider, double height, double width) {
    return Container(
      color: AppColors.whiteColor,
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFD1D5DB), width: 1.1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 11),
                    child: Icon(
                      Icons.search_rounded,
                      color: Color(0xFF4B5563),
                      size: 21,
                    ),
                  ),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        if (provider.searchController.text.isEmpty)
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (child, animation) => FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.3),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            ),
                            child: Text(
                              _searchHints[_hintIndex],
                              key: ValueKey<String>(_searchHints[_hintIndex]),
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: AppColors.lightText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        TextField(
                          controller: provider.searchController,
                          onChanged: (val) => provider.onSearchChanged(val, height, context),
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.secondaryColor,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (provider.searchController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.lightText),
                      onPressed: () {
                        provider.searchController.clear();
                        provider.clearSearch();
                      },
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => setState(() => _isSwiggyCardView = !_isSwiggyCardView),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isSwiggyCardView
                      ? const Color(0xFFEA580C)
                      : const Color(0xFFD1D5DB),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isSwiggyCardView ? 'FEED' : 'GRID',
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF374151),
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Icon(
                    _isSwiggyCardView
                        ? Icons.view_agenda_rounded
                        : Icons.grid_view_rounded,
                    size: 16,
                    color: const Color(0xFFEA580C),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 2b. Promo Banner ("Use Your Free Cash: ₹30" - Swiggy Style from media_1793681481175_5ffac60c.jpg)
  Widget _buildSearchBarPromoPopup(BuildContext context, HomeScreenProvider provider, double width) {
    if (provider.searchModel != null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Scalloped / Crimson Free Cash Banner
          InkWell(
            onTap: () {
              HapticFeedback.mediumImpact();
              setState(() {
                _freeCashClaimed = true;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: const Color(0xFF881337),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  content: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: Color(0xFFFFD700)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "₹30 Free Cash reward active on your account!",
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  duration: const Duration(seconds: 3),
                ),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF881337),
                    Color(0xFFBE123C),
                    Color(0xFF9F1239),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF881337).withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Left: Text Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _freeCashClaimed ? "REWARD ACTIVE" : "LIMITED OFFER",
                                style: GoogleFonts.poppins(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFFFE4E6),
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Use Your Free Cash: ₹30",
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Valid till 9th Nov on orders above ₹149",
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: const Color(0xFFFFE4E6),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Right: 3D Gold Coin with ₹ symbol
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        center: Alignment(-0.25, -0.25),
                        radius: 0.85,
                        colors: [
                          Color(0xFFFFF7C2),
                          Color(0xFFFFD700),
                          Color(0xFFE5A910),
                          Color(0xFFB47806),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.25),
                          blurRadius: 8,
                          offset: const Offset(2, 4),
                        ),
                        BoxShadow(
                          color: const Color(0xFFFFE082).withOpacity(0.6),
                          blurRadius: 6,
                          offset: const Offset(-2, -2),
                        ),
                      ],
                      border: Border.all(
                        color: const Color(0xFFFFECB3),
                        width: 2.5,
                      ),
                    ),
                    child: Center(
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFC48603),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            "₹",
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF6A3805),
                              shadows: [
                                const Shadow(
                                  color: Color(0xFFFFF8E1),
                                  offset: Offset(0.8, 0.8),
                                  blurRadius: 1,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 3. Blinkit / Swiggy Hero Banner Slider
  void _handleBannerTap(
      BuildContext context, HomeScreenProvider provider, HomeBanner banner) {
    final String rawLink = (banner.ctaLink ?? '').trim();
    String type = (banner.targetType ?? '').trim().toLowerCase();
    int targetId = banner.targetId ?? 0;

    if (rawLink.isNotEmpty) {
      final Uri? uri = Uri.tryParse(rawLink);
      if (uri != null &&
          (uri.scheme == 'http' || uri.scheme == 'https')) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _BannerExternalLinkScreen(
              url: rawLink,
              title: (banner.title ?? '').trim().isNotEmpty
                  ? banner.title!.trim()
                  : 'Featured Offer',
            ),
          ),
        );
        return;
      }
      if (uri != null && uri.scheme == 'apnifactory') {
        type = uri.host.toLowerCase();
        if (uri.pathSegments.isNotEmpty) {
          targetId = int.tryParse(uri.pathSegments.first) ?? targetId;
        }
      }
    }

    if (targetId <= 0 && (banner.companyId ?? 0) > 0) {
      type = 'company';
      targetId = banner.companyId!;
    }

    if (targetId <= 0) return;

    switch (type) {
      case 'company':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BrandPageScreen(cmpid: targetId, cid: 0),
          ),
        );
        break;
      case 'main_category':
      case 'main-category':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CategoryScreen(mid: targetId),
          ),
        );
        break;
      case 'category':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CompanyPageScreen(cid: targetId),
          ),
        );
        break;
      case 'brand':
        final matchingBrand = provider.brands
            .cast<HomeBrand?>()
            .firstWhere((b) => b?.id == targetId, orElse: () => null);
        final int cmpId = matchingBrand?.companyId ?? (banner.companyId ?? 0);
        if (cmpId > 0) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BrandPageScreen(
                cmpid: cmpId,
                cid: matchingBrand?.categoryId ?? 0,
              ),
            ),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProductCategoryPageScreen(bid: targetId, cid: 0),
            ),
          );
        }
        break;
      case 'product':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DescriptionPageScreen(
              productId: targetId,
              colorId: '0',
            ),
          ),
        );
        break;
      default:
        break;
    }
  }

  Widget _buildHeroBannerSlider(
      BuildContext context, HomeScreenProvider provider, double height, double width) {
    final banners = provider.topBanners;
    if (banners.isEmpty) return const SizedBox.shrink();

    // 1200 x 500 px proportional banner height
    final double cardWidth = (width - 24) * 0.94;
    final double heroHeight = (cardWidth * (500 / 1200)).clamp(145.0, 215.0);

    return Column(
      children: [
        const SizedBox(height: 10),
        CarouselSlider(
          carouselController: _heroCarouselController,
          items: banners.map((banner) {
            final bool clickable = banner.isClickable;
            return ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: const Color(0xFFF3F4F6),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.blackColor.withOpacity(0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: AppNetworkImage(
                      imageUrl: banner.image,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      fallbackIcon: Icons.image_outlined,
                    ),
                  ),
                  if (clickable)
                    Positioned.fill(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _handleBannerTap(context, provider, banner),
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
          options: CarouselOptions(
            height: heroHeight,
            viewportFraction: 0.92,
            enlargeCenterPage: true,
            enlargeFactor: 0.14,
            autoPlay: banners.length > 1,
            autoPlayInterval: const Duration(seconds: 4),
            autoPlayAnimationDuration: const Duration(milliseconds: 650),
            autoPlayCurve: Curves.easeInOut,
            onPageChanged: (index, reason) {
              setState(() {
                _heroSliderIndex = index;
              });
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: banners.asMap().entries.map((entry) {
            final bool isActive = _heroSliderIndex == entry.key;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              width: isActive ? 22 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: isActive ? AppColors.primaryColor : const Color(0xffD1D5DB),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBelowTopProductsAdSlider(
      BuildContext context, HomeScreenProvider provider, double width) {
    final banners = provider.midBanners;
    if (banners.isEmpty) return const SizedBox.shrink();

    // 1200 x 360 px proportional advertisement banner height
    final double cardWidth = (width - 20) * 0.94;
    final double adHeight = (cardWidth * (360 / 1200)).clamp(112.0, 165.0);

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 6, 10, 10),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF5F5), Color(0xFFFFEDD5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: AppColors.primaryColor.withOpacity(0.24), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.campaign_rounded,
                        color: AppColors.primaryColor,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Featured Factory Offers",
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondaryColor,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "SPONSORED",
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          CarouselSlider(
            carouselController: _adSlider1Controller,
            items: banners.map((banner) {
              final bool clickable = banner.isClickable;
              return ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Colors.white,
                      ),
                      child: AppNetworkImage(
                        imageUrl: banner.image,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        fallbackIcon: Icons.broken_image_outlined,
                      ),
                    ),
                    if (clickable)
                      Positioned.fill(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () =>
                                _handleBannerTap(context, provider, banner),
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }).toList(),
            options: CarouselOptions(
              height: adHeight,
              viewportFraction: 0.92,
              enlargeCenterPage: true,
              enlargeFactor: 0.12,
              autoPlay: banners.length > 1,
              autoPlayInterval: const Duration(seconds: 4),
              autoPlayAnimationDuration: const Duration(milliseconds: 650),
              autoPlayCurve: Curves.easeInOut,
              onPageChanged: (index, reason) {
                setState(() => _adSlider1Index = index);
              },
            ),
          ),
          if (banners.length > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: banners.asMap().entries.map((entry) {
                final bool isActive = _adSlider1Index == entry.key;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: isActive ? 18 : 5,
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: isActive
                        ? AppColors.primaryColor
                        : AppColors.primaryColor.withOpacity(0.28),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // Shelf warm themes:
  // Each shelf gets a distinctive warm gradient background, warm border, and accent badge color
  static const List<Map<String, dynamic>> _warmShelfThemes = [
    // Shelf 0: Wall Primers & Undercoats -> Warm Saffron / Amber Cream
    {
      'gradient': LinearGradient(
        colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      'borderColor': Color(0xFFFDE68A),
      'accentColor': Color(0xFFD97706),
      'badgeBg': Color(0xFFFEF3C7),
      'badgeText': Color(0xFFB45309),
    },
    // Shelf 1: Industrial & PU Protective Finishes -> Warm Coral / Terracotta Rose
    {
      'gradient': LinearGradient(
        colors: [Color(0xFFFFF1F2), Color(0xFFFFE4E6)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      'borderColor': Color(0xFFFECDD3),
      'accentColor': Color(0xFFE11D48),
      'badgeBg': Color(0xFFFFE4E6),
      'badgeText': Color(0xFFBE123C),
    },
    // Shelf 2: High Gloss & Silk Emulsions -> Warm Peach / Apricot Silk
    {
      'gradient': LinearGradient(
        colors: [Color(0xFFFFF7ED), Color(0xFFFFEDD5)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      'borderColor': Color(0xFFFED7AA),
      'accentColor': Color(0xFFEA580C),
      'badgeBg': Color(0xFFFFEDD5),
      'badgeText': Color(0xFFC2410C),
    },
    // Shelf 3: Enamel & Automotive Coatings -> Warm Sunset Caramel
    {
      'gradient': LinearGradient(
        colors: [Color(0xFFFEFCE8), Color(0xFFFEF08A)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      'borderColor': Color(0xFFFDE047),
      'accentColor': Color(0xFFCA8A04),
      'badgeBg': Color(0xFFFEF08A),
      'badgeText': Color(0xFF854D0E),
    },
    // Shelf 4: Formulation Bases & Distemper -> Warm Almond / Honey Glow
    {
      'gradient': LinearGradient(
        colors: [Color(0xFFFAF5FF), Color(0xFFF3E8FF)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      'borderColor': Color(0xFFE9D5FF),
      'accentColor': Color(0xFF9333EA),
      'badgeBg': Color(0xFFF3E8FF),
      'badgeText': Color(0xFF7E22CE),
    },
  ];

  // 5. Categorized Product Carousel (Blinkit style horizontal shelf with distinct warm theme)
  Widget _buildCategoryCarousel({
    required BuildContext context,
    required CategoryCarousel carousel,
    required double height,
    required double width,
    int shelfIndex = 0,
  }) {
    final products = carousel.products ?? [];
    if (products.isEmpty) return const SizedBox.shrink();

    final theme = _warmShelfThemes[shelfIndex % _warmShelfThemes.length];
    final Gradient bgGradient = theme['gradient'];
    final Color borderColor = theme['borderColor'];
    final Color accentColor = theme['accentColor'];
    final Color badgeBg = theme['badgeBg'];
    final Color badgeText = theme['badgeText'];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        gradient: bgGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            height: 15,
                            width: 3.5,
                            decoration: BoxDecoration(
                              color: accentColor,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              carousel.title ?? "Featured Category",
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.secondaryColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (carousel.subtitle != null && carousel.subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Padding(
                          padding: const EdgeInsets.only(left: 11),
                          child: Text(
                            carousel.subtitle!,
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: accentColor.withOpacity(0.9),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (carousel.badge != null && carousel.badge!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: borderColor,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      carousel.badge!,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: badgeText,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 262,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: products.length,
              itemBuilder: (context, index) {
                return _buildBlinkitProductCard(context, products[index], isGrid: false);
              },
            ),
          ),
        ],
      ),
    );
  }

  // 6. Modern Blinkit / Swiggy Product Card
  Widget _buildBlinkitProductCard(BuildContext context, HomeProduct product,
      {bool isGrid = false}) {
    final String itemKey = '${product.id ?? 0}_${product.colorId ?? "0"}';
    final cartProv = Provider.of<CartScreenProvider>(context);
    final List<HomeProductSizeVariant> variants = product.attributes;
    final HomeProductSizeVariant? activeVariant =
        resolveActiveHomeVariant(product, cartProv, _selectedHomeVariants[itemKey]);

    final num? oldPrice = activeVariant?.oldPrice ?? product.oldprice;
    final num? currentPrice = activeVariant?.price ?? product.price;
    final int? effectiveAttributeId =
        activeVariant?.attributeId ?? product.attributeId;
    final String displayPackSize =
        (activeVariant?.packSize ?? product.packSize ?? '').trim();
    final int? displayPackPcs = activeVariant?.packPcs ?? product.packPcs;
    final String boxPcsSubtitle = formatBoxPcsSubtitle(displayPackPcs);
    final String shadeHex = (product.colorHex ?? '').trim();
    final String shadeImg = (product.hexcodeImage ?? '').trim();
    final bool hasShadeSwatch =
        shadeHex.startsWith('#') || shadeImg.isNotEmpty;

    final bool hasDiscount =
        (oldPrice != null && currentPrice != null && oldPrice > currentPrice);
    final int discountPercent = hasDiscount
        ? (((oldPrice - currentPrice) / oldPrice) * 100).round()
        : 0;

    return Container(
      width: isGrid ? null : 155,
      margin: isGrid ? EdgeInsets.zero : const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xffEFEFEF)),
        boxShadow: [
          BoxShadow(
            color: AppColors.blackColor.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Image Area (Clickable to open Description)
          Expanded(
            flex: 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: InkWell(
                    onTap: () => openProductDetailsFromHome(context, product),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: SizedBox.expand(
                            child: AppNetworkImage(
                              imageUrl: product.image,
                              width: isGrid ? 240 : 180,
                              height: 200,
                              fit: BoxFit.contain,
                              fallbackIcon: Icons.format_paint_outlined,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: Consumer<CartScreenProvider>(
                    builder: (context, cProv, _) {
                      if (!product.isPurchasable) {
                        return IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD97706),
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.18),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.block_rounded, color: Colors.white, size: 10),
                                const SizedBox(width: 3),
                                Text(
                                  "UNAVAILABLE",
                                  style: GoogleFonts.poppins(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      final int cQty = cProv.getProductCartQty(product.id ?? 0);
                      if (cQty > 0) {
                        return IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: const Color(0xff15803D),
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.18),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 10),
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
                          ),
                        );
                      }
                      if (hasDiscount && discountPercent > 0) {
                        return IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xff16A34A),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              "$discountPercent% OFF",
                              style: GoogleFonts.poppins(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.whiteColor,
                              ),
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
                // Bigger Square Shade Swatch on bottom-left of image when available
                if (hasShadeSwatch)
                  Positioned(
                    bottom: 6,
                    left: 6,
                    child: Container(
                      width: 24,
                      height: 24,
                      padding: const EdgeInsets.all(1.5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: const Color(0xFF9CA3AF),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.16),
                            blurRadius: 3,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3.5),
                        child: shadeHex.startsWith('#')
                            ? Container(color: _parseHexColor(shadeHex))
                            : AppNetworkImage(
                                imageUrl: shadeImg,
                                width: 22,
                                height: 22,
                                fit: BoxFit.cover,
                                fallbackIcon: Icons.palette_outlined,
                              ),
                      ),
                    ),
                  ),
                // Interactive Wishlist Heart Button (Completely decoupled from image click)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Consumer<WishlistProvider>(
                    builder: (context, wishProv, _) {
                      final bool isWishlisted = wishProv.isWishlisted(product.id);
                      return Material(
                        color: Colors.white.withOpacity(0.92),
                        shape: const CircleBorder(),
                        elevation: 1.5,
                        shadowColor: Colors.black26,
                        child: InkWell(
                          onTap: () async {
                            HapticFeedback.lightImpact();
                            final pId = product.id ?? 0;
                            if (pId > 0) {
                              final nowWishlisted = await wishProv.toggleWishlist(
                                context: context,
                                productId: pId,
                                color: product.colorId ?? "0",
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).clearSnackBars();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    duration: const Duration(milliseconds: 1100),
                                    margin: const EdgeInsets.only(bottom: 70, left: 16, right: 16),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    backgroundColor: nowWishlisted ? const Color(0xFFE11D48) : const Color(0xFF1E293B),
                                    content: Row(
                                      children: [
                                        Icon(
                                          nowWishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          nowWishlisted ? "Saved to Wishlist ❤️" : "Removed from Wishlist",
                                          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          customBorder: const CircleBorder(),
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: Icon(
                              isWishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              size: 15,
                              color: isWishlisted ? const Color(0xFFE11D48) : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // Product Details Area
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Title Area (Opens the Product Details Matrix)
                  InkWell(
                    onTap: () => openProductDetailsFromHome(context, product),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          (product.companyName ?? '').trim().isNotEmpty
                              ? product.companyName!.trim()
                              : 'Factory Direct',
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF111827),
                            height: 1.15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 1),
                        Text(
                          formatCompanyLocation(product.companyCity, product.companyState),
                          style: GoogleFonts.poppins(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF6B7280),
                            height: 1.1,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 1.5),
                        Text(
                          product.name ?? product.brandName ?? "Factory Product",
                          softWrap: true,
                          style: GoogleFonts.poppins(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF4B5563),
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (displayPackSize.isNotEmpty || variants.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          GestureDetector(
                            onTap: () => showHomeProductSizePicker(
                              context,
                              product: product,
                              selectedAttributeId: effectiveAttributeId,
                              onVariantSelected: (v) {
                                if (mounted) {
                                  setState(() {
                                    _selectedHomeVariants[itemKey] = v;
                                  });
                                }
                              },
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: variants.isNotEmpty
                                    ? AppColors.primaryColor.withOpacity(0.08)
                                    : const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(4),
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
                                      displayPackSize.isNotEmpty
                                          ? displayPackSize
                                          : '${variants.length} Sizes',
                                      style: GoogleFonts.poppins(
                                        fontSize: 8.5,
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
                                      size: 12,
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
                  ),
                  // Price and ADD Button Row (Completely decoupled from Description navigation)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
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
                                  fontSize: 8.5,
                                  decoration: TextDecoration.lineThrough,
                                  color: AppColors.lightText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            Text(
                              "₹${currentPrice?.toStringAsFixed(2) ?? "0.00"}",
                              style: GoogleFonts.poppins(
                                fontSize: 12,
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
                      _buildQuickAddButton(
                        context,
                        product,
                        itemKey: itemKey,
                        overrideAttributeId: effectiveAttributeId,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Quick Animated Add To Cart Button (opens Home All-Sizes Popup when tapping ADD)
  Widget _buildQuickAddButton(
    BuildContext context,
    HomeProduct product, {
    required String itemKey,
    int? overrideAttributeId,
  }) {
    final int? effectiveAttrId = overrideAttributeId ?? product.attributeId;
    return ProductCartStepperButton(
      productId: product.id ?? 0,
      brandId: product.brandId?.toString() ?? "1",
      attributeId: effectiveAttrId?.toString(),
      isCompact: true,
      isPurchasable: product.isPurchasable,
      onAddTap: () => showHomeProductSizePicker(
        context,
        product: product,
        selectedAttributeId: effectiveAttrId,
        onVariantSelected: (v) {
          if (mounted) {
            setState(() {
              _selectedHomeVariants[itemKey] = v;
            });
          }
        },
      ),
    );
  }

  Color _parseHexColor(String hex) {
    try {
      String clean = hex.replaceFirst('#', '').trim();
      if (clean.length == 6) clean = 'FF$clean';
      return Color(int.parse(clean, radix: 16));
    } catch (_) {
      return Colors.transparent;
    }
  }

  // 6b. Swiggy-Style Horizontal Feed Card (tapping opens Product Details Matrix)
  Widget _buildSwiggyProductCard(BuildContext context, HomeProduct product) {
    final String itemKey = '${product.id ?? 0}_${product.colorId ?? "0"}';
    return SwiggyHorizontalFeedCard(
      product: product,
      selectedVariant: _selectedHomeVariants[itemKey],
      onVariantSelected: (v) {
        if (mounted) {
          setState(() {
            _selectedHomeVariants[itemKey] = v;
          });
        }
      },
      onTap: () => openProductDetailsFromHome(context, product),
      onVisitFactory: () => openCompanyStoreFromProduct(context, product),
    );
  }

  // Swiggy-Style Floating "Back to Top" Pill Button
  Widget _buildGoToTopButton() {
    return Positioned(
      bottom: 96,
      left: 0,
      right: 0,
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              _scrollController.animateTo(
                0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
              );
              _showGoToTopNotifier.value = false;
            },
            borderRadius: BorderRadius.circular(24),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEA580C), // Swiggy Orange
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_upward_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "Back to top",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1F2937),
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Dynamic Swiggy-Style Category Section with Subcategories & Brand Sliders in between
  Widget _buildCategoryFilteredSection(
      BuildContext context, HomeScreenProvider provider, double height, double width) {
    final selectedId = provider.selectedMainCategoryId;
    final allProducts = [...provider.randomProducts, ...provider.moreProducts];
    final allSubcategories = provider.subcategories;
    final allBrands = provider.brands;
    final allCompanies = provider.companies;

    // Collect subcategory IDs belonging to this main category
    final subcatIdsForSelectedMain = allSubcategories
        .where((s) => s.maincategoryId == selectedId)
        .map((s) => s.id)
        .toSet();

    final List<HomeProduct> baseCatalog =
        (selectedId == 0 && provider.randomProducts.isNotEmpty)
            ? provider.randomProducts
            : allProducts;

    // Filter products matching this category
    List<HomeProduct> baseProducts = (selectedId == 0)
        ? baseCatalog
        : baseCatalog.where((p) {
            if (p.categoryId == null) return false;
            return subcatIdsForSelectedMain.contains(p.categoryId) || p.categoryId == selectedId;
          }).toList();
    if (baseProducts.isEmpty && selectedId != 0) {
      baseProducts = baseCatalog;
    }

    // Dynamic filtering based on active Tier 1 Tab (ALL, UNDER ₹999, FACTORY DIRECT, BULK PACKS, FAST DISPATCH)
    List<HomeProduct> tierFiltered = baseProducts;
    if (_selectedTier1Tab == 1) {
      // UNDER ₹999
      tierFiltered = baseProducts.where((p) {
        final price = p.price?.toDouble() ?? 0.0;
        return price > 0 && price <= 999;
      }).toList();
      if (tierFiltered.isEmpty) {
        tierFiltered = baseProducts.where((p) => (p.price?.toDouble() ?? 0.0) <= 1500).toList();
      }
    } else if (_selectedTier1Tab == 3) {
      // BULK PACKS
      tierFiltered = baseProducts.where((p) {
        final pack = (p.packSize ?? '').toLowerCase();
        return pack.contains('ltr') || pack.contains('kg') || (p.oldprice ?? 0) > (p.price ?? 0);
      }).toList();
    }

    final productsToShow = tierFiltered.isNotEmpty ? tierFiltered : baseProducts.take(12).toList();

    // Filter related subcategories for this category and sort by collage item count (3 -> 2 -> 1 -> 0)
    // while preserving backend purchase/order ranking within each tier.
    final matchingSubcategories = allSubcategories
        .where((s) => s.maincategoryId == selectedId)
        .toList();
    final List<HomeSubcategory> rawSubcategories =
        (matchingSubcategories.isNotEmpty && selectedId != 0)
            ? matchingSubcategories
            : allSubcategories;

    int collageTier(HomeSubcategory s) {
      final int cnt = (s.productImages ?? const <String>[])
          .map((e) => e.trim().toLowerCase())
          .where((e) =>
              e.isNotEmpty &&
              e != 'default.png' &&
              e != 'default.jpg' &&
              !e.endsWith('/default.png') &&
              !e.endsWith('/default.jpg'))
          .toSet()
          .length;
      return cnt >= 3 ? 3 : cnt;
    }

    final List<HomeSubcategory> subcategoriesToShow = <HomeSubcategory>[
      ...rawSubcategories.where((s) => collageTier(s) >= 3),
      ...rawSubcategories.where((s) => collageTier(s) == 2),
      ...rawSubcategories.where((s) => collageTier(s) == 1),
      ...rawSubcategories.where((s) => collageTier(s) == 0),
    ];

    final brandsToShow = allBrands.take(8).toList();
    final List<HomeCompany> topCompanies = allCompanies.length > 6
        ? allCompanies.take((allCompanies.length / 2).ceil()).toList()
        : allCompanies;
    final Set<int?> topCompanyIds = topCompanies.map((c) => c.id).toSet();
    final List<HomeCompany> remainingCompanies = allCompanies
        .where((c) => !topCompanyIds.contains(c.id))
        .toList();
    final List<HomeCompany> belowVerifiedCompanies =
        remainingCompanies.isNotEmpty ? remainingCompanies : allCompanies;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Swiggy "Top Offers" Horizontal Portrait Company Cards with Photos
          if (topCompanies.isNotEmpty) ...[
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Top Offers",
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1F2937),
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  "${allCompanies.length} Verified Factories",
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFEA580C),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 222,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: topCompanies.length,
                itemBuilder: (context, index) {
                  final comp = topCompanies[index];
                  String? fallbackCompImg;
                  for (final b in allBrands) {
                    if (b.companyId == comp.id &&
                        AppAssetImage.buildStorageImageUrl(b.image).isNotEmpty) {
                      fallbackCompImg = b.image;
                      break;
                    }
                  }
                  if (fallbackCompImg == null) {
                    for (final p in allProducts) {
                      if (p.companyId == comp.id &&
                          AppAssetImage.buildStorageImageUrl(p.image).isNotEmpty) {
                        fallbackCompImg = p.image;
                        break;
                      }
                    }
                  }
                  final num mov = comp.minordervalue ?? 0;
                  return SwiggyTopOfferCompanyCard(
                    company: comp,
                    fallbackImage: fallbackCompImg,
                    offerHeadline: index.isEven ? 'FACTORY DIRECT' : 'BULK SAVINGS',
                    offerSubline: mov > 0
                        ? 'MOV ₹${mov.toStringAsFixed(0)}'
                        : 'WHOLESALE RATES',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BrandPageScreen(
                            cmpid: comp.id ?? 0,
                            cid: 0,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Popular Paint Brands - positioned between Company and Products
          _buildPopularBrandsSection(context, provider, height, width),

          // 2. Section Title & Subtitle + View Toggle (Swiggy Feed vs 2-Column Grid)
          Padding(
            padding: const EdgeInsets.only(bottom: 12, top: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedId == 0 ? "Top Products to Explore" : "Category Products",
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1F2937),
                          letterSpacing: -0.2,
                        ),
                      ),
                      Text(
                        selectedId == 0
                            ? "Featured Direct Factory Items • Fast Dispatch"
                            : "Direct Factory Rates • Verified Quality",
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ),
                // View Mode Toggle (Swiggy Feed vs 2-Col Grid)
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => setState(() => _isSwiggyCardView = true),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _isSwiggyCardView ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: _isSwiggyCardView
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            Icons.view_agenda_rounded,
                            size: 16,
                            color: _isSwiggyCardView ? const Color(0xFFEA580C) : const Color(0xFF6B7280),
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      InkWell(
                        onTap: () => setState(() => _isSwiggyCardView = false),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: !_isSwiggyCardView ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: !_isSwiggyCardView
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            Icons.grid_view_rounded,
                            size: 16,
                            color: !_isSwiggyCardView ? const Color(0xFFEA580C) : const Color(0xFF6B7280),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // First 2 products
          if (productsToShow.isNotEmpty) ...[
            if (_isSwiggyCardView) ...[
              _buildSwiggyProductCard(context, productsToShow[0]),
              if (productsToShow.length > 1) _buildSwiggyProductCard(context, productsToShow[1]),
            ] else
              GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: productsToShow.length > 2 ? 2 : productsToShow.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.51,
                ),
                itemBuilder: (context, idx) {
                  return _buildBlinkitProductCard(context, productsToShow[idx], isGrid: true);
                },
              ),
          ],

          // IN-BETWEEN SLIDER 1: Subcategories Horizontal Slider (Blinkit 2–3 random products collage poster)
          if (subcategoriesToShow.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.tune_rounded, size: 16, color: AppColors.primaryColor),
                const SizedBox(width: 6),
                Text(
                  "Explore Sub-Categories",
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 136,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: subcategoriesToShow.length,
                itemBuilder: (context, index) {
                  final sub = subcategoriesToShow[index];
                  return InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CompanyPageScreen(
                            cid: sub.id ?? 0,
                            scid: sub.scid ?? 0,
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 98,
                      margin: const EdgeInsets.only(right: 10),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          CategoryProductCollagePoster(
                            productImages: sub.productImages ?? const [],
                            fallbackImage: sub.image,
                            width: 94,
                            height: 88,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          const SizedBox(height: 6),
                          Expanded(
                            child: Text(
                              sub.name ?? "",
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1E293B),
                                height: 1.2,
                              ),
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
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

          // Next 2 products (items 2 to 4)
          if (productsToShow.length > 2) ...[
            const SizedBox(height: 12),
            if (_isSwiggyCardView) ...[
              _buildSwiggyProductCard(context, productsToShow[2]),
              if (productsToShow.length > 3) _buildSwiggyProductCard(context, productsToShow[3]),
            ] else
              GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: productsToShow.length > 4 ? 2 : (productsToShow.length - 2),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.51,
                ),
                itemBuilder: (context, idx) {
                  return _buildBlinkitProductCard(context, productsToShow[idx + 2], isGrid: true);
                },
              ),
          ],

          // IN-BETWEEN SLIDER 2: Redesigned Verified Factory Direct Section (prioritizing companies not shown above, with bigger images)
          if (brandsToShow.isNotEmpty || belowVerifiedCompanies.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFFBF5), Color(0xFFFFF1E6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFFDDBF), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEA580C).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.verified_rounded, size: 17, color: Color(0xFFEA580C)),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Verified Factory Direct",
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF7C2D12),
                                ),
                              ),
                              Text(
                                remainingCompanies.isNotEmpty
                                    ? "${belowVerifiedCompanies.length} More Direct Manufacturers"
                                    : "Explore All Direct Manufacturers",
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF9A3412),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEA580C),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          "B2B BULK",
                          style: GoogleFonts.poppins(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (belowVerifiedCompanies.isNotEmpty)
                    SizedBox(
                      height: 196,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: belowVerifiedCompanies.length,
                        itemBuilder: (context, index) {
                          final comp = belowVerifiedCompanies[index];
                          String? fallbackCompImg;
                          for (final b in allBrands) {
                            if (b.companyId == comp.id &&
                                AppAssetImage.buildStorageImageUrl(b.image).isNotEmpty) {
                              fallbackCompImg = b.image;
                              break;
                            }
                          }
                          if (fallbackCompImg == null) {
                            for (final p in allProducts) {
                              if (p.companyId == comp.id &&
                                  AppAssetImage.buildStorageImageUrl(p.image).isNotEmpty) {
                                fallbackCompImg = p.image;
                                break;
                              }
                            }
                          }
                          final String logoUrl = AppAssetImage.buildStorageImageUrl(comp.logo);
                          final String photoUrl = AppAssetImage.buildStorageImageUrl(comp.photo);
                          final String fallbackUrl = AppAssetImage.buildStorageImageUrl(fallbackCompImg);
                          final String imgUrl = logoUrl.isNotEmpty
                              ? logoUrl
                              : (photoUrl.isNotEmpty ? photoUrl : fallbackUrl);
                          final num mov = comp.minordervalue ?? 0;

                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BrandPageScreen(
                                    cmpid: comp.id ?? 0,
                                    cid: 0,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              width: 158,
                              margin: const EdgeInsets.only(right: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFFFED7AA)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                                    child: SizedBox(
                                      height: 112,
                                      width: 158,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Container(
                                            color: Colors.white,
                                            padding: const EdgeInsets.all(8),
                                            child: AppNetworkImage(
                                              imageUrl: imgUrl.isNotEmpty ? imgUrl : null,
                                              width: 158,
                                              height: 112,
                                              fit: BoxFit.contain,
                                              fallbackIcon: Icons.factory_outlined,
                                            ),
                                          ),
                                          Positioned(
                                            top: 7,
                                            left: 7,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: comp.isPurchasable
                                                    ? const Color(0xFF16A34A)
                                                    : const Color(0xFFD97706),
                                                borderRadius: BorderRadius.circular(5),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    comp.isPurchasable
                                                        ? Icons.verified_rounded
                                                        : Icons.block_rounded,
                                                    size: 9,
                                                    color: Colors.white,
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    comp.isPurchasable
                                                        ? 'VERIFIED'
                                                        : 'NOT PURCHASABLE',
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 8,
                                                      fontWeight: FontWeight.w700,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(9, 7, 9, 7),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            comp.name ?? "Factory Direct",
                                            style: GoogleFonts.poppins(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.secondaryColor,
                                              height: 1.15,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                formatCompanyLocation(comp.city, comp.state),
                                                style: GoogleFonts.poppins(
                                                  fontSize: 9.5,
                                                  color: AppColors.lightText,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                mov > 0
                                                    ? 'MOV ₹${mov.toStringAsFixed(0)} • Direct'
                                                    : 'Factory Direct Rates',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w600,
                                                  color: const Color(0xFFEA580C),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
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
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],

          // Remaining products (items 4+)
          if (productsToShow.length > 4) ...[
            const SizedBox(height: 12),
            if (_isSwiggyCardView) ...[
              ...productsToShow.skip(4).map((p) => _buildSwiggyProductCard(context, p)).toList(),
            ] else
              GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: productsToShow.length - 4,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.51,
                ),
                itemBuilder: (context, idx) {
                  return _buildBlinkitProductCard(context, productsToShow[idx + 4], isGrid: true);
                },
              ),
          ],
        ],
      ),
    );
  }

  // 8. Popular Brands Section
  Widget _buildPopularBrandsSection(
      BuildContext context, HomeScreenProvider provider, double height, double width) {
    final brands = provider.brands;
    if (brands.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  height: 14,
                  width: 3.5,
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  "Popular Paint Brands",
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondaryColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 105,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: brands.length,
              itemBuilder: (context, index) {
                final brand = brands[index];
                return InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BrandPageScreen(
                          cmpid: brand.companyId ?? 0,
                          cid: brand.categoryId ?? 0,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 85,
                    margin: const EdgeInsets.only(right: 12),
                    child: Column(
                      children: [
                        Container(
                          height: 64,
                          width: 64,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.whiteColor,
                            border: Border.all(
                              color: AppColors.primaryColor,
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryColor.withOpacity(0.14),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: AppAssetImage.buildStorageImageUrl(brand.image).isNotEmpty
                                ? AppNetworkImage(
                                    imageUrl: brand.image,
                                    width: 58,
                                    height: 58,
                                    fit: BoxFit.contain,
                                    fallbackIcon: Icons.local_offer_outlined,
                                  )
                                : Center(
                                    child: Text(
                                      (brand.name?.isNotEmpty ?? false)
                                          ? brand.name![0].toUpperCase()
                                          : "B",
                                      style: GoogleFonts.poppins(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primaryColor,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          brand.name ?? "",
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.secondaryColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // 9. Flipkart/Amazon-style Home Shimmer Loading Skeleton
  Widget _buildHomeLoadingSkeleton(double width) {
    final double cardWidth = (width - 38) / 2;
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppShimmerBox(
                  width: 40,
                  height: 40,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppShimmerBox(
                    height: 38,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppShimmerBox(
              width: double.infinity,
              height: 46,
              borderRadius: BorderRadius.circular(14),
            ),
            const SizedBox(height: 14),
            AppShimmerBox(
              width: double.infinity,
              height: 162,
              borderRadius: BorderRadius.circular(16),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                5,
                (_) => Column(
                  children: [
                    AppShimmerBox(
                      width: 52,
                      height: 52,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    const SizedBox(height: 6),
                    AppShimmerBox(
                      width: 48,
                      height: 10,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            AppShimmerBox(
              width: 150,
              height: 16,
              borderRadius: BorderRadius.circular(6),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                AppShimmerBox(
                  width: cardWidth,
                  height: 180,
                  borderRadius: BorderRadius.circular(14),
                ),
                const SizedBox(width: 10),
                AppShimmerBox(
                  width: cardWidth,
                  height: 180,
                  borderRadius: BorderRadius.circular(14),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                AppShimmerBox(
                  width: cardWidth,
                  height: 180,
                  borderRadius: BorderRadius.circular(14),
                ),
                const SizedBox(width: 10),
                AppShimmerBox(
                  width: cardWidth,
                  height: 180,
                  borderRadius: BorderRadius.circular(14),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Lazy Scroll Paginator Footer (Shimmer Row + Completion Pill)
  Widget _buildLazyFeedFooter(HomeScreenProvider provider) {
    if (provider.loadingMoreProducts) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: AppShimmerBox(
                    height: 160,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppShimmerBox(
                    height: 160,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryColor,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  "Loading more factory products...",
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.lightText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (!provider.hasMoreProducts && provider.moreProducts.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xffEEEEEE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 15,
                  color: Color(0xff16A34A),
                ),
                const SizedBox(width: 6),
                Text(
                  "You've viewed all available products",
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.secondaryColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const SizedBox(height: 16);
  }

  // 10. Redesigned Modern Search Results View with instant suggestions & category tags
  Widget _buildSearchResults(
      BuildContext context, HomeScreenProvider provider, double height, double width) {
    if (provider.loadingSearch) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primaryColor),
              SizedBox(height: 12),
              Text("Searching factory database...", style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
            ],
          ),
        ),
      );
    }

    final results = provider.searchModel?.data ?? [];
    final queryText = provider.searchController.text.trim();

    if (results.isEmpty) {
      final trendingSearches = ["Acrylic Primer", "Exterior Emulsion", "Distemper", "Fabrics", "Hardware"];
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.search_off_rounded, size: 30, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 14),
            Text(
              "No matches found for \"$queryText\"",
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              "Try searching for paints, primers, fabrics or explore trending factory items below:",
              style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF64748B)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: trendingSearches.map((tag) {
                return InkWell(
                  onTap: () {
                    provider.searchController.text = tag;
                    provider.onSearchChanged(tag, height, context);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.trending_up_rounded, size: 14, color: AppColors.primaryColor),
                        const SizedBox(width: 4),
                        Text(
                          tag,
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Count + Clear
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.search_rounded, size: 14, color: AppColors.primaryColor),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "${results.length} Matches Found",
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () {
                    provider.searchController.clear();
                    provider.clearSearch();
                  },
                  child: Text(
                    "Clear",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFEA580C),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

          // Results List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 6),
            itemCount: results.length,
            separatorBuilder: (_, __) => const Divider(
              height: 1,
              thickness: 1,
              indent: 72,
              endIndent: 16,
              color: Color(0xFFF8FAFC),
            ),
            itemBuilder: (context, index) {
              final item = results[index];
              final screen = (item.screen ?? 'product').toLowerCase();

              Color badgeColor = const Color(0xFF16A34A);
              Color badgeBg = const Color(0xFFF0FDF4);
              String typeLabel = "PRODUCT";

              if (screen == "category") {
                badgeColor = const Color(0xFF7C3AED);
                badgeBg = const Color(0xFFF5F3FF);
                typeLabel = "CATEGORY";
              } else if (screen == "company" || screen == "brand") {
                badgeColor = const Color(0xFF2563EB);
                badgeBg = const Color(0xFFEFF6FF);
                typeLabel = "BRAND";
              }

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    provider.clearSearch();
                    if (item.screen == "category") {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CategoryScreen(mid: item.relatedid ?? 0),
                        ),
                      );
                    } else if (item.screen == "company") {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BrandPageScreen(
                            cmpid: item.id ?? 0,
                            cid: item.relatedid ?? 0,
                          ),
                        ),
                      );
                    } else if (item.screen == "product") {
                      if ((item.companyId ?? 0) > 0) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BrandPageScreen(
                              cmpid: item.companyId!,
                              cid: 0,
                              highlightProductId: item.id,
                            ),
                          ),
                        );
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DescriptionPageScreen(
                              productId: item.id ?? 0,
                              colorId: item.relatedid?.toString() ?? "0",
                            ),
                          ),
                        );
                      }
                    } else {
                      Utils.commonSnackBar(
                        context,
                        height: height,
                        message: "Viewing ${item.name}",
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        // Image Thumbnail
                        Container(
                          height: 52,
                          width: 52,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(11),
                            child: (item.image != null && item.image!.isNotEmpty)
                                ? AppNetworkImage(
                                    imageUrl: item.image,
                                    width: 52,
                                    height: 52,
                                    fit: BoxFit.contain,
                                    fallbackIcon: Icons.inventory_2_outlined,
                                  )
                                : const Center(
                                    child: Icon(Icons.inventory_2_outlined, size: 24, color: Color(0xFFCBD5E1)),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Title & Type Badge
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  typeLabel,
                                  style: GoogleFonts.poppins(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w700,
                                    color: badgeColor,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.name ?? "",
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF0F172A),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),

                        // Forward Arrow
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                          color: Color(0xFF94A3B8),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // 11. Address Bottom Sheet Modal (Preserved behavior)
  void _openAddressSelector(
      BuildContext context, HomeScreenProvider provider, double height, double width) {
    final personalAddresses = provider.getAddressListModel?.data
            ?.where((e) => e.type == "personal")
            .toList() ??
        [];
    final personalAddress = personalAddresses.isNotEmpty ? personalAddresses.first : null;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: width,
                height: height / 12,
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  color: AppColors.stroke,
                ),
                padding: EdgeInsets.symmetric(horizontal: width / 29),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Choose Communication Address",
                    style: AppTextStyle.poppinsRegular16(
                      context: context,
                      color: AppColors.secondaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    const SizedBox(height: 16),
                    if (personalAddress == null)
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: width / 29),
                        child: InkWell(
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              builder: (context) => PersonalAddAddressWidget(provider: provider),
                            );
                          },
                          child: Row(
                            children: [
                              const Icon(Icons.add_circle_outline, color: AppColors.primaryColor),
                              const SizedBox(width: 10),
                              Text(
                                "Add New Communication Address",
                                style: AppTextStyle.poppinsRegular16(
                                  context: context,
                                  color: AppColors.primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (personalAddress != null)
                      ListTile(
                        leading: const Icon(Icons.location_on, color: AppColors.primaryColor),
                        title: Text(
                          personalAddress.identityname ?? "",
                          style: AppTextStyle.poppinsBold17(
                            context: context,
                            color: AppColors.blackColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(personalAddress.name ?? ""),
                            Text(
                              "${personalAddress.landmark1 ?? ""}, "
                              "${personalAddress.landmark2 ?? ""}, "
                              "${personalAddress.city ?? ""}, "
                              "${personalAddress.state ?? ""}, "
                              "${personalAddress.pincode ?? ""}",
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () async {
                            await provider.getIdAddress(
                              context: context,
                              addressId: personalAddress.id.toString(),
                            );
                          },
                        ),
                        onTap: () {
                          provider.selectAddress(
                            personalAddress.id.toString(),
                            context: context,
                            height: height,
                            addressId: personalAddress.id.toString(),
                            addressText:
                                "${personalAddress.landmark1 ?? ""}, "
                                "${personalAddress.landmark2 ?? ""}, "
                                "${personalAddress.city ?? ""}, "
                                "${personalAddress.state ?? ""}, "
                                "${personalAddress.pincode ?? ""}",
                          );
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  Widget _buildStickyBarContent({
    required List<dynamic> categories,
    required int selectedId,
    required int selectedTier1Tab,
    required ValueChanged<int> onSelectTier1Tab,
    required ValueChanged<int> onSelectCategory,
  }) {
    return Container(
      height: 90,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1),
        ),
      ),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length + 1,
        itemBuilder: (context, index) {
          final bool isAll = index == 0;
          final cat = isAll ? null : categories[index - 1];
          final int catId = isAll ? 0 : (cat.id ?? 0);
          final bool isSelected = selectedId == catId;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: SwiggyCategoryPlatterChip(
              label: isAll ? 'All Items' : (cat.name ?? ''),
              imagePath: isAll ? null : cat.image,
              isAll: isAll,
              isSelected: isSelected,
              onTap: () => onSelectCategory(catId),
            ),
          );
        },
      ),
    );
  }
}

class _BannerExternalLinkScreen extends StatefulWidget {
  final String url;
  final String title;

  const _BannerExternalLinkScreen({
    required this.url,
    required this.title,
  });

  @override
  State<_BannerExternalLinkScreen> createState() =>
      _BannerExternalLinkScreenState();
}

class _BannerExternalLinkScreenState extends State<_BannerExternalLinkScreen> {
  bool _isLoading = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.secondaryColor,
        elevation: 0.5,
        title: Text(
          widget.title,
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Stack(
        children: [
          CrossPlatformWebView(
            url: widget.url,
            onPageFinished: () {
              if (mounted) {
                setState(() => _isLoading = false);
              }
            },
          ),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: AppColors.primaryColor),
            ),
        ],
      ),
    );
  }
}

