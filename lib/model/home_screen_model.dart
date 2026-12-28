class HomescreenModel {
  bool? status;
  int? code;
  String? msg;
  Data? data;

  HomescreenModel({this.status, this.code, this.msg, this.data});

  HomescreenModel.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    code = json['code'];
    msg = json['msg'];
    data = json['data'] != null ? new Data.fromJson(json['data']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['status'] = this.status;
    data['code'] = this.code;
    data['msg'] = this.msg;
    if (this.data != null) {
      data['data'] = this.data!.toJson();
    }
    return data;
  }
}

class HomeBanner {
  int? id;
  String? title;
  String? image;
  String? placement;
  String? recommendedSize;
  String? targetType;
  int? targetId;
  String? targetLabel;
  String? ctaLink;
  String? ctaText;
  int? companyId;
  int? sequence;
  String? startsAt;
  String? endsAt;

  HomeBanner({
    this.id,
    this.title,
    this.image,
    this.placement,
    this.recommendedSize,
    this.targetType,
    this.targetId,
    this.targetLabel,
    this.ctaLink,
    this.ctaText,
    this.companyId,
    this.sequence,
    this.startsAt,
    this.endsAt,
  });

  bool get isClickable =>
      (ctaLink ?? '').trim().isNotEmpty ||
      ((targetType ?? '').trim().isNotEmpty &&
          targetType != 'none' &&
          (targetId ?? 0) > 0) ||
      (companyId ?? 0) > 0;

  HomeBanner.fromJson(Map<String, dynamic> json) {
    id = int.tryParse('${json['id'] ?? ''}');
    title = json['title']?.toString();
    image = json['image']?.toString();
    placement = json['placement']?.toString();
    recommendedSize = json['recommended_size']?.toString();
    targetType = json['target_type']?.toString();
    targetId = int.tryParse('${json['target_id'] ?? ''}');
    targetLabel = json['target_label']?.toString();
    ctaLink = json['cta_link']?.toString();
    ctaText = json['cta_text']?.toString();
    companyId = int.tryParse('${json['company_id'] ?? ''}');
    sequence = int.tryParse('${json['sequence'] ?? ''}');
    startsAt = json['starts_at']?.toString();
    endsAt = json['ends_at']?.toString();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'image': image,
      'placement': placement,
      'recommended_size': recommendedSize,
      'target_type': targetType,
      'target_id': targetId,
      'target_label': targetLabel,
      'cta_link': ctaLink,
      'cta_text': ctaText,
      'company_id': companyId,
      'sequence': sequence,
      'starts_at': startsAt,
      'ends_at': endsAt,
    };
  }
}

class Data {
  List<String>? slider;
  List<HomeBanner>? topBanners;
  List<HomeBanner>? midBanners;
  List<Maincategory>? maincategory;
  List<String>? advertisement;
  int? notification;
  List<HomeProduct>? randomProducts;
  List<HomeBrand>? brands;
  List<CategoryCarousel>? categoryCarousels;
  List<HomeProduct>? moreProducts;
  List<HomeCompany>? companies;
  List<HomeSubcategory>? subcategories;
  AppUpdateConfig? appUpdate;

  Data(
      {this.slider,
      this.topBanners,
      this.midBanners,
      this.maincategory,
      this.advertisement,
      this.notification,
      this.randomProducts,
      this.brands,
      this.categoryCarousels,
      this.moreProducts,
      this.companies,
      this.subcategories,
      this.appUpdate});

  Data.fromJson(Map<String, dynamic> json) {
    if (json['slider'] != null) {
      slider = json['slider'].cast<String>();
    }
    if (json['top_banners'] is List) {
      topBanners = (json['top_banners'] as List)
          .whereType<Map>()
          .map((e) => HomeBanner.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (json['mid_banners'] is List) {
      midBanners = (json['mid_banners'] as List)
          .whereType<Map>()
          .map((e) => HomeBanner.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (json['maincategory'] != null) {
      maincategory = <Maincategory>[];
      json['maincategory'].forEach((v) {
        maincategory!.add(new Maincategory.fromJson(v));
      });
    }
    if (json['advertisement'] != null) {
      advertisement = json['advertisement'].cast<String>();
    }
    notification = json['notification'];

    if (json['random_products'] != null) {
      randomProducts = <HomeProduct>[];
      json['random_products'].forEach((v) {
        randomProducts!.add(new HomeProduct.fromJson(v));
      });
    }

    if (json['brands'] != null) {
      brands = <HomeBrand>[];
      json['brands'].forEach((v) {
        brands!.add(new HomeBrand.fromJson(v));
      });
    }

    if (json['companies'] != null) {
      companies = <HomeCompany>[];
      json['companies'].forEach((v) {
        companies!.add(HomeCompany.fromJson(v));
      });
    }

    if (json['subcategories'] != null) {
      subcategories = <HomeSubcategory>[];
      json['subcategories'].forEach((v) {
        subcategories!.add(HomeSubcategory.fromJson(v));
      });
    }

    if (json['category_carousels'] != null) {
      categoryCarousels = <CategoryCarousel>[];
      json['category_carousels'].forEach((v) {
        categoryCarousels!.add(CategoryCarousel.fromJson(v));
      });
    }

    if (json['more_products'] != null) {
      moreProducts = <HomeProduct>[];
      json['more_products'].forEach((v) {
        moreProducts!.add(new HomeProduct.fromJson(v));
      });
    }

    if (json['app_update'] is Map) {
      appUpdate = AppUpdateConfig.fromJson(
          Map<String, dynamic>.from(json['app_update']));
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['slider'] = this.slider;
    if (this.maincategory != null) {
      data['maincategory'] = this.maincategory!.map((v) => v.toJson()).toList();
    }
    data['advertisement'] = this.advertisement;
    data['notification'] = this.notification;
    if (this.randomProducts != null) {
      data['random_products'] =
          this.randomProducts!.map((v) => v.toJson()).toList();
    }
    if (this.brands != null) {
      data['brands'] = this.brands!.map((v) => v.toJson()).toList();
    }
    if (this.categoryCarousels != null) {
      data['category_carousels'] =
          this.categoryCarousels!.map((v) => v.toJson()).toList();
    }
    if (this.moreProducts != null) {
      data['more_products'] =
          this.moreProducts!.map((v) => v.toJson()).toList();
    }
    if (this.topBanners != null) {
      data['top_banners'] = this.topBanners!.map((v) => v.toJson()).toList();
    }
    if (this.midBanners != null) {
      data['mid_banners'] = this.midBanners!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class CategoryCarousel {
  String? title;
  String? subtitle;
  String? badge;
  List<HomeProduct>? products;

  CategoryCarousel({this.title, this.subtitle, this.badge, this.products});

  CategoryCarousel.fromJson(Map<String, dynamic> json) {
    title = json['title'];
    subtitle = json['subtitle'];
    badge = json['badge'];
    if (json['products'] != null) {
      products = <HomeProduct>[];
      json['products'].forEach((v) {
        products!.add(HomeProduct.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['title'] = title;
    data['subtitle'] = subtitle;
    data['badge'] = badge;
    if (products != null) {
      data['products'] = products!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class HomeProductSizeVariant {
  int? attributeId;
  String? packSize;
  int? packPcs;
  String? sizeInch;
  String? sizeMm;
  String? variantSpec;
  String? itemCode;
  num? price;
  num? oldPrice;

  HomeProductSizeVariant({
    this.attributeId,
    this.packSize,
    this.packPcs,
    this.sizeInch,
    this.sizeMm,
    this.variantSpec,
    this.itemCode,
    this.price,
    this.oldPrice,
  });

  HomeProductSizeVariant.fromJson(Map<String, dynamic> json) {
    attributeId = int.tryParse('${json['attribute_id'] ?? json['attributeid'] ?? ''}');
    packSize = json['pack_size']?.toString();
    packPcs = int.tryParse('${json['pack_pcs'] ?? json['pcs'] ?? ''}');
    sizeInch = json['size_inch']?.toString();
    sizeMm = json['size_mm']?.toString();
    variantSpec = json['variant_spec']?.toString();
    itemCode = json['item_code']?.toString();
    price = num.tryParse('${json['price'] ?? ''}');
    oldPrice = num.tryParse('${json['oldprice'] ?? ''}');
  }

  Map<String, dynamic> toJson() {
    return {
      'attribute_id': attributeId,
      'pack_size': packSize,
      'pack_pcs': packPcs,
      'size_inch': sizeInch,
      'size_mm': sizeMm,
      'variant_spec': variantSpec,
      'item_code': itemCode,
      'price': price,
      'oldprice': oldPrice,
    };
  }
}

class HomeProduct {
  int? id;
  String? name;
  String? image;
  int? categoryId;
  String? categoryName;
  int? brandId;
  String? brandName;
  int? companyId;
  String? companyName;
  String? companyCity;
  String? companyState;
  String? companyPhoto;
  num? price;
  num? oldprice;
  String? colorId;
  String? colorName;
  String? colorHex;
  String? hexcodeImage;
  String? packSize;
  int? packPcs;
  int? attributeId;
  String? catalogueType;
  bool supportsShades = true;
  bool isPurchasable = true;
  List<HomeProductSizeVariant> attributes = [];

  HomeProduct({
    this.id,
    this.name,
    this.image,
    this.categoryId,
    this.categoryName,
    this.brandId,
    this.brandName,
    this.companyId,
    this.companyName,
    this.companyCity,
    this.companyState,
    this.companyPhoto,
    this.price,
    this.oldprice,
    this.colorId,
    this.colorName,
    this.colorHex,
    this.hexcodeImage,
    this.packSize,
    this.packPcs,
    this.attributeId,
    this.isPurchasable = true,
    List<HomeProductSizeVariant>? attributes,
  }) : attributes = attributes ?? [];

  static bool _parseBoolDefaultTrue(dynamic val) {
    if (val == null) return true;
    if (val is bool) return val;
    final lower = val.toString().trim().toLowerCase();
    return lower != '0' && lower != 'false' && lower != 'no';
  }

  HomeProduct.fromJson(Map<String, dynamic> json) {
    id = int.tryParse('${json['id'] ?? json['product_id'] ?? json['pid'] ?? ''}');
    name = json['name'];
    image = json['image'];
    categoryId = int.tryParse('${json['category_id'] ?? ''}');
    categoryName = json['category_name'];
    brandId = int.tryParse('${json['brand_id'] ?? ''}');
    brandName = json['brand_name'];
    companyId = int.tryParse('${json['company_id'] ?? ''}');
    companyName = json['company_name'];
    companyCity = json['company_city'];
    companyState = json['company_state'];
    companyPhoto = json['company_photo'];
    price = num.tryParse('${json['price'] ?? ''}') ?? json['price'];
    oldprice = num.tryParse('${json['oldprice'] ?? ''}') ?? json['oldprice'];
    colorId = json['color_id']?.toString() ?? '0';
    colorName = json['color']?.toString();
    colorHex = json['hexcode'] ?? json['hex_code'] ?? json['color_hex'] ?? json['color'];
    hexcodeImage = json['hexcode_image']?.toString();
    packSize = json['pack_size'];
    packPcs = int.tryParse('${json['pack_pcs'] ?? json['pcs'] ?? ''}');
    attributeId = int.tryParse('${json['attribute_id'] ?? ''}');
    catalogueType = json['catalogue_type']?.toString();
    supportsShades = json['supports_shades'] == null
        ? (catalogueType == null || catalogueType == 'paints')
        : _parseBoolDefaultTrue(json['supports_shades']);
    isPurchasable = _parseBoolDefaultTrue(json['is_purchasable']);
    if (json['attributes'] is List) {
      attributes = (json['attributes'] as List)
          .whereType<Map>()
          .map((e) => HomeProductSizeVariant.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['image'] = image;
    data['category_id'] = categoryId;
    data['category_name'] = categoryName;
    data['brand_id'] = brandId;
    data['brand_name'] = brandName;
    data['company_id'] = companyId;
    data['company_name'] = companyName;
    data['company_city'] = companyCity;
    data['company_state'] = companyState;
    data['company_photo'] = companyPhoto;
    data['price'] = price;
    data['oldprice'] = oldprice;
    data['color_id'] = colorId;
    data['color'] = colorName;
    data['color_hex'] = colorHex;
    data['hexcode_image'] = hexcodeImage;
    data['pack_size'] = packSize;
    data['attribute_id'] = attributeId;
    data['is_purchasable'] = isPurchasable;
    data['attributes'] = attributes.map((v) => v.toJson()).toList();
    return data;
  }
}

class HomeBrand {
  int? id;
  String? name;
  String? image;
  int? companyId;
  int? categoryId;

  HomeBrand({
    this.id,
    this.name,
    this.image,
    this.companyId,
    this.categoryId,
  });

  HomeBrand.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    image = json['image'];
    companyId = json['company_id'];
    categoryId = json['category_id'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['image'] = image;
    data['company_id'] = companyId;
    data['category_id'] = categoryId;
    return data;
  }
}

class Maincategory {
  int? id;
  String? name;
  String? title;
  String? image;
  int? status;
  String? createdAt;
  String? updatedAt;
  int? sequence;

  Maincategory(
      {this.id,
      this.name,
      this.title,
      this.image,
      this.status,
      this.createdAt,
      this.updatedAt,
      this.sequence});

  Maincategory.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    title = json['title'];
    image = json['image'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    sequence = json['sequence'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['name'] = this.name;
    data['title'] = this.title;
    data['image'] = this.image;
    data['status'] = this.status;
    data['created_at'] = this.createdAt;
    data['updated_at'] = this.updatedAt;
    data['sequence'] = this.sequence;
    return data;
  }
}

class HomeCompany {
  int? id;
  String? name;
  String? photo;
  String? logo;
  String? city;
  String? state;
  num? minordervalue;
  bool isPurchasable = true;

  HomeCompany({
    this.id,
    this.name,
    this.photo,
    this.logo,
    this.city,
    this.state,
    this.minordervalue,
    this.isPurchasable = true,
  });

  HomeCompany.fromJson(Map<String, dynamic> json) {
    id = int.tryParse('${json['id'] ?? ''}');
    name = json['name'];
    photo = json['photo'];
    logo = json['logo'];
    city = json['city'];
    state = json['state'];
    minordervalue = num.tryParse('${json['minordervalue'] ?? ''}');
    isPurchasable = HomeProduct._parseBoolDefaultTrue(json['is_purchasable']);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'photo': photo,
      'logo': logo,
      'city': city,
      'state': state,
      'minordervalue': minordervalue,
      'is_purchasable': isPurchasable,
    };
  }
}

class HomeSubcategory {
  int? id;
  int? scid;
  String? name;
  String? image;
  int? maincategoryId;
  List<String>? productImages;

  HomeSubcategory({
    this.id,
    this.scid,
    this.name,
    this.image,
    this.maincategoryId,
    this.productImages,
  });

  HomeSubcategory.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    scid = json['scid'];
    name = json['name'];
    image = json['image'];
    maincategoryId = json['maincategory_id'];
    if (json['product_images'] is List) {
      productImages = (json['product_images'] as List)
          .map((e) => e?.toString().trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toList();
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'scid': scid,
      'name': name,
      'image': image,
      'maincategory_id': maincategoryId,
      if (productImages != null) 'product_images': productImages,
    };
  }
}

class AppUpdateConfig {
  final bool updateEnabled;
  final bool forceUpdate;
  final int latestVersionCode;
  final String latestVersionName;
  final String title;
  final String message;
  final String playStoreUrl;

  const AppUpdateConfig({
    this.updateEnabled = false,
    this.forceUpdate = false,
    this.latestVersionCode = 0,
    this.latestVersionName = '',
    this.title = 'New Update Available!',
    this.message =
        'A newer version of Apni Factory is available on Google Play Store.',
    this.playStoreUrl =
        'https://play.google.com/store/apps/details?id=com.app.apnifactory',
  });

  factory AppUpdateConfig.fromJson(Map<String, dynamic> json) {
    bool parseBool(dynamic v) {
      if (v is bool) return v;
      final s = v?.toString().trim().toLowerCase() ?? '';
      return s == '1' || s == 'true' || s == 'yes' || s == 'on';
    }

    return AppUpdateConfig(
      updateEnabled: parseBool(json['update_enabled']),
      forceUpdate: parseBool(json['force_update']),
      latestVersionCode: int.tryParse('${json['latest_version_code'] ?? 0}') ?? 0,
      latestVersionName: json['latest_version_name']?.toString().trim() ?? '',
      title: (json['title']?.toString().trim().isNotEmpty == true)
          ? json['title'].toString().trim()
          : 'New Update Available!',
      message: (json['message']?.toString().trim().isNotEmpty == true)
          ? json['message'].toString().trim()
          : 'A newer version of Apni Factory is available on Google Play Store.',
      playStoreUrl:
          (json['play_store_url']?.toString().trim().isNotEmpty == true)
              ? json['play_store_url'].toString().trim()
              : 'https://play.google.com/store/apps/details?id=com.app.apnifactory',
    );
  }
}