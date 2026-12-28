import 'dart:developer';

import 'package:apni_factory/api_services/creator_api_services.dart';
import 'package:apni_factory/model/product_category_list_model.dart';
import 'package:apni_factory/model/product_list_by_category_model.dart';
import 'package:flutter/material.dart';

class ProductCategoryListScreenProvider extends ChangeNotifier {
  static const int pageSize = 20;

  bool loadingProductCategoryListScreen = true;
  String? errorMessage;
  List? slider;
  ProductCategoryListScreenModel? productCategoryListScreenModel;
  String? selectedCategory;
  int? selectedBid;
  int? selectedSid;
  int? selectedScid;
  int? selectedCmpid;

  List? productDetails;
  List? subCategoryDetails;
  int _visibleProductCount = pageSize;
  String? selectedMatrixBrandKey; // null => show brand picker when >= 2 brands exist, '_ALL_' => all, else brand key
  int focusProductId = 0;

  static String? brandGroupKeyForProduct(dynamic prod) {
    if (prod == null) return null;
    final String name = (prod.brandName ?? '').toString().trim();
    final int bid = int.tryParse('${prod.brandId ?? 0}') ?? 0;
    if (name.isEmpty && bid <= 0) return null;
    return name.isNotEmpty ? name.toLowerCase() : 'id:$bid';
  }

  /// Distinct brands present among currently loaded products (with product counts & logos).
  List<MatrixBrandGroup> get currentAvailableBrands {
    final all = productDetails ?? [];
    final Map<String, MatrixBrandGroup> map = {};
    final Map<String, Set<int>> prodIdsByKey = {};

    for (final p in all) {
      final String? key = brandGroupKeyForProduct(p);
      if (key == null) continue;
      final int bid = int.tryParse('${p.brandId ?? 0}') ?? 0;
      final String bName = (p.brandName ?? '').toString().trim();
      final String bImg = (p.brandImage ?? '').toString().trim();
      final int pid = int.tryParse('${p.pid ?? 0}') ?? 0;
      prodIdsByKey.putIfAbsent(key, () => <int>{});
      if (pid > 0) prodIdsByKey[key]!.add(pid);

      if (!map.containsKey(key)) {
        map[key] = MatrixBrandGroup(
          key: key,
          id: bid,
          name: bName.isNotEmpty ? bName : 'Brand #$bid',
          image: bImg,
          productCount: 0,
        );
      } else if (map[key]!.image.isEmpty && bImg.isNotEmpty) {
        map[key] = MatrixBrandGroup(
          key: key,
          id: map[key]!.id > 0 ? map[key]!.id : bid,
          name: map[key]!.name,
          image: bImg,
          productCount: 0,
        );
      }
    }

    // Merge fallback logos/names from response `brands` list if any product lacked brand_image
    final respBrands = productListBySubCategoryScreenModel?.data?.brands ??
        productCategoryListScreenModel?.data?.brands ??
        const <MatrixBrandGroup>[];
    for (final rb in respBrands) {
      if (map.containsKey(rb.key) && map[rb.key]!.image.isEmpty && rb.image.isNotEmpty) {
        map[rb.key] = MatrixBrandGroup(
          key: rb.key,
          id: map[rb.key]!.id > 0 ? map[rb.key]!.id : rb.id,
          name: map[rb.key]!.name,
          image: rb.image,
          productCount: 0,
        );
      }
    }

    final result = map.entries.map((e) {
      final count = prodIdsByKey[e.key]?.length ?? 0;
      return MatrixBrandGroup(
        key: e.key,
        id: e.value.id,
        name: e.value.name,
        image: e.value.image,
        productCount: count > 0 ? count : 1,
      );
    }).toList();
    result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return result;
  }

  bool get shouldPromptBrandSelection {
    if ((selectedBid ?? 0) > 0 || focusProductId > 0) return false;
    return currentAvailableBrands.length >= 2 && selectedMatrixBrandKey == null;
  }

  List get filteredMatrixProducts {
    final all = productDetails ?? [];
    final String? key = selectedMatrixBrandKey;
    final List baseList = (key == null || key == '_ALL_')
        ? all
        : all.where((p) => brandGroupKeyForProduct(p) == key).toList();
    if (focusProductId <= 0 || baseList.length <= 1) {
      return baseList;
    }
    final List prioritized = [];
    final List rest = [];
    for (final p in baseList) {
      final int pid = int.tryParse('${p.pid ?? 0}') ?? 0;
      if (pid == focusProductId) {
        prioritized.add(p);
      } else {
        rest.add(p);
      }
    }
    return prioritized.isEmpty ? baseList : [...prioritized, ...rest];
  }

  void selectMatrixBrand(String? brandKey) {
    selectedMatrixBrandKey = brandKey;
    _visibleProductCount = pageSize;
    notifyListeners();
  }

  /// Incrementally slices the loaded (and brand-filtered) product list.
  List get paginatedProducts {
    final all = filteredMatrixProducts;
    if (all.length <= _visibleProductCount) return all;
    return all.sublist(0, _visibleProductCount);
  }

  bool get hasMoreProducts {
    final all = filteredMatrixProducts;
    return _visibleProductCount < all.length;
  }

  void loadMoreProducts() {
    final all = filteredMatrixProducts;
    if (_visibleProductCount >= all.length) return;
    _visibleProductCount =
        (_visibleProductCount + pageSize).clamp(0, all.length);
    notifyListeners();
  }

  Future<void> productCategoryListScreen({
    required BuildContext context,
    required int bid,
    required int cid,
    int scid = 0,
    int cmpid = 0,
    int focusPid = 0,
  }) async {
    try {
      productCategoryListScreenModel = null;
      productListBySubCategoryScreenModel = null;
      selectedBid = 0;
      selectedSid = 0;
      selectedScid = scid;
      errorMessage = null;
      loadingProductCategoryListScreen = true;
      selectedCmpid = cmpid;
      focusProductId = focusPid;
      selectedMatrixBrandKey = null;
      _visibleProductCount = pageSize;
      notifyListeners();

      productCategoryListScreenModel =
          await CreatorApiServices.productCategoryListScreenDetails(context,
              bid: bid, cid: cid, scid: scid, cmpid: cmpid);

      if (productCategoryListScreenModel != null &&
          productCategoryListScreenModel!.code == 100) {
        loadingProductCategoryListScreen = false;
        errorMessage = null;
        final subcats = productCategoryListScreenModel?.data?.subcategory;
        final prods = productCategoryListScreenModel?.data?.product;

        if (subcats != null && subcats.isNotEmpty) {
          int matchedIdx = subcats.indexWhere((s) =>
              s.highlight == true ||
              (scid > 0
                  ? (s.scid ?? 0) == scid
                  : (s.cid == cid && (s.scid ?? 0) == 0)));
          if (matchedIdx < 0) matchedIdx = 0;
          selectedCategoryIndex = matchedIdx;
          selectedCategory = subcats[matchedIdx].name;
          selectedBid = subcats[matchedIdx].bid ?? 0;
          selectedSid = subcats[matchedIdx].cid ?? 0;
          selectedScid = subcats[matchedIdx].scid ?? 0;
          selectedCmpid = subcats[matchedIdx].cmpid ??
              productCategoryListScreenModel?.data?.companyId ??
              cmpid;
        } else if (prods != null && prods.isNotEmpty) {
          selectedCategoryIndex = 0;
          selectedCategory = prods[0].categoryname;
          selectedBid = bid;
          selectedSid = cid;
          selectedScid = scid;
          selectedCmpid = productCategoryListScreenModel?.data?.companyId ?? cmpid;
        } else {
          selectedCategoryIndex = 0;
          selectedCategory = "Products";
          selectedBid = bid;
          selectedSid = cid;
          selectedScid = scid;
          selectedCmpid = productCategoryListScreenModel?.data?.companyId ?? cmpid;
        }

        subCategoryDetails = subcats;
        productDetails = prods ?? [];
        notifyListeners();
      } else {
        loadingProductCategoryListScreen = false;
        errorMessage = productCategoryListScreenModel?.msg?.toString() ??
            'Unable to load products right now. Please retry.';
        notifyListeners();
      }
    } catch (e) {
      log("product category list error: ${e.toString()}");
      loadingProductCategoryListScreen = false;
      errorMessage = 'Unable to load products right now. Please retry.';
      notifyListeners();
    }
  }

  ProductListByCategoryScreenModel? productListBySubCategoryScreenModel;
  bool loadingProductListBySubcategory = false;
  Future<void> productListBySubCategoryScreen({
    required BuildContext context,
    required int bid,
    required int sid,
    int scid = 0,
    int cmpid = 0,
  }) async {
    try {
      loadingProductListBySubcategory = true;
      errorMessage = null;
      focusProductId = 0;
      selectedMatrixBrandKey = null;
      _visibleProductCount = pageSize;
      notifyListeners();

      productListBySubCategoryScreenModel =
          await CreatorApiServices.productListByCategoryScreenDetails(context,
              sid: sid, bid: bid, scid: scid, cmpid: cmpid);
      if (productListBySubCategoryScreenModel != null &&
          productListBySubCategoryScreenModel!.code == 100) {
        loadingProductListBySubcategory = false;
        productDetails = productListBySubCategoryScreenModel?.data?.product ?? [];
        // Preserve existing subCategoryDetails if new response has null/empty or fewer items,
        // and carry over cached productImages if any entry lacks them.
        final updatedList = productListBySubCategoryScreenModel?.data?.subcategory;
        if (updatedList != null && updatedList.isNotEmpty) {
          final existingList = subCategoryDetails ?? [];
          if (existingList.length <= updatedList.length) {
            final Map<String, List<String>?> existingImgByKey = {
              for (final item in existingList)
                '${item.cid ?? 0}:${item.scid ?? 0}': (item.productImages as List<String>?),
            };
            for (final item in updatedList) {
              if (item.productImages == null) {
                final prev = existingImgByKey['${item.cid ?? 0}:${item.scid ?? 0}'];
                if (prev != null && prev.isNotEmpty) {
                  item.productImages = prev;
                }
              }
            }
            subCategoryDetails = updatedList;
          }
          final currentList = subCategoryDetails ?? updatedList;
          final newIdx = currentList.indexWhere((s) =>
              (scid > 0 ? (s.scid ?? 0) == scid : (s.cid == sid && (s.scid ?? 0) == 0)) ||
              s.highlight == true);
          if (newIdx >= 0) {
            selectedCategoryIndex = newIdx;
          }
        }
        notifyListeners();
      } else {
        loadingProductListBySubcategory = false;
        productDetails = [];
        notifyListeners();
      }
    } catch (e) {
      log("product list by sub category error: ${e.toString()}");
      loadingProductListBySubcategory = false;
      productDetails = [];
      notifyListeners();
    }
  }

  // final List<String> categories = ['Electronics', 'Clothing', 'Groceries'];

  int selectedCategoryIndex = 0;

  // Initially selected category
  void selectedSubCategory({
    required int index,
    required BuildContext context,
  }) {
    selectedCategoryIndex = index;

    final subcat = (subCategoryDetails != null && index < subCategoryDetails!.length)
        ? subCategoryDetails![index]
        : (productCategoryListScreenModel?.data?.subcategory != null &&
                index < productCategoryListScreenModel!.data!.subcategory!.length)
            ? productCategoryListScreenModel!.data!.subcategory![index]
            : null;

    selectedCategory = subcat?.name ?? "Products";
    selectedBid = subcat?.bid ?? 0;
    selectedSid = subcat?.cid ?? 0;
    selectedScid = subcat?.scid ?? 0;
    final int cmpid = subcat?.cmpid ??
        selectedCmpid ??
        productCategoryListScreenModel?.data?.companyId ??
        0;
    selectedCmpid = cmpid;

    productListBySubCategoryScreen(
      context: context,
      bid: selectedBid ?? 0,
      sid: selectedSid ?? 0,
      scid: selectedScid ?? 0,
      cmpid: cmpid,
    );

    notifyListeners();
  }

  void resetState() {
    selectedCategoryIndex = 0;
    selectedCategory = null;
    selectedBid = 0;
    selectedSid = 0;
    selectedScid = 0;
    selectedCmpid = 0;
    focusProductId = 0;
    selectedMatrixBrandKey = null;
    errorMessage = null;
    _visibleProductCount = pageSize;
    productDetails = null;
    subCategoryDetails = null;
    productCategoryListScreenModel = null;
    productListBySubCategoryScreenModel = null;
    loadingProductCategoryListScreen = true;
    loadingProductListBySubcategory = false;
    notifyListeners();
  }
}
