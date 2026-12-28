class ProductCategoryListScreenModel {
  bool? status;
  int? code;
  String? msg;
  Data? data;

  ProductCategoryListScreenModel({this.status, this.code, this.msg, this.data});

  ProductCategoryListScreenModel.fromJson(Map<String, dynamic> json) {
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

class MatrixBrandGroup {
  final String key;
  final int id;
  final String name;
  final String image;
  final int productCount;

  const MatrixBrandGroup({
    required this.key,
    required this.id,
    required this.name,
    required this.image,
    required this.productCount,
  });

  factory MatrixBrandGroup.fromJson(Map<String, dynamic> json) {
    final int id = int.tryParse('${json['id'] ?? 0}') ?? 0;
    final String name = (json['name'] ?? '').toString().trim();
    final String key = name.isNotEmpty ? name.toLowerCase() : 'id:$id';
    return MatrixBrandGroup(
      key: key,
      id: id,
      name: name.isNotEmpty ? name : 'Brand #$id',
      image: (json['image'] ?? '').toString().trim(),
      productCount: int.tryParse('${json['product_count'] ?? 0}') ?? 0,
    );
  }
}

class Data {
  List<Product>? product;
  List<Subcategory>? subcategory;
  List<MatrixBrandGroup> brands = [];
  String? bannerimage;
  String? brandname;
  int? companyId;
  String? companyName;
  bool isPurchasable = true;

  Data(
      {this.product,
      this.subcategory,
      List<MatrixBrandGroup>? brands,
      this.bannerimage,
      this.brandname,
      this.companyId,
      this.companyName,
      this.isPurchasable = true})
      : brands = brands ?? [];

  Data.fromJson(Map<String, dynamic> json) {
    if (json['product'] != null) {
      product = <Product>[];
      json['product'].forEach((v) {
        product!.add(new Product.fromJson(v));
      });
    }
    if (json['subcategory'] != null) {
      subcategory = <Subcategory>[];
      json['subcategory'].forEach((v) {
        subcategory!.add(new Subcategory.fromJson(v));
      });
    }
    if (json['brands'] is List) {
      brands = (json['brands'] as List)
          .whereType<Map>()
          .map((e) => MatrixBrandGroup.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    bannerimage = json['bannerimage'];
    brandname = json['brandname'];
    companyId = int.tryParse(json['company_id']?.toString() ?? '');
    companyName = json['company_name']?.toString();
    final rawP = json['is_purchasable'];
    isPurchasable = rawP == null
        ? true
        : (rawP is bool
            ? rawP
            : !['0', 'false', 'no'].contains(rawP.toString().trim().toLowerCase()));
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    if (this.product != null) {
      data['product'] = this.product!.map((v) => v.toJson()).toList();
    }
    if (this.subcategory != null) {
      data['subcategory'] = this.subcategory!.map((v) => v.toJson()).toList();
    }
    data['bannerimage'] = this.bannerimage;
    data['brandname'] = this.brandname;
    data['company_id'] = this.companyId;
    data['company_name'] = this.companyName;
    return data;
  }
}

class ProductSizeVariant {
  int? attributeId;
  String? packSize;
  int? packPcs;
  String? sizeInch;
  String? sizeMm;
  String? variantSpec;
  String? itemCode;
  num? price;
  num? oldPrice;

  ProductSizeVariant({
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

  ProductSizeVariant.fromJson(Map<String, dynamic> json) {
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

class Product {
  String? name;
  String? image;
  num? price;
  int? cid;
  String? categoryname;
  String? catalogueType;
  bool supportsShades = true;
  int? pid;
  int? brandId;
  String? brandName;
  String? brandImage;
  String? color;
  String? hexcode;
  String? hexcodeImage;
  String? colorid;
  int? attributeId;
  String? packSize;
  int? packPcs;
  bool isPurchasable = true;
  List<ProductSizeVariant> attributes = [];

  Product(
      {this.name,
      this.image,
      this.price,
      this.cid,
      this.categoryname,
      this.pid,
      this.brandId,
      this.brandName,
      this.brandImage,
      this.color,
      this.hexcode,
      this.hexcodeImage,
      this.colorid,
      this.attributeId,
      this.packSize,
      this.packPcs,
      this.isPurchasable = true,
      List<ProductSizeVariant>? attributes})
      : attributes = attributes ?? [];

  Product.fromJson(Map<String, dynamic> json) {
    name = json['name'];
    image = json['image'];
    price = num.tryParse('${json['price'] ?? ''}');
    cid = json['cid'];
    categoryname = json['categoryname'];
    catalogueType = json['catalogue_type']?.toString();
    final rawShades = json['supports_shades'];
    supportsShades = rawShades == null
        ? (catalogueType == null || catalogueType == 'paints')
        : (rawShades is bool
            ? rawShades
            : !['0', 'false', 'no'].contains(rawShades.toString().trim().toLowerCase()));
    pid = int.tryParse('${json['pid'] ?? json['id'] ?? json['product_id'] ?? ''}');
    brandId = int.tryParse('${json['brand_id'] ?? json['brandId'] ?? ''}');
    brandName = json['brand_name']?.toString().trim();
    brandImage = json['brand_image']?.toString().trim();
    color = json['color'];
    hexcode = json['hexcode'];
    hexcodeImage = json['hexcode_image'];
    colorid = json['colorid']?.toString();
    attributeId = int.tryParse('${json['attribute_id'] ?? json['attributeid'] ?? ''}');
    packSize = json['pack_size']?.toString();
    packPcs = int.tryParse('${json['pack_pcs'] ?? json['pcs'] ?? ''}');
    final rawP = json['is_purchasable'];
    isPurchasable = rawP == null
        ? true
        : (rawP is bool
            ? rawP
            : !['0', 'false', 'no'].contains(rawP.toString().trim().toLowerCase()));
    if (json['attributes'] is List) {
      attributes = (json['attributes'] as List)
          .whereType<Map>()
          .map((e) => ProductSizeVariant.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['name'] = this.name;
    data['image'] = this.image;
    data['price'] = this.price;
    data['cid'] = this.cid;
    data['categoryname'] = this.categoryname;
    data['pid'] = this.pid;
    data['color'] = this.color;
    data['hexcode'] = this.hexcode;
    data['hexcode_image'] = this.hexcodeImage;
    data['colorid'] = this.colorid;
    data['attribute_id'] = this.attributeId;
    data['pack_size'] = this.packSize;
    data['attributes'] = this.attributes.map((v) => v.toJson()).toList();
    return data;
  }
}

class Subcategory {
  bool? highlight;
  String? name;
  String? image;
  int? cid;
  int? scid;
  int? bid;
  int? cmpid;
  List<String>? productImages;

  Subcategory({
    this.highlight,
    this.name,
    this.image,
    this.cid,
    this.scid,
    this.bid,
    this.cmpid,
    this.productImages,
  });

  Subcategory.fromJson(Map<String, dynamic> json) {
    highlight = json['highlight'];
    name = json['name'];
    image = json['image'];
    cid = json['cid'];
    scid = json['scid'];
    bid = json['bid'];
    cmpid = int.tryParse(json['cmpid']?.toString() ?? '');
    if (json['product_images'] is List) {
      productImages = (json['product_images'] as List)
          .map((e) => e?.toString().trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['highlight'] = this.highlight;
    data['name'] = this.name;
    data['image'] = this.image;
    data['cid'] = this.cid;
    data['scid'] = this.scid;
    data['bid'] = this.bid;
    data['cmpid'] = this.cmpid;
    if (this.productImages != null) {
      data['product_images'] = this.productImages;
    }
    return data;
  }
}